from datetime import timezone
from decimal import Decimal
from typing import Literal
from hashlib import sha256

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field, ConfigDict
from sqlalchemy import select, update, delete
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, selectinload

from app.database import get_db
from app.models.entities import User, Book, Order, OrderItem, CartItem
from app.api.v1.auth import get_current_user

router = APIRouter(prefix="/orders", tags=["orders"])

FREE_DELIVERY_FROM = Decimal("50.00")
STANDARD_DELIVERY = Decimal("4.99")


class OrderLineCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    book_id: str = Field(min_length=1, max_length=16)
    quantity: int = Field(ge=1, le=10)


class OrderCreate(BaseModel):
    model_config = ConfigDict(
        extra="forbid",
        str_strip_whitespace=True
    )

    request_id: str = Field(pattern=r"^[a-f0-9]{32}$")
    customer_name: str = Field(min_length=2, max_length=160)
    email: str = Field(min_length=5, max_length=320)
    phone: str = Field(min_length=7, max_length=40)
    address: str = Field(min_length=8, max_length=2000)
    city: str = Field(min_length=1, max_length=120)
    country: str = Field(min_length=1, max_length=120)

    payment_method: Literal[
        "Cash on Delivery",
        "Card on Delivery (Demo)",
        "Bank Transfer (Demo)"
    ]

    items: list[OrderLineCreate] = Field(
        min_length=1,
        max_length=200
    )


def order_data(order: Order) -> dict:
    placed = order.placed_at

    if placed.tzinfo is None:
        placed = placed.replace(tzinfo=timezone.utc)

    return {
        "id": order.id,
        "orderNumber": order.order_number,
        "placedOn": placed.isoformat(),
        "currency": order.currency,
        "subtotal": float(order.subtotal),
        "delivery": float(order.delivery),
        "total": float(order.total),
        "customerName": order.customer_name,
        "email": order.email,
        "phone": order.phone,
        "address": order.address,
        "city": order.city,
        "country": order.country,
        "paymentMethod": order.payment_method,
        "status": order.status.replace("_", " ").capitalize(),
        "items": [
            {
                "bookId": item.book_id,
                "title": item.title_snapshot,
                "author": item.author_snapshot,
                "price": float(item.unit_price),
                "quantity": item.quantity,
            }
            for item in order.items
        ],
    }


def replay_order(db: Session, number: str, user_id: str, data: OrderCreate):
    existing = db.scalar(
        select(Order).options(selectinload(Order.items))
        .where(Order.order_number == number)
    )
    if existing is None:
        return None
    fields = ("customer_name", "email", "phone", "address", "city",
              "country", "payment_method")
    if (existing.user_id != user_id
        or any(getattr(existing, f) != getattr(data, f) for f in fields)
        or sorted((i.book_id, i.quantity) for i in existing.items)
        != sorted((i.book_id, i.quantity) for i in data.items)):
        raise HTTPException(409, "Order request ID already used.")
    return order_data(existing)


@router.post("", status_code=201)
def create_order(
    data: OrderCreate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    if not user.is_active:
        raise HTTPException(403, "Account is inactive.")

    if "@" not in data.email:
        raise HTTPException(422, "Invalid email address.")

    user_id = user.id
    number = "BV-I" + sha256(
        f"{user_id}:{data.request_id}".encode("utf-8")
    ).hexdigest()[:28].upper()
    existing = replay_order(db, number, user_id, data)
    if existing is not None:
        return existing

    seen = set()
    subtotal = Decimal("0.00")
    items = []

    for line in data.items:
        if line.book_id in seen:
            raise HTTPException(400, "Duplicate book in order.")

        seen.add(line.book_id)

        book = db.get(Book, line.book_id)

        if book is None or not book.is_active:
            raise HTTPException(
                404,
                f"Book {line.book_id} is unavailable."
            )

        price = Decimal(str(book.price))
        subtotal += price * line.quantity

        items.append(
            OrderItem(
                book_id=book.id,
                title_snapshot=book.title,
                author_snapshot=book.author,
                unit_price=price,
                quantity=line.quantity,
            )
        )

    delivery = (
        Decimal("0.00")
        if subtotal >= FREE_DELIVERY_FROM
        else STANDARD_DELIVERY
    )

    total = subtotal + delivery

    if total > Decimal("99999999.99"):
        raise HTTPException(400, "Order total exceeds allowed limit.")

    order = Order(
        order_number=number,
        user_id=user.id,
        currency="USD",
        subtotal=subtotal,
        delivery=delivery,
        total=total,
        status="demo_order_placed",
        payment_method=data.payment_method,
        customer_name=data.customer_name,
        email=data.email,
        phone=data.phone,
        address=data.address,
        city=data.city,
        country=data.country,
        items=items,
    )

    try:
        db.add(order)
        db.flush()

        # Only a newly inserted order consumes cart quantities.
        for line in data.items:
            db.execute(delete(CartItem).where(
                CartItem.user_id == user_id, CartItem.book_id == line.book_id,
                CartItem.quantity <= line.quantity,
            ))
            db.execute(update(CartItem).where(
                CartItem.user_id == user_id, CartItem.book_id == line.book_id,
                CartItem.quantity > line.quantity,
            ).values(quantity=CartItem.quantity - line.quantity))

        result = order_data(order)

        db.commit()
        return result

    except IntegrityError:
        db.rollback()
        existing = replay_order(db, number, user_id, data)
        if existing is not None:
            return existing
        raise
    except Exception:
        db.rollback()
        raise


@router.get("")
def get_orders(
    offset: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=100),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    orders = db.scalars(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.user_id == user.id)
        .order_by(Order.placed_at.desc(), Order.id.desc())
        .offset(offset)
        .limit(limit)
    ).all()

    return [order_data(order) for order in orders]


@router.get("/{order_id}")
def get_order(
    order_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    order = db.scalar(
        select(Order)
        .options(selectinload(Order.items))
        .where(
            Order.id == order_id,
            Order.user_id == user.id,
        )
    )

    if order is None:
        raise HTTPException(404, "Order not found.")

    return order_data(order)