
import hashlib
import secrets
from datetime import datetime, timedelta, timezone
from uuid import uuid4

import jwt
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models import ReaderSession, User

from pwdlib import PasswordHash

password_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return password_hasher.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    return password_hasher.verify(password, password_hash)


def create_access_token(user: User) -> str:
    settings = get_settings()
    now = datetime.now(timezone.utc)

    payload = {
        "sub": user.id,
        "role": user.role,
        "type": "access",
        "iat": now,
        "exp": now + timedelta(
            minutes=settings.access_token_expire_minutes
        ),
    }

    return jwt.encode(
        payload,
        settings.jwt_secret_key,
        algorithm=settings.jwt_algorithm,
    )


def create_refresh_session(db: Session, user: User) -> str:
    settings = get_settings()
    token = secrets.token_urlsafe(48)
    now = datetime.now(timezone.utc)

    session = ReaderSession(
        id=str(uuid4()),
        user_id=user.id,
        refresh_token_hash=hashlib.sha256(
            token.encode("utf-8")
        ).hexdigest(),
        expires_at=now + timedelta(
            days=settings.refresh_token_expire_days
        ),
    )

    db.add(session)
    db.flush()

    return token


def rotate_refresh_session(db: Session, token: str) -> User | None:
    token_hash = hashlib.sha256(
        token.encode("utf-8")
    ).hexdigest()

    session = db.scalar(
        select(ReaderSession)
        .where(ReaderSession.refresh_token_hash == token_hash)
        .with_for_update()
    )

    now = datetime.now(timezone.utc)

    if (
        session is None
        or session.revoked_at is not None
        or session.expires_at <= now
    ):
        return None

    user = db.get(User, session.user_id)

    if user is None or not user.is_active:
        session.revoked_at = now
        return None

    session.revoked_at = now
    return user


def revoke_refresh_session(db: Session, token: str) -> bool:
    token_hash = hashlib.sha256(
        token.encode("utf-8")
    ).hexdigest()

    session = db.scalar(
        select(ReaderSession).where(
            ReaderSession.refresh_token_hash == token_hash
        )
    )

    if session is None or session.revoked_at is not None:
        return False

    session.revoked_at = datetime.now(timezone.utc)
    return True


def decode_access_token(token: str) -> dict:
    settings = get_settings()

    payload = jwt.decode(
        token,
        settings.jwt_secret_key,
        algorithms=[settings.jwt_algorithm],
    )

    if payload.get("type") != "access":
        raise jwt.InvalidTokenError("Invalid token type")

    return payload
