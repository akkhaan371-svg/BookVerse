from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select, or_
from sqlalchemy.orm import Session, joinedload
from app.database import get_db
from app.models import Book, Category
from app.schemas.catalogue import BookOut, CategoryOut
router = APIRouter(tags=["catalogue"])
@router.get("/categories", response_model=list[CategoryOut])
def categories(db: Session = Depends(get_db)):
    return list(db.scalars(select(Category).order_by(Category.display_order, Category.name)))
@router.get("/books", response_model=list[BookOut])
def books(q: str | None = None, category_id: int | None = None, offset: int = Query(0, ge=0), limit: int = Query(30, ge=1, le=100), db: Session = Depends(get_db)):
    stmt = select(Book).where(Book.is_active.is_(True)).options(joinedload(Book.category)).order_by(Book.catalogue_order, Book.id)
    if category_id is not None: stmt = stmt.where(Book.category_id == category_id)
    if q: stmt = stmt.where(or_(Book.title.ilike(f"%{q}%"), Book.author.ilike(f"%{q}%"), Book.summary.ilike(f"%{q}%")))
    return list(db.scalars(stmt.offset(offset).limit(limit)).unique())
@router.get("/books/{book_id}", response_model=BookOut)
def book_detail(book_id: str, db: Session = Depends(get_db)):
    item = db.get(Book, book_id)
    if not item or not item.is_active: raise HTTPException(404, "Book not found")
    return item
