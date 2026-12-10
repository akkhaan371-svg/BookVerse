from fastapi.testclient import TestClient
from sqlalchemy.engine import make_url

from app.core.exceptions import DatabaseUnavailable
from app.core.config import ENV_FILE, Settings
from app.database import database_error_details, parse_database_url
from app.main import app

client = TestClient(app)


def test_health_reports_api_status_and_request_id() -> None:
    response = client.get("/api/v1/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": None}
    assert response.headers["X-Request-ID"]


def test_readiness_reports_database_available(monkeypatch) -> None:
    monkeypatch.setattr("app.api.v1.health.check_database", lambda: None)

    response = client.get("/api/v1/health/ready")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok"}


def test_readiness_returns_service_unavailable_when_database_is_down(
    monkeypatch,
) -> None:
    def raise_unavailable() -> None:
        raise DatabaseUnavailable

    monkeypatch.setattr("app.api.v1.health.check_database", raise_unavailable)

    response = client.get("/api/v1/health/ready")

    assert response.status_code == 503
    assert response.json()["error"]["code"] == "database_unavailable"
    assert response.json()["error"]["request_id"] == response.headers["X-Request-ID"]


def test_http_errors_use_centralized_error_response() -> None:
    response = client.get("/api/v1/does-not-exist")

    assert response.status_code == 404
    assert response.json()["error"]["code"] == "http_error"
    assert response.json()["error"]["message"] == "Not Found"


def test_settings_env_file_is_absolute_and_independent_of_working_directory(
    monkeypatch, tmp_path
) -> None:
    assert ENV_FILE.is_absolute()
    assert Settings.model_config["env_file"] == ENV_FILE

    test_env_file = tmp_path / "backend" / ".env"
    test_env_file.parent.mkdir()
    test_env_file.write_text(
        "DATABASE_URL=postgresql+psycopg://test_user@127.0.0.1/test_db\n",
        encoding="utf-8",
    )
    monkeypatch.setitem(Settings.model_config, "env_file", test_env_file)
    monkeypatch.chdir(tmp_path)
    settings = Settings()

    assert settings.database_url.endswith("/test_db")
    assert make_url(settings.database_url).host == "127.0.0.1"


def test_database_url_decodes_reserved_password_characters() -> None:
    url = parse_database_url(
        "postgresql+psycopg://bookverse_user:"
        "p%40ss%3A%2F%3F%23%25word@127.0.0.1:5432/bookverse_db"
    )

    assert url.drivername == "postgresql+psycopg"
    assert url.host == "127.0.0.1"
    assert url.database == "bookverse_db"
    assert url.password == "p@ss:/?#%word"


def test_database_error_details_redact_url_and_password() -> None:
    secret = "local-secret"
    url = (
        "postgresql+psycopg://bookverse_user:local%2Dsecret"
        "@127.0.0.1:5432/bookverse_db"
    )
    error_type, detail = database_error_details(
        RuntimeError(f"connection failed for {url}; password={secret}"),
        database_url=url,
    )

    assert error_type == "RuntimeError"
    assert "local-secret" not in detail
    assert "local%2Dsecret" not in detail
    assert "postgresql+psycopg://" not in detail
    assert "password=[REDACTED]" in detail


def test_database_dependency_closes_session_context(monkeypatch) -> None:
    from unittest.mock import MagicMock

    from app.database import get_db

    session = object()
    session_context = MagicMock()
    session_context.__enter__.return_value = session
    monkeypatch.setattr("app.database.SessionLocal", lambda: session_context)

    dependency = get_db()
    assert next(dependency) is session
    dependency.close()

    session_context.__exit__.assert_called_once()
