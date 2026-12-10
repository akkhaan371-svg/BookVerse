"""Idempotently import the existing 180-book Flutter mock catalogue into PostgreSQL.
Run from backend/: python -m scripts.seed_catalogue [--dry-run]
"""
from __future__ import annotations
import argparse, re, sys
from decimal import Decimal
from pathlib import Path
from sqlalchemy import select

PROJECT_ROOT = Path(__file__).resolve().parents[2]
DART_FILE = PROJECT_ROOT / "lib" / "mock" / "mock_books.dart"


def unquote(value: str) -> str:
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
        return value[1:-1].replace("\\'", "'").replace('\\"', '"')
    return value


def field(block: str, name: str, default: str = "") -> str:
    match = re.search(rf"(?ms)^\s*{re.escape(name)}\s*:\s*(['\"])(.*?)\1\s*,?\s*$", block)
    return match.group(2).replace("\\'", "'").replace('\\"', '"') if match else default


def parse_catalogue(path: Path):
    text = path.read_text(encoding="utf-8")
    category_section = text.split("static const List<String> categories = [", 1)[1].split("];", 1)[0]
    categories = re.findall(r"(['\"])(.*?)\1\s*,", category_section)
    category_names = [v for _, v in categories]
    books_section = text.split("static const List<Book> all = [", 1)[1]
    blocks = re.findall(r"Book\((.*?)\n\s*\),", books_section, re.S)
    books = []
    for block in blocks:
        book_id = field(block, "id")
        if not book_id:
            continue
        price_match = re.search(r"(?m)^\s*price:\s*([0-9]+(?:\.[0-9]+)?)\s*,", block)
        access_match = re.search(r"BookAccess\.(free|preview|orderOnly)", block)
        featured_match = re.search(r"(?m)^\s*featured:\s*(true|false)", block)
        books.append({
            "id": book_id, "title": field(block, "title"), "author": field(block, "author"),
            "category": field(block, "category"), "summary": field(block, "summary"),
            "cover": field(block, "cover"),
            "price": Decimal(price_match.group(1)) if price_match else Decimal("0"),
            "access": access_match.group(1) if access_match else "preview",
            "featured": featured_match.group(1) == "true" if featured_match else False,
        })
    return category_names, books


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--source", type=Path, default=DART_FILE)
    args = parser.parse_args()
    if not args.source.is_file():
        print(f"Catalogue source not found: {args.source}", file=sys.stderr); return 2
    categories, books = parse_catalogue(args.source)
    print(f"Parsed {len(categories)} categories and {len(books)} books from {args.source}")
    if len(books) < 150:
        raise RuntimeError("Expected at least 150 books; refusing to seed a partial/incorrect parse.")
    if args.dry_run:
        for item in books[:5]: print(item["id"], item["title"], item["category"])
        return 0
    from app.database import SessionLocal
    from app.models import Book, Category
    with SessionLocal() as db:
        try:
            category_map = {}
            for order, name in enumerate(categories):
                row = db.scalar(select(Category).where(Category.name == name))
                if row is None:
                    row = Category(name=name, display_order=order); db.add(row); db.flush()
                else:
                    row.display_order = order
                category_map[name] = row.id
            created = updated = 0
            for order, item in enumerate(books):
                if item["category"] not in category_map:
                    raise RuntimeError(f"Unknown category {item['category']} for {item['id']}")
                row = db.get(Book, item["id"])
                values = dict(category_id=category_map[item["category"]], title=item["title"],
                              author=item["author"], summary=item["summary"], cover_ref=item["cover"],
                              price=item["price"], access_type=item["access"], featured=item["featured"],
                              is_active=True, catalogue_order=order)
                if row is None:
                    db.add(Book(id=item["id"], **values)); created += 1
                else:
                    for key, value in values.items(): setattr(row, key, value)
                    updated += 1
            db.commit()
            print(f"Catalogue import complete: {created} created, {updated} updated, {len(categories)} categories.")
        except Exception:
            db.rollback(); raise
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
