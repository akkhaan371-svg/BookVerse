
from datetime import date
from uuid import uuid4

import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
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
    db: Session = Depends(get_db),
):
    email = str(data.email).strip().lower()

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
    db: Session = Depends(get_db),
):
    email = str(data.email).strip().lower()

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
    db: Session = Depends(get_db),
):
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


@router.get("/me", response_model=UserResponse)
def me(user: User = Depends(get_current_user)):
    return user
