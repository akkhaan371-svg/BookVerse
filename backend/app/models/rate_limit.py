from sqlalchemy import String, BigInteger, Integer, Index
from sqlalchemy.orm import Mapped, mapped_column
from .base import Base

class AuthRateLimit(Base):
    __tablename__ = "auth_rate_limits"
    key: Mapped[str] = mapped_column(String(64), primary_key=True)
    expires_at: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    count: Mapped[int] = mapped_column(Integer, nullable=False)
    __table_args__ = (Index("ix_auth_rate_limits_expires_at", "expires_at"),)
