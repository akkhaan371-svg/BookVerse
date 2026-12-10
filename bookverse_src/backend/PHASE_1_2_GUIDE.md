# BookVerse Phase 1–2: database and ebook content foundation

This update adds the data model for book editions, full-text chapters, ebook assets,
rights tracking, reader entitlements, bookmarks, highlights/notes, favourites,
reviews, refresh sessions and admin audit events. It also adds:

- `scripts/seed_catalogue.py`: imports the existing Flutter mock catalogue (180 books / 30 categories expected) idempotently.
- `scripts/import_gutenberg.py`: imports selected Project Gutenberg plain-text works as chapters after the catalogue is seeded.
- `app/services/object_storage.py`: private S3-compatible upload and short-lived download URL adapter.
- Alembic revision `0002_content_reader` for the additional tables.

## Important deployment safeguards

1. Keep the existing `backend/.env` and `backend/Certificates/ca.pem`; do not replace them with `.env.example`.
2. Back up the database before migrations. The current Aiven database was reported empty in the setup session, but verify that again before applying migrations.
3. Run `alembic upgrade head` only after inspecting `alembic history`, `alembic heads`, and confirming the database has no unexpected tables or Alembic version.
4. The migrations are additive. Do not use `drop_all` against the cloud database.
5. S3-compatible object storage is not automatically provisioned by Aiven PostgreSQL. Create a separate private S3-compatible bucket (for example Cloudflare R2 or AWS S3), then configure the S3 variables in `backend/.env`. The adapter does not expose a public bucket URL.
6. Do not expose a presigned URL until the future API has authenticated the user and checked a free-book or purchase entitlement. The current phase deliberately does not add unauthenticated upload/download routes.

## Windows PowerShell setup

Run from `C:\Users\PC\Music\BookVerse\backend`:

```powershell
python -m pip install -r requirements.txt
python -m compileall -q app migrations scripts
python -m pytest -v
python -m scripts.check_db
alembic heads
alembic history
```

Preview catalogue parsing (does not write to PostgreSQL):

```powershell
python -m scripts.seed_catalogue --dry-run
```

After migrations are reviewed and applied to the intended Aiven database, import the catalogue:

```powershell
python -m scripts.seed_catalogue
```

Preview Gutenberg content download and chapter splitting (no database writes):

```powershell
python -m scripts.import_gutenberg --dry-run
```

Import one selected title after confirming its catalogue row exists and checking
rights for the countries where the service will distribute it:

```powershell
python -m scripts.import_gutenberg --book-id BV001
```

The included manifest contains four classic works commonly treated as public domain
in the United States. Copyright duration and edition/translation status vary by
country. Verify local legal status and comply with Project Gutenberg's terms,
trademark, attribution and distribution requirements before publishing. Do not
import copyrighted books without permission or a suitable licence.

## Object storage configuration

Create a private bucket with an S3-compatible provider. Set these variables in the
local `backend/.env` (never commit or upload the real file):

```dotenv
S3_ENDPOINT_URL=https://YOUR_ACCOUNT_ID.r2.cloudflarestorage.com
S3_REGION=auto
S3_BUCKET=bookverse-private-ebooks
S3_ACCESS_KEY_ID=YOUR_ACCESS_KEY
S3_SECRET_ACCESS_KEY=YOUR_SECRET_KEY
S3_PRESIGN_TTL_SECONDS=300
```

For AWS S3, use its regional endpoint and region. The code stores only object keys,
MIME type, byte size and SHA-256 metadata in PostgreSQL. Keep the bucket private.

## What is not complete in this phase

This is the database/content foundation, not a finished production bookstore. API
routers for authentication, checkout, admin upload, reader entitlements and chapter
access, Flutter integration, object-storage provisioning, malware scanning, rate
limits, full test coverage and deployment remain subsequent phases. Do not describe
the app as production-ready until those workflows are implemented and tested.
