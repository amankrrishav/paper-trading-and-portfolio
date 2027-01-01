from datetime import datetime

from typing import Any
from decimal import Decimal

from sqlalchemy import Text, Numeric, ForeignKey, Boolean, CheckConstraint, DateTime, Index, UniqueConstraint, Uuid, func
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column
from sqlalchemy.dialects.postgresql import JSONB

from uuid import UUID

class Base(DeclarativeBase):
    pass

class UserRow(Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(Text)
    email: Mapped[str] = mapped_column(Text, unique=True)
    hashed_password: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    
class AccountRow(Base):
    __tablename__ = "accounts"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    symbol: Mapped[str] = mapped_column(Text)
    balance: Mapped[Decimal] = mapped_column(Numeric(12,2),server_default="0")
    is_market: Mapped[bool] = mapped_column(Boolean, server_default="false")
    __table_args__ =(
        UniqueConstraint("user_id","symbol"),
        CheckConstraint("is_market OR balance >=0"),
    )

class PriceRow(Base):
    __tablename__ = "prices"
    symbol: Mapped[str] = mapped_column(primary_key=True)
    price: Mapped[Decimal] = mapped_column(Numeric(12,2))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    __table_args__ =(
        CheckConstraint("price > 0"),
    )

class OrderRow(Base):
    __tablename__ = "orders"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    type: Mapped[str] = mapped_column(Text)
    symbol: Mapped[str] = mapped_column(Text, ForeignKey("prices.symbol"))
    quantity: Mapped[int]
    price: Mapped[Decimal] = mapped_column(Numeric(12,2))
    status: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    __table_args__=(
        CheckConstraint("type IN ('BUY','SELL')"),
        CheckConstraint("quantity >0"),
        CheckConstraint("price >0"),
        CheckConstraint("status IN ('FILLED','REJECTED')"),
        Index("ix_orders_user_created","user_id", "created_at"),
        Index("ix_orders_status_symbol","status","symbol"),
    )
    
class TransferRow(Base):
    __tablename__ = "transfers"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    order_id: Mapped[int | None] = mapped_column(ForeignKey("orders.id"), unique=True)
    type: Mapped[str] = mapped_column(Text)
    memo: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    __table_args__=(
        CheckConstraint("type IN ('DEPOSIT','REVERSAL','BUY','SELL')"),
    )
    
class EntryRow(Base):
    __tablename__ = "entries"
    id: Mapped[int] = mapped_column(primary_key=True)
    transfer_id: Mapped[int] = mapped_column(ForeignKey("transfers.id"))
    account_id: Mapped[int] = mapped_column(ForeignKey("accounts.id"))
    amount: Mapped[Decimal] = mapped_column(Numeric(12,2))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=func.now())
    __table_args__=(
        CheckConstraint("amount <> 0"),
        Index("ix_entries_account_created","account_id", "created_at"),   
    )
    
class IdempotencyRow(Base):
    __tablename__ = "idempotency_keys"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int ] = mapped_column(ForeignKey("users.id"))
    order_id: Mapped[int | None] = mapped_column(ForeignKey("orders.id"))
    request_hash: Mapped[str] = mapped_column(Text)
    key: Mapped[UUID] = mapped_column(Uuid(as_uuid=True))
    response_status: Mapped[int | None]
    response: Mapped[dict[str,Any] | None] = mapped_column(JSONB) 
    __table_args__=(
        UniqueConstraint("user_id", "key"),
    )