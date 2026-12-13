import hashlib
import hmac
import time
from fastapi import HTTPException, Request
from sqlalchemy import delete, select, func
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import SQLAlchemyError
from app.core.config import get_settings
from app.database import SessionLocal
from app.models.rate_limit import AuthRateLimit


def client_key(request: Request) -> str:
    # Do not trust arbitrary client-supplied forwarding headers.
    return request.client.host if request.client else "unknown"


def protect(scope: str, identity: str, limit: int, seconds: int) -> None:
    secret = get_settings().jwt_secret_key.encode()
    if not secret:
        raise HTTPException(503, "Authentication temporarily unavailable.")
    key = hmac.new(secret, (scope + ":" + identity).encode(), hashlib.sha256).hexdigest()
    try:
        with SessionLocal.begin() as db:
            now = int(db.scalar(select(func.extract("epoch", func.now()))))
            expires = (now // seconds + 1) * seconds
            table = AuthRateLimit.__table__
            stmt = insert(table).values(key=key, expires_at=expires, count=1)
            stmt = stmt.on_conflict_do_update(index_elements=[table.c.key, table.c.expires_at], set_={"count": table.c.count + 1}, where=table.c.count < limit).returning(table.c.count)
            allowed = db.scalar(stmt) is not None
            # Opportunistic bounded cleanup; no scheduler required.
            if now % 32 == 0:
                old = select(table.c.key, table.c.expires_at).where(table.c.expires_at <= now).limit(500)
                from sqlalchemy import tuple_
                db.execute(delete(table).where(tuple_(table.c.key, table.c.expires_at).in_(old)))
    except SQLAlchemyError:
        raise HTTPException(503, "Authentication temporarily unavailable.") from None
    if not allowed:
        raise HTTPException(429, "Too many requests. Please try again later.", headers={"Retry-After": str(max(1, expires-now))})
