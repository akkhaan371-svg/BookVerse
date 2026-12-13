from alembic import op
import sqlalchemy as sa
revision = "a13f2026b001"
down_revision = "1a76f1d123b9"
branch_labels = None
depends_on = None

def upgrade():
    op.create_table("auth_rate_limits", sa.Column("key", sa.String(64), nullable=False), sa.Column("expires_at", sa.BigInteger(), nullable=False), sa.Column("count", sa.Integer(), nullable=False), sa.PrimaryKeyConstraint("key", "expires_at"))
    op.create_index("ix_auth_rate_limits_expires_at", "auth_rate_limits", ["expires_at"])

def downgrade():
    op.drop_index("ix_auth_rate_limits_expires_at", table_name="auth_rate_limits")
    op.drop_table("auth_rate_limits")
