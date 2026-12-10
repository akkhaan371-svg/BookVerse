
from datetime import datetime, timezone
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload

from app.database import get_db
from app.models import (
    Book,
    BookEdition,
    BookChapter,
    ShelfItem,
    ReadingProgress,
    ReadingHistory,
    CartItem,
    User,
)
from app.api.v1.auth import get_current_user

router = APIRouter(tags=["reading"])


# ============================================================
# Request schemas
# ============================================================

class ProgressRequest(BaseModel):
    progress: float = Field(ge=0, le=1)


class HistoryRequest(BaseModel):
    book_id: str
    activity_type: str = Field(min_length=1, max_length=24)


class CartRequest(BaseModel):
    quantity: int = Field(default=1, ge=1, le=10)


# ============================================================
# Helpers
# ============================================================

def require_book(db: Session, book_id: str) -> Book:
    book = db.get(Book, book_id)

    if not book or not book.is_active:
        raise HTTPException(status_code=404, detail="Book not found")

    return book


def book_response(book: Book) -> dict:
    return {
        "id": book.id,
        "title": book.title,
        "author": book.author,
        "summary": book.summary,
        "cover_ref": book.cover_ref,
        "price": float(book.price),
        "access_type": book.access_type,
        "featured": book.featured,
        "category_id": book.category_id,
        "category": book.category.name,
    }


# ============================================================
# My Shelf
# ============================================================

@router.get("/reading/shelf")
def get_shelf(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(ShelfItem)
        .where(ShelfItem.user_id == user.id)
        .order_by(ShelfItem.position)
    ).all()

    result = []

    for item in items:
        book = db.scalar(
            select(Book)
            .options(joinedload(Book.category))
            .where(
                Book.id == item.book_id,
                Book.is_active.is_(True),
            )
        )

        if book:
            result.append({
                "position": item.position,
                "book": book_response(book),
            })

    return result


@router.post("/reading/shelf/{book_id}")
def add_to_shelf(
    book_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    require_book(db, book_id)

    existing = db.get(ShelfItem, (user.id, book_id))

    if existing:
        return {"message": "Book already exists on shelf"}

    last_position = db.scalar(
        select(ShelfItem.position)
        .where(ShelfItem.user_id == user.id)
        .order_by(ShelfItem.position.desc())
        .limit(1)
    )

    item = ShelfItem(
        user_id=user.id,
        book_id=book_id,
        position=(last_position or 0) + 1,
    )

    db.add(item)
    db.commit()

    return {"message": "Book added to shelf", "book_id": book_id}


@router.delete("/reading/shelf/{book_id}")
def remove_from_shelf(
    book_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    item = db.get(ShelfItem, (user.id, book_id))

    if not item:
        raise HTTPException(status_code=404, detail="Book not found on shelf")

    db.delete(item)
    db.commit()

    return {"message": "Book removed from shelf"}


# ============================================================
# Reading Progress
# ============================================================

@router.get("/reading/progress")
def get_all_progress(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(ReadingProgress)
        .where(ReadingProgress.user_id == user.id)
    ).all()

    return [
        {
            "book_id": item.book_id,
            "progress": float(item.progress),
            "updated_at": item.updated_at.isoformat(),
        }
        for item in items
    ]


@router.put("/reading/progress/{book_id}")
def save_progress(
    book_id: str,
    data: ProgressRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    require_book(db, book_id)

    item = db.get(ReadingProgress, (user.id, book_id))

    if item is None:
        item = ReadingProgress(
            user_id=user.id,
            book_id=book_id,
            progress=Decimal(str(data.progress)),
            updated_at=datetime.now(timezone.utc),
        )
        db.add(item)
    else:
        item.progress = Decimal(str(data.progress))
        item.updated_at = datetime.now(timezone.utc)

    db.commit()

    return {
        "book_id": book_id,
        "progress": data.progress,
        "message": "Reading progress saved",
    }


# ============================================================
# Reading History
# ============================================================

@router.get("/reading/history")
def get_history(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(ReadingHistory)
        .where(ReadingHistory.user_id == user.id)
        .order_by(ReadingHistory.occurred_at.desc())
        .limit(100)
    ).all()

    return [
        {
            "id": item.id,
            "book_id": item.book_id,
            "book_title": item.book_title_snapshot,
            "activity_type": item.activity_type,
            "occurred_at": item.occurred_at.isoformat(),
        }
        for item in items
    ]


@router.post("/reading/history")
def add_history(
    data: HistoryRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    book = require_book(db, data.book_id)

    item = ReadingHistory(
        user_id=user.id,
        book_id=book.id,
        book_title_snapshot=book.title,
        activity_type=data.activity_type,
        occurred_at=datetime.now(timezone.utc),
    )

    db.add(item)
    db.commit()
    db.refresh(item)

    return {
        "id": item.id,
        "book_id": item.book_id,
        "book_title": item.book_title_snapshot,
        "activity_type": item.activity_type,
        "message": "Reading activity recorded",
    }


# ============================================================
# Shopping Cart
# ============================================================

@router.get("/reading/cart")
def get_cart(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(CartItem)
        .where(CartItem.user_id == user.id)
    ).all()

    return [
        {
            "book_id": item.book_id,
            "quantity": item.quantity,
        }
        for item in items
    ]


@router.post("/reading/cart/{book_id}")
def add_to_cart(
    book_id: str,
    data: CartRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    require_book(db, book_id)

    item = db.get(CartItem, (user.id, book_id))

    if item is None:
        item = CartItem(
            user_id=user.id,
            book_id=book_id,
            quantity=data.quantity,
        )
        db.add(item)
    else:
        new_quantity = item.quantity + data.quantity

        if new_quantity > 10:
            raise HTTPException(
                status_code=400,
                detail="Maximum quantity is 10",
            )

        item.quantity = new_quantity

    db.commit()

    return {
        "book_id": book_id,
        "quantity": item.quantity,
        "message": "Cart updated",
    }


@router.put("/reading/cart/{book_id}")
def update_cart_quantity(
    book_id: str,
    data: CartRequest,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    item = db.get(CartItem, (user.id, book_id))

    if not item:
        raise HTTPException(status_code=404, detail="Cart item not found")

    item.quantity = data.quantity
    db.commit()

    return {
        "book_id": book_id,
        "quantity": item.quantity,
        "message": "Cart quantity updated",
    }


@router.delete("/reading/cart/{book_id}")
def remove_from_cart(
    book_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    item = db.get(CartItem, (user.id, book_id))

    if not item:
        raise HTTPException(status_code=404, detail="Cart item not found")

    db.delete(item)
    db.commit()

    return {"message": "Cart item removed"}


# ============================================================
# Existing Book Editions
# ============================================================

@router.get("/books/{book_id}/editions")
def get_book_editions(
    book_id: str,
    db: Session = Depends(get_db),
):
    book = db.get(Book, book_id)

    if not book or not book.is_active:
        raise HTTPException(404, "Book not found")

    editions = db.scalars(
        select(BookEdition).where(
            BookEdition.book_id == book_id,
            BookEdition.is_active.is_(True),
        )
    ).all()

    return [
        {
            "id": e.id,
            "book_id": e.book_id,
            "edition_name": e.edition_name,
            "language": e.language,
            "content_format": e.content_format,
            "rights_status": e.rights_status,
            "is_readable": e.is_readable,
        }
        for e in editions
    ]


@router.get("/editions/{edition_id}/chapters")
def get_chapters(
    edition_id: int,
    db: Session = Depends(get_db),
):
    edition = db.get(BookEdition, edition_id)

    if not edition or not edition.is_active or not edition.is_readable:
        raise HTTPException(404, "Readable edition not found")

    chapters = db.scalars(
        select(BookChapter)
        .where(BookChapter.edition_id == edition_id)
        .order_by(BookChapter.chapter_number)
    ).all()

    return [
        {
            "id": c.id,
            "chapter_number": c.chapter_number,
            "title": c.title,
            "word_count": c.word_count,
        }
        for c in chapters
    ]


@router.get("/editions/{edition_id}/chapters/{chapter_number}")
def get_chapter(
    edition_id: int,
    chapter_number: int,
    db: Session = Depends(get_db),
):
    edition = db.get(BookEdition, edition_id)

    if not edition or not edition.is_active or not edition.is_readable:
        raise HTTPException(404, "Readable edition not found")

    chapter = db.scalar(
        select(BookChapter).where(
            BookChapter.edition_id == edition_id,
            BookChapter.chapter_number == chapter_number,
        )
    )

    if not chapter:
        raise HTTPException(404, "Chapter not found")

    return {
        "id": chapter.id,
        "edition_id": chapter.edition_id,
        "chapter_number": chapter.chapter_number,
        "title": chapter.title,
        "body_text": chapter.body_text,
        "word_count": chapter.word_count,
    }
