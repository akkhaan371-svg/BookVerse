from datetime import datetime, timezone
from app.models.entities import ChapterBookmark

from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select, func
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import (
    User,
    Book,
    CartItem,
    ShelfItem,
    ReadingProgress,
    ReadingHistory,
)
from app.api.v1.auth import get_current_user

router = APIRouter(prefix="/library", tags=["user library"])


# -------------------------------
# Request schemas
# -------------------------------

class CartUpdate(BaseModel):
    quantity: int = Field(ge=1, le=10)


class ProgressUpdate(BaseModel):
    progress: float = Field(ge=0, le=1)


class HistoryCreate(BaseModel):
    activity_type: str = Field(default="opened", max_length=24)


# -------------------------------
# Helpers
# -------------------------------

def book_data(book):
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
    }


# -------------------------------
# MY SHELF
# -------------------------------

@router.get("/shelf")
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
        book = db.get(Book, item.book_id)
        if book and book.is_active:
            result.append(book_data(book))

    return result


@router.post("/shelf/{book_id}")
def add_to_shelf(
    book_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    book = db.get(Book, book_id)

    if not book or not book.is_active:
        raise HTTPException(404, "Book not found")

    existing = db.get(ShelfItem, (user.id, book_id))

    if existing:
        return {"message": "Book already exists on shelf"}

    position = db.scalar(
        select(func.count())
        .select_from(ShelfItem)
        .where(ShelfItem.user_id == user.id)
    ) or 0

    db.add(
        ShelfItem(
            user_id=user.id,
            book_id=book_id,
            position=position,
        )
    )

    db.commit()

    return {"message": "Book added to shelf"}


@router.delete("/shelf/{book_id}")
def remove_from_shelf(
    book_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    item = db.get(ShelfItem, (user.id, book_id))

    if not item:
        raise HTTPException(404, "Book not found on shelf")

    db.delete(item)
    db.commit()

    return {"message": "Book removed from shelf"}


# -------------------------------
# CART
# -------------------------------

@router.get("/cart")
def get_cart(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(CartItem).where(CartItem.user_id == user.id)
    ).all()

    result = []

    for item in items:
        book = db.get(Book, item.book_id)

        if book and book.is_active:
            result.append({
                "book": book_data(book),
                "quantity": item.quantity,
                "line_total": float(book.price * item.quantity),
            })

    return result


@router.put("/cart/{book_id}")
def update_cart(
    book_id: str,
    data: CartUpdate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    book = db.get(Book, book_id)

    if not book or not book.is_active:
        raise HTTPException(404, "Book not found")

    item = db.get(CartItem, (user.id, book_id))

    if item:
        item.quantity = data.quantity
    else:
        db.add(
            CartItem(
                user_id=user.id,
                book_id=book_id,
                quantity=data.quantity,
            )
        )

    db.commit()

    return {"message": "Cart updated"}


@router.delete("/cart/{book_id}")
def remove_from_cart(
    book_id: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    item = db.get(CartItem, (user.id, book_id))

    if not item:
        raise HTTPException(404, "Item not found in cart")

    db.delete(item)
    db.commit()

    return {"message": "Item removed from cart"}


@router.delete("/cart")
def clear_cart(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(CartItem).where(CartItem.user_id == user.id)
    ).all()

    for item in items:
        db.delete(item)

    db.commit()

    return {"message": "Cart cleared"}


# -------------------------------
# READING PROGRESS
# -------------------------------

@router.get("/progress")
def get_progress(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    items = db.scalars(
        select(ReadingProgress).where(
            ReadingProgress.user_id == user.id
        )
    ).all()

    return [
        {
            "book_id": item.book_id,
            "progress": float(item.progress),
            "updated_at": item.updated_at.isoformat(),
        }
        for item in items
    ]


@router.put("/progress/{book_id}")
def save_progress(
    book_id: str,
    data: ProgressUpdate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    book = db.get(Book, book_id)

    if not book or not book.is_active:
        raise HTTPException(404, "Book not found")

    item = db.get(ReadingProgress, (user.id, book_id))

    if item:
        item.progress = Decimal(str(data.progress))
        item.updated_at = datetime.now(timezone.utc)
    else:
        db.add(
            ReadingProgress(
                user_id=user.id,
                book_id=book_id,
                progress=Decimal(str(data.progress)),
            )
        )

    db.commit()

    return {
        "message": "Reading progress saved",
        "book_id": book_id,
        "progress": data.progress,
    }


# -------------------------------
# READING HISTORY
# -------------------------------

@router.get("/history")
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


@router.post("/history/{book_id}")
def add_history(
    book_id: str,
    data: HistoryCreate,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    book = db.get(Book, book_id)

    if not book or not book.is_active:
        raise HTTPException(404, "Book not found")

    db.add(
        ReadingHistory(
            user_id=user.id,
            book_id=book.id,
            book_title_snapshot=book.title,
            activity_type=data.activity_type,
        )
    )

    db.commit()

    return {"message": "Reading activity saved"}


class BookmarkUpdate(BaseModel):
    chapter_title: str = Field(max_length=1000)

@router.get("/bookmarks")
def get_bookmarks(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    rows = db.scalars(select(ChapterBookmark).where(ChapterBookmark.user_id == user.id)).all()
    return [{"book_id": r.book_id, "chapter_number": r.chapter_number, "chapter_title": r.chapter_title, "saved_at": r.saved_at.isoformat()} for r in rows]

@router.put("/bookmarks/{book_id}/{chapter_number}")
def put_bookmark(book_id: str, chapter_number: int, data: BookmarkUpdate, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    book = db.get(Book, book_id)
    if not book or not book.is_active or chapter_number < 1:
        raise HTTPException(404, "Book or chapter unavailable")
    row = db.get(ChapterBookmark, (user.id, book_id, chapter_number))
    if row is None:
        db.add(ChapterBookmark(user_id=user.id, book_id=book_id, chapter_number=chapter_number, chapter_title=data.chapter_title))
    else:
        row.chapter_title = data.chapter_title
    db.commit()
    return {"message": "Bookmark saved"}

@router.delete("/bookmarks/{book_id}/{chapter_number}")
def delete_bookmark(book_id: str, chapter_number: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    row = db.get(ChapterBookmark, (user.id, book_id, chapter_number))
    if row is not None:
        db.delete(row)
        db.commit()
    return {"message": "Bookmark removed"}

@router.delete("/history")
def clear_history(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    for row in db.scalars(select(ReadingHistory).where(ReadingHistory.user_id == user.id)).all():
        db.delete(row)
    db.commit()
    return {"message": "History cleared"}
