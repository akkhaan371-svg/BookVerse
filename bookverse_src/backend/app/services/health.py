import logging

from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.core.exceptions import DatabaseUnavailable
from app.database import database_error_details, engine

logger = logging.getLogger("bookverse.database")


def check_database() -> None:
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
    except SQLAlchemyError as exc:
        error_type, detail = database_error_details(exc)
        logger.error(
            "database_readiness_check_failed",
            extra={
                "event": "database_readiness_check_failed",
                "error_type": error_type,
                "detail": detail,
            },
        )
        raise DatabaseUnavailable from exc
