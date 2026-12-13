
from datetime import date
from uuid import uuid4

import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select, delete, or_
from pydantic import BaseModel, SecretStr
from app.models.entities import Order
from app.models.content import AdminAuditLog
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from fastapi import Request
from app.services.rate_limit import protect, client_key
from app.models import User
from app.schemas.auth import (
    RegisterRequest,
    LoginRequest,
    UserResponse,
    TokenResponse,
    AuthResponse,
    RefreshRequest,
    MessageResponse,
)
from app.services.auth import (
    hash_password,
    verify_password,
    create_access_token,
    create_refresh_session,
    rotate_refresh_session,
    revoke_refresh_session,
    decode_access_token,
)

router = APIRouter(prefix="/auth", tags=["authentication"])
bearer_scheme = HTTPBearer(auto_error=False)


def issue_tokens(db: Session, user: User) -> TokenResponse:
    refresh_token = create_refresh_session(db, user)
    return TokenResponse(
        access_token=create_access_token(user),
        refresh_token=refresh_token,
        expires_in=30 * 60,
    )


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> User:
    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or expired authentication token.",
        headers={"WWW-Authenticate": "Bearer"},
    )

    if credentials is None:
        raise unauthorized

    try:
        payload = decode_access_token(credentials.credentials)
        user_id = payload.get("sub")
        if not user_id:
            raise unauthorized
    except (jwt.InvalidTokenError, ValueError, TypeError):
        raise unauthorized

    user = db.get(User, user_id)

    if user is None or not user.is_active:
        raise unauthorized

    return user


@router.post(
    "/register",
    response_model=AuthResponse,
    status_code=status.HTTP_201_CREATED,
)
def register(
    data: RegisterRequest,
    request: Request,
    db: Session = Depends(get_db),
):
    email = str(data.email).strip().lower()

    protect("register-ip", client_key(request), 10, 3600)
    existing = db.scalar(
        select(User).where(User.email == email)
    )

    if existing:
        raise HTTPException(
            status_code=409,
            detail="An account with this email already exists.",
        )

    user = User(
        id=str(uuid4()),
        name=data.name.strip(),
        email=email,
        password_hash=hash_password(data.password),
        joined_on=date.today(),
        role="reader",
        is_active=True,
    )

    db.add(user)

    try:
        db.flush()
        tokens = issue_tokens(db, user)
        db.commit()
        db.refresh(user)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="An account with this email already exists.",
        )

    return AuthResponse(
        user=UserResponse.model_validate(user),
        tokens=tokens,
    )


@router.post("/login", response_model=AuthResponse)
def login(
    data: LoginRequest,
    request: Request,
    db: Session = Depends(get_db),
):
    email = str(data.email).strip().lower()

    protect("login-ip", client_key(request), 60, 900)
    protect("login-account", email, 10, 900)
    user = db.scalar(
        select(User).where(User.email == email)
    )

    if (
        user is None
        or not user.is_active
        or not verify_password(data.password, user.password_hash)
    ):
        raise HTTPException(
            status_code=401,
            detail="Incorrect email or password.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    tokens = issue_tokens(db, user)
    db.commit()

    return AuthResponse(
        user=UserResponse.model_validate(user),
        tokens=tokens,
    )


@router.post("/refresh", response_model=TokenResponse)
def refresh(
    data: RefreshRequest,
    request: Request,
    db: Session = Depends(get_db),
):
    protect("refresh-ip", client_key(request), 60, 900)
    user = rotate_refresh_session(db, data.refresh_token)

    if user is None:
        db.rollback()
        raise HTTPException(
            status_code=401,
            detail="Invalid, expired or revoked refresh token.",
        )

    # Revoke the old session and create the replacement
    # within the same database transaction.
    tokens = issue_tokens(db, user)
    db.commit()

    return tokens


@router.post("/logout", response_model=MessageResponse)
def logout(
    data: RefreshRequest,
    db: Session = Depends(get_db),
):
    revoke_refresh_session(db, data.refresh_token)
    db.commit()

    return MessageResponse(message="Successfully logged out.")


class DeleteAccountRequest(BaseModel):
    password: SecretStr


@router.post("/delete-account", response_model=MessageResponse)
def delete_account(data: DeleteAccountRequest,
                   user: User = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    protect("delete-account", user.id, 5, 900)
    user = db.scalar(select(User).where(User.id == user.id).with_for_update().execution_options(populate_existing=True))
    if user is None or not user.is_active:
        raise HTTPException(status_code=401, detail="Session expired.")
    if user.role != "reader":
        raise HTTPException(status_code=403, detail="Administrator accounts require separate handling.")
    if not verify_password(data.password.get_secret_value(), user.password_hash):
        raise HTTPException(status_code=403, detail="Incorrect password.")
    try:
        order_ids = [str(i) for i in db.scalars(select(Order.id).where(Order.user_id == user.id))]
        # Remove audit entries directly referring to this reader or their demo orders.
        db.execute(delete(AdminAuditLog).where(or_(
            AdminAuditLog.admin_user_id == user.id,
            AdminAuditLog.entity_id == user.id,
            (AdminAuditLog.entity_type == "order") & AdminAuditLog.entity_id.in_(order_ids),
        )))
        db.execute(delete(Order).where(Order.user_id == user.id))
        db.delete(user)
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=409, detail="Account deletion could not be completed.")
    return MessageResponse(message="Account deleted.")


@router.get("/me", response_model=UserResponse)
def me(user: User = Depends(get_current_user)):
    return user
