
"""Administrator API for BookVerse."""

from __future__ import annotations

import json
from decimal import Decimal
from uuid import uuid4

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import func, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import (
    User,
    Book,
    Category,
    Author,
    BookEdition,
    BookChapter,
    Order,
    AdminAuditLog,
)
from app.api.v1.auth import get_current_user


router = APIRouter(prefix="/admin", tags=["administration"])


# ---------------------------------------------------------
# ADMIN AUTHORIZATION
# ---------------------------------------------------------

def require_admin(
    user: User = Depends(get_current_user),
) -> User:
    if user.role != "admin":
        raise HTTPException(
            status_code=403,
            detail="Administrator access required.",
        )

    return user


# ---------------------------------------------------------
# AUDIT LOGGING
# ---------------------------------------------------------

def write_audit(
    db: Session,
    admin: User,
    action: str,
    entity_type: str,
    entity_id: str | None = None,
    details: dict | None = None,
) -> None:
    db.add(
        AdminAuditLog(
            admin_user_id=admin.id,
            action=action,
            entity_type=entity_type,
            entity_id=entity_id,
            details_json=json.dumps(details or {}),
        )
    )


# ---------------------------------------------------------
# REQUEST SCHEMAS
# ---------------------------------------------------------

class UserUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    role: Literal["reader", "admin"] | None = None
    is_active: bool | None = None


class BookCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: str | None = Field(default=None, min_length=1, max_length=16)
    category_id: int
    title: str = Field(min_length=1, max_length=400)
    author: str = Field(min_length=1)
    summary: str = ""
    cover_ref: str = ""
    price: Decimal = Field(ge=0, max_digits=10, decimal_places=2)
    access_type: Literal["free", "preview", "orderOnly"]
    featured: bool = False
    is_active: bool = True
    catalogue_order: int = 0


class BookUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    category_id: int | None = None
    title: str | None = Field(default=None, min_length=1, max_length=400)
    author: str | None = None
    summary: str | None = None
    cover_ref: str | None = None
    price: Decimal | None = Field(
        default=None, ge=0, max_digits=10, decimal_places=2
    )
    access_type: Literal["free", "preview", "orderOnly"] | None = None
    featured: bool | None = None
    is_active: bool | None = None
    catalogue_order: int | None = None


class CategoryCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1, max_length=120)
    display_order: int = 0


# ---------------------------------------------------------
# RESPONSE HELPERS
# ---------------------------------------------------------

def user_data(user: User) -> dict:
    return {
        "id": user.id,
        "name": user.name,
        "email": user.email,
        "role": user.role,
        "is_active": user.is_active,
        "joined_on": user.joined_on.isoformat(),
        "created_at": user.created_at.isoformat(),
    }


def book_data(book: Book) -> dict:
    return {
        "id": book.id,
        "category_id": book.category_id,
        "title": book.title,
        "author": book.author,
        "summary": book.summary,
        "cover_ref": book.cover_ref,
        "price": str(book.price),
        "access_type": book.access_type,
        "featured": book.featured,
        "is_active": book.is_active,
        "catalogue_order": book.catalogue_order,
    }


def check_category(db: Session, category_id: int) -> None:
    if db.get(Category, category_id) is None:
        raise HTTPException(
            status_code=404,
            detail="Category not found.",
        )


# ---------------------------------------------------------
# DASHBOARD
# ---------------------------------------------------------

@router.get("/dashboard")
def dashboard(
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    return {
        "total_users": db.scalar(
            select(func.count()).select_from(User)
        ) or 0,

        "active_users": db.scalar(
            select(func.count()).select_from(User).where(
                User.is_active.is_(True)
            )
        ) or 0,

        "total_books": db.scalar(
            select(func.count()).select_from(Book)
        ) or 0,

        "active_books": db.scalar(
            select(func.count()).select_from(Book).where(
                Book.is_active.is_(True)
            )
        ) or 0,

        "total_categories": db.scalar(
            select(func.count()).select_from(Category)
        ) or 0,

        "total_authors": db.scalar(
            select(func.count()).select_from(Author)
        ) or 0,

        "total_editions": db.scalar(
            select(func.count()).select_from(BookEdition)
        ) or 0,

        "total_chapters": db.scalar(
            select(func.count()).select_from(BookChapter)
        ) or 0,

        "total_orders": db.scalar(
            select(func.count()).select_from(Order)
        ) or 0,
    }


# ---------------------------------------------------------
# USER MANAGEMENT
# ---------------------------------------------------------

@router.get("/users")
def list_users(
    q: str | None = None,
    offset: int = Query(0, ge=0),
    limit: int = Query(30, ge=1, le=100),
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    stmt = select(User).order_by(User.created_at.desc())

    if q:
        search = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(
                User.name.ilike(search),
                User.email.ilike(search),
            )
        )

    users = db.scalars(
        stmt.offset(offset).limit(limit)
    ).all()

    return [user_data(user) for user in users]


@router.get("/users/{user_id}")
def get_user(
    user_id: str,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    user = db.get(User, user_id)

    if user is None:
        raise HTTPException(404, "User not found.")

    return user_data(user)


@router.patch("/users/{user_id}")
def update_user(
    user_id: str,
    data: UserUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    user = db.get(User, user_id)

    if user is None:
        raise HTTPException(404, "User not found.")

    changes = data.model_dump(exclude_unset=True)

    if not changes:
        raise HTTPException(400, "No changes supplied.")

    new_role = changes.get("role")

    if new_role is not None and user.id == admin.id:
        if new_role != "admin":
            raise HTTPException(
                400,
                "You cannot remove your own administrator role.",
            )

    if changes.get("is_active") is False and user.id == admin.id:
        raise HTTPException(
            400,
            "You cannot deactivate your own account.",
        )

    if user.role == "admin":
        will_lose_admin = (
            new_role == "reader"
            or changes.get("is_active") is False
        )

        if will_lose_admin:
            remaining_admins = db.scalar(
                select(func.count())
                .select_from(User)
                .where(
                    User.role == "admin",
                    User.is_active.is_(True),
                    User.id != user.id,
                )
            ) or 0

            if remaining_admins == 0:
                raise HTTPException(
                    400,
                    "At least one active administrator must remain.",
                )

    for field, value in changes.items():
        setattr(user, field, value)

    write_audit(
        db,
        admin,
        "update_user",
        "user",
        user.id,
        changes,
    )

    db.commit()
    db.refresh(user)

    return user_data(user)


# ---------------------------------------------------------
# BOOK MANAGEMENT
# ---------------------------------------------------------

@router.get("/books")
def list_books(
    q: str | None = None,
    offset: int = Query(0, ge=0),
    limit: int = Query(30, ge=1, le=100),
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    stmt = select(Book).order_by(Book.catalogue_order, Book.title)

    if q:
        search = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(
                Book.title.ilike(search),
                Book.author.ilike(search),
            )
        )

    books = db.scalars(
        stmt.offset(offset).limit(limit)
    ).all()

    return [book_data(book) for book in books]


@router.post("/books", status_code=201)
def create_book(
    data: BookCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    check_category(db, data.category_id)

    values = data.model_dump()

    book_id = values.pop("id") or uuid4().hex[:16]

    if db.get(Book, book_id) is not None:
        raise HTTPException(409, "Book ID already exists.")

    book = Book(id=book_id, **values)

    db.add(book)

    write_audit(
        db,
        admin,
        "create_book",
        "book",
        book_id,
        {"title": book.title},
    )

    try:
        db.commit()
        db.refresh(book)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            409,
            "Unable to create book. Check the supplied values.",
        )

    return book_data(book)


@router.get("/books/{book_id}")
def get_book(
    book_id: str,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    book = db.get(Book, book_id)

    if book is None:
        raise HTTPException(404, "Book not found.")

    return book_data(book)


@router.patch("/books/{book_id}")
def update_book(
    book_id: str,
    data: BookUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    book = db.get(Book, book_id)

    if book is None:
        raise HTTPException(404, "Book not found.")

    changes = data.model_dump(exclude_unset=True)

    if not changes:
        raise HTTPException(400, "No changes supplied.")

    if "category_id" in changes:
        check_category(db, changes["category_id"])

    for field, value in changes.items():
        setattr(book, field, value)

    write_audit(
        db,
        admin,
        "update_book",
        "book",
        book.id,
        changes,
    )

    try:
        db.commit()
        db.refresh(book)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            409,
            "Unable to update book. Check the supplied values.",
        )

    return book_data(book)


@router.delete("/books/{book_id}")
def deactivate_book(
    book_id: str,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    book = db.get(Book, book_id)

    if book is None:
        raise HTTPException(404, "Book not found.")

    # Soft deletion preserves historical orders and references.
    book.is_active = False

    write_audit(
        db,
        admin,
        "deactivate_book",
        "book",
        book.id,
        {"title": book.title},
    )

    db.commit()

    return {"message": "Book deactivated successfully."}


# ---------------------------------------------------------
# CATEGORY MANAGEMENT
# ---------------------------------------------------------

@router.get("/categories")
def list_categories(
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    categories = db.scalars(
        select(Category).order_by(
            Category.display_order,
            Category.name,
        )
    ).all()

    return [
        {
            "id": item.id,
            "name": item.name,
            "display_order": item.display_order,
        }
        for item in categories
    ]


@router.post("/categories", status_code=201)
def create_category(
    data: CategoryCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    category = Category(
        name=data.name.strip(),
        display_order=data.display_order,
    )

    if not category.name:
        raise HTTPException(400, "Category name is required.")

    db.add(category)
    db.flush()

    write_audit(
        db,
        admin,
        "create_category",
        "category",
        str(category.id),
        {"name": category.name},
    )

    try:
        db.commit()
        db.refresh(category)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            409,
            "A category with this name already exists.",
        )

    return {
        "id": category.id,
        "name": category.name,
        "display_order": category.display_order,
    }


# ---------------------------------------------------------
# AUDIT LOG
# ---------------------------------------------------------

@router.get("/audit-logs")
def list_audit_logs(
    offset: int = Query(0, ge=0),
    limit: int = Query(30, ge=1, le=100),
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    logs = db.scalars(
        select(AdminAuditLog)
        .order_by(AdminAuditLog.created_at.desc())
        .offset(offset)
        .limit(limit)
    ).all()

    return [
        {
            "id": item.id,
            "admin_user_id": item.admin_user_id,
            "action": item.action,
            "entity_type": item.entity_type,
            "entity_id": item.entity_id,
            "details": json.loads(item.details_json or "{}"),
            "created_at": item.created_at.isoformat(),
        }
        for item in logs
    ]



# ---------------------------------------------------------
# ORDER MANAGEMENT
# ---------------------------------------------------------

from typing import Literal
from pydantic import BaseModel, ConfigDict
from sqlalchemy.orm import selectinload
from app.models.entities import Order
from app.api.v1.orders import order_data


class AdminOrderUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: Literal[
        "confirmed",
        "processing",
        "shipped",
        "delivered",
        "cancelled",
    ]


@router.get("/orders")
def list_admin_orders(
    q: str | None = None,
    status: str | None = None,
    offset: int = Query(0, ge=0),
    limit: int = Query(30, ge=1, le=100),
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    stmt = (
        select(Order)
        .options(selectinload(Order.items))
        .order_by(Order.placed_at.desc(), Order.id.desc())
    )

    if q and q.strip():
        search = f"%{q.strip()}%"
        stmt = stmt.where(
            or_(
                Order.order_number.ilike(search),
                Order.customer_name.ilike(search),
                Order.email.ilike(search),
            )
        )

    if status:
        stmt = stmt.where(Order.status == status)

    orders = db.scalars(
        stmt.offset(offset).limit(limit)
    ).all()

    return [
        {
            **order_data(order),
            "user_id": order.user_id,
            "status_code": order.status,
        }
        for order in orders
    ]


@router.get("/orders/{order_id}")
def get_admin_order(
    order_id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    order = db.scalar(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.id == order_id)
    )

    if order is None:
        raise HTTPException(404, "Order not found.")

    return {
        **order_data(order),
        "user_id": order.user_id,
        "status_code": order.status,
    }


@router.patch("/orders/{order_id}")
def update_admin_order(
    order_id: int,
    data: AdminOrderUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    order = db.scalar(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.id == order_id)
        .with_for_update()
    )

    if order is None:
        raise HTTPException(404, "Order not found.")

    old_status = order.status

    allowed = {
        "demo_order_placed": {"confirmed", "cancelled"},
        "confirmed": {"processing", "cancelled"},
        "processing": {"shipped", "cancelled"},
        "shipped": {"delivered"},
        "delivered": set(),
        "cancelled": set(),
    }

    if data.status != old_status:
        if data.status not in allowed.get(old_status, set()):
            raise HTTPException(
                409,
                "Invalid order status transition.",
            )

        order.status = data.status

        write_audit(
            db,
            admin,
            "update_order_status",
            "order",
            str(order.id),
            {
                "order_number": order.order_number,
                "old_status": old_status,
                "new_status": data.status,
            },
        )

        try:
            db.commit()
            db.refresh(order)
        except Exception:
            db.rollback()
            raise

    return {
        **order_data(order),
        "user_id": order.user_id,
        "status_code": order.status,
    }

