from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict

ENV_FILE = Path(__file__).resolve().parents[2] / ".env"


class Settings(BaseSettings):

    # Application environment
    app_env: Literal["development", "production"] = "development"

    # PostgreSQL database
    database_url: str = (
        "postgresql+psycopg://bookverse_user@localhost:5432/bookverse_db"
    )

    # Application logging
    log_level: Literal[
        "CRITICAL", "ERROR", "WARNING", "INFO", "DEBUG"
    ] = "INFO"

    # JWT authentication
    jwt_secret_key: str = ""
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 7

    # S3-compatible cloud ebook storage
    s3_endpoint_url: str | None = None
    s3_region: str = "auto"
    s3_bucket: str | None = None
    s3_access_key_id: str | None = None
    s3_secret_access_key: str | None = None
    s3_public_base_url: str | None = None
    s3_presign_ttl_seconds: int = 300

    # Environment configuration
    model_config = SettingsConfigDict(
        env_file=ENV_FILE,
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )


@lru_cache
def get_settings() -> Settings:
    settings = Settings()

    # Production security validation
    if settings.app_env == "production":

        if len(settings.jwt_secret_key.strip()) < 32:
            raise RuntimeError(
                "Production JWT secret is missing or too short."
            )

        if settings.jwt_algorithm != "HS256":
            raise RuntimeError(
                "Unsupported production JWT algorithm."
            )

    return settings