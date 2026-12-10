"""Book editions, full text chapters, cloud assets and reader features.

Revision ID: 0002_content_reader
Revises: 0001_initial_domain_schema
"""
from alembic import op
from app.models import Base

revision = "0002_content_reader"
down_revision = "0001_initial_domain_schema"
branch_labels = None
depends_on = None

NEW_TABLES = (
    "authors", "book_authors", "book_editions", "book_chapters", "book_assets",
    "book_entitlements", "bookmarks", "reader_annotations", "favorites",
    "book_reviews", "reader_sessions", "admin_audit_logs",
)

def upgrade() -> None:
    bind = op.get_bind()
    Base.metadata.create_all(bind=bind, tables=[Base.metadata.tables[name] for name in NEW_TABLES])

def downgrade() -> None:
    # Only drops tables introduced by this revision; existing books/orders/users remain.
    bind = op.get_bind()
    Base.metadata.drop_all(bind=bind, tables=[Base.metadata.tables[name] for name in reversed(NEW_TABLES)])
