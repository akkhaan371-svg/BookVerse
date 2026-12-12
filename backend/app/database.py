from collections.abc import Iterator
import re
from urllib.parse import quote, quote_plus

from sqlalchemy import create_engine
from sqlalchemy.engine import URL, make_url
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import get_settings

settings = get_settings()


def parse_database_url(database_url: str) -> URL:
    url = make_url(database_url)
    if url.drivername != "postgresql+psycopg":
        raise ValueError(
            "DATABASE_URL must use the postgresql+psycopg driver."
        )
    return url


def database_error_details(
    exc: BaseException, database_url: str | None = None
) -> tuple[str, str]:
    original = getattr(exc, "orig", exc)
    detail = str(original)
    configured_url = database_url or settings.database_url
    password = parse_database_url(configured_url).password
    if password:
        for secret in {
            password,
            quote(password, safe=""),
            quote_plus(password, safe=""),
        }:
            if secret:
                detail = detail.replace(secret, "[REDACTED]")
    detail = re.sub(
        r"(?i)(postgres(?:ql)?(?:\+\w+)?://)[^\s'\"<>]+",
        "[DATABASE_URL]",
        detail,
    )
    detail = re.sub(
        r"(?i)(password\s*[=:]\s*)(?:'[^']*'|\"[^\"]*\"|[^\s,;]+)",
        r"\1[REDACTED]",
        detail,
    )
    return type(original).__name__, detail


from pathlib import Path

database_url = parse_database_url(settings.database_url)

certificate_path = (
    Path(__file__).resolve().parents[1]
    / "Certificates"
    / "ca.pem"
)

if database_url.query.get("sslmode") == "verify-full":
    if not certificate_path.is_file():
        raise RuntimeError("Database SSL certificate not found.")

    database_url = database_url.update_query_dict(
        {"sslrootcert": str(certificate_path)}
    )

engine = create_engine(
    database_url,
    pool_pre_ping=True,
)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def get_db() -> Iterator[Session]:
    with SessionLocal() as session:
        yield session
