# BookVerse PostgreSQL database

The initial domain schema is defined in `backend/app/models/entities.py` and installed by Alembic revision `0001_initial_domain_schema`.

Apply from the `backend` directory after setting `DATABASE_URL` in the environment or `backend/.env`:

```powershell
python -m pip install -r requirements.txt
alembic upgrade head
```

For Aiven, use the PostgreSQL connection details from the Aiven console and enable TLS certificate verification using the service CA certificate. Do not commit credentials or certificates. Rotate any password that has been shared in chat or source archives.

The schema is not yet a production-ready deployment: catalogue seeding, authentication, user-owned data APIs, admin permissions and integration tests remain outstanding. Do not point the Flutter production app at this database until those milestones are complete.
