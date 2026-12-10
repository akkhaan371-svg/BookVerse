# BookVerse backend

The backend is a synchronous FastAPI service using SQLAlchemy 2, Psycopg 3,
Alembic, and Pydantic Settings. It is separate from the Flutter application;
this setup does not connect or change any Flutter screens.

## Requirements

- Python 3.13
- PostgreSQL 17
- The local database `bookverse_db` and role `bookverse_user`

From the repository root, activate the existing virtual environment and install
the backend dependencies:

```powershell
.\backend\.venv\Scripts\Activate.ps1
python -m pip install -r .\backend\requirements.txt
Set-Location .\backend
```

Create a local environment file and edit it to use the password configured for
`bookverse_user`. Do not commit `.env` or share its contents:

```powershell
Copy-Item .env.example .env
```

`DATABASE_URL` must use the `postgresql+psycopg` scheme. Percent-encode reserved
characters in the password as required by URL syntax (for example, `@` as
`%40`, `:` as `%3A`, and `/` as `%2F`). The sample file uses a placeholder
password; the application does not provide or request credentials. The `.env`
file is resolved relative to the backend source, not the current working
directory. `LOG_LEVEL` defaults to `INFO`.

## Database migrations

Alembic is configured to read `DATABASE_URL` and the application's SQLAlchemy
metadata. No domain tables or migration revisions are included in this initial
foundation. Once models are added, generate and apply a revision from `backend/`:

```powershell
alembic revision --autogenerate -m "describe schema change"
alembic upgrade head
```

Check database connectivity independently:

```powershell
python -m scripts.check_db
```

## Run the API

From `backend/`, start the development server:

```powershell
python -m uvicorn app.main:app --reload
```

- API health: <http://127.0.0.1:8000/api/v1/health>
- Database readiness: <http://127.0.0.1:8000/api/v1/health/ready>
- OpenAPI UI: <http://127.0.0.1:8000/docs>
- OpenAPI schema: <http://127.0.0.1:8000/openapi.json>

The health endpoint reports process health only. The readiness endpoint runs
`SELECT 1` against PostgreSQL and returns HTTP 503 if the database is
unavailable.

## Tests

Run the automated suite from `backend/`:

```powershell
python -m pytest
```

The endpoint tests do not require a live database. Readiness behavior is tested
with the database check replaced in the test client; use the readiness endpoint
or `scripts/check_db.py` to verify a local PostgreSQL connection.
