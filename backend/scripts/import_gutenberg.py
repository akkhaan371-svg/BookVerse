"""Import selected Project Gutenberg public-domain source texts into BookVerse.

Run only after catalogue books/categories exist. Check the rights status for the
countries where BookVerse will operate before publishing. Project Gutenberg
terms/trademark requirements also apply; this script retains source attribution.
"""
from __future__ import annotations
import argparse
import re
import sys
from pathlib import Path
import httpx
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import SessionLocal
from app.models import Book, BookEdition, BookChapter

# Stable Gutenberg work IDs. These are classic works generally public domain in
# the United States; status can differ by country and by edition/translation.
WORKS = [
    {"book_id": "BV001", "title": "Pride and Prejudice", "author": "Jane Austen", "gutenberg_id": 1342},
    {"book_id": "BV002", "title": "Jane Eyre", "author": "Charlotte Bronte", "gutenberg_id": 1260},
    {"book_id": "BV003", "title": "Wuthering Heights", "author": "Emily Bronte", "gutenberg_id": 768},
    {"book_id": "BV004", "title": "Great Expectations", "author": "Charles Dickens", "gutenberg_id": 1400},
]


def fetch_text(gid: int) -> tuple[str, str]:
    urls = [f"https://www.gutenberg.org/cache/epub/{gid}/pg{gid}.txt",
            f"https://www.gutenberg.org/files/{gid}/{gid}-0.txt",
            f"https://www.gutenberg.org/files/{gid}/{gid}.txt"]
    errors = []
    with httpx.Client(timeout=45, follow_redirects=True, headers={"User-Agent": "BookVerseEducationalImporter/1.0"}) as client:
        for url in urls:
            try:
                response = client.get(url)
                if response.status_code == 200 and len(response.text) > 1000:
                    return response.text, url
                errors.append(f"{response.status_code} {url}")
            except httpx.HTTPError as exc:
                errors.append(str(exc))
    raise RuntimeError("Could not retrieve Gutenberg text: " + "; ".join(errors))


def strip_gutenberg_boilerplate(text: str) -> str:
    start = re.search(r"\*\*\*\s*START OF (?:THE|THIS) PROJECT GUTENBERG EBOOK.*?\*\*\*", text, re.I | re.S)
    end = re.search(r"\*\*\*\s*END OF (?:THE|THIS) PROJECT GUTENBERG EBOOK.*?\*\*\*", text, re.I | re.S)
    if start:
        text = text[start.end():]
    if end:
        text = text[:end.start()]
    return text.replace("\r\n", "\n").strip()



def split_chapters(text: str) -> list[tuple[str, str]]:
    """
    Split Gutenberg plain-text books into chapters.
    Supports Roman numerals, Arabic numbers and
    punctuation such as periods and closing brackets.
    """

    pattern = re.compile(
        r"(?im)^\s*(CHAPTER\s+(?:[IVXLCDM]+|\d+|THE\s+[A-Z ]+))\s*[\].:;]*\s*$"
    )

    matches = list(pattern.finditer(text))

    if not matches:
        return [("Full text", text)]

    chunks: list[tuple[str, str]] = []

    prefix = text[:matches[0].start()].strip()

    if len(prefix) > 100:
        chunks.append(("Preface", prefix))

    for i, match in enumerate(matches):
        end = (
            matches[i + 1].start()
            if i + 1 < len(matches)
            else len(text)
        )

        body = text[match.end():end].strip()

        if body:
            chunks.append((match.group(1).title(), body))

    return chunks



def import_work(db: Session, work: dict, dry_run: bool) -> str:
    book = db.get(Book, work["book_id"])
    if not book:
        return f"SKIP {work['book_id']}: book is not in the catalogue yet"
    raw, source_url = fetch_text(work["gutenberg_id"])
    content = strip_gutenberg_boilerplate(raw)
    chapters = split_chapters(content)
    if dry_run:
        return f"DRY RUN {work['book_id']}: {len(chapters)} chapters, {len(content.split())} words, source {source_url}"

    edition = db.scalar(select(BookEdition).where(
        BookEdition.book_id == book.id,
        BookEdition.source_url == source_url,
    ))
    if edition is None:
        edition = BookEdition(
            book_id=book.id, edition_name="Project Gutenberg plain-text edition",
            language="en", content_format="chapters", rights_status="public_domain",
            rights_basis="Project Gutenberg public-domain work; verify status in each distribution territory",
            rights_territory="United States; territory-specific review required",
            source_url=source_url,
            source_attribution=f"{work['title']} by {work['author']}. Source: Project Gutenberg eBook {work['gutenberg_id']}.",
            is_readable=True, is_active=True,
        )
        db.add(edition)
        db.flush()
    else:
        db.query(BookChapter).filter(BookChapter.edition_id == edition.id).delete(synchronize_session=False)
    for number, (title, body) in enumerate(chapters, start=1):
        db.add(BookChapter(edition_id=edition.id, chapter_number=number,
                           title=title[:500], body_text=body,
                           word_count=len(body.split()), source_anchor=f"gutenberg:{work['gutenberg_id']}"))
    return f"IMPORTED {work['book_id']}: {len(chapters)} chapters, {len(content.split())} words"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true", help="Download and count only; do not write to database")
    parser.add_argument("--book-id", help="Import one catalogue ID, e.g. BV001")
    args = parser.parse_args()
    works = [w for w in WORKS if not args.book_id or w["book_id"] == args.book_id]
    if args.book_id and not works:
        print("Book ID is not in the approved Gutenberg manifest.", file=sys.stderr)
        return 2
    with SessionLocal() as db:
        try:
            for work in works:
                print(import_work(db, work, args.dry_run))
            if not args.dry_run:
                db.commit()
        except Exception:
            db.rollback()
            raise
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
