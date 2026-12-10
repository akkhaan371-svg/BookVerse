"""Initial BookVerse commerce and reader schema.

Revision ID: 0001_initial_domain_schema
Revises:
"""
from alembic import op
from app.models import Base

revision = "0001_initial_domain_schema"
down_revision = None
branch_labels = None
depends_on = None

INITIAL_TABLES = ("users", "categories", "books", "cart_items", "user_shelves",
                  "reading_progress", "reading_history", "orders", "order_items")

def upgrade() -> None:
    bind = op.get_bind()
    Base.metadata.create_all(bind=bind, tables=[Base.metadata.tables[name] for name in INITIAL_TABLES])

def downgrade() -> None:
    # Deliberately do not use metadata.drop_all(): downgrade must only drop
    # tables owned by this revision, in reverse dependency order.
    bind = op.get_bind()
    Base.metadata.drop_all(bind=bind, tables=[Base.metadata.tables[name] for name in reversed(INITIAL_TABLES)])
