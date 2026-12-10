import json
import logging
from contextvars import ContextVar
from datetime import datetime, timezone
from typing import Any

from fastapi import Request

request_id_context: ContextVar[str] = ContextVar("request_id", default="-")
logger = logging.getLogger("bookverse")


class JsonFormatter(logging.Formatter):
    _structured_fields = (
        "event",
        "method",
        "path",
        "status_code",
        "duration_ms",
        "error_type",
        "detail",
    )

    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, Any] = {
            "timestamp": datetime.fromtimestamp(
                record.created, tz=timezone.utc
            ).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "request_id": request_id_context.get(),
        }
        for field in self._structured_fields:
            if hasattr(record, field):
                payload[field] = getattr(record, field)
        if record.exc_info:
            payload["exception"] = self.formatException(record.exc_info)
        return json.dumps(payload, ensure_ascii=True)


def configure_logging(level: str) -> None:
    handler = logging.StreamHandler()
    handler.setFormatter(JsonFormatter())
    logging.basicConfig(
        level=level,
        handlers=[handler],
        force=True,
    )


def get_request_id(request: Request) -> str:
    return getattr(request.state, "request_id", "-")
