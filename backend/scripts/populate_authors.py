import argparse
from sqlalchemy import select, func
from app.database import SessionLocal
from app.models import Book
from app.models.content import Author, BookAuthor

parser = argparse.ArgumentParser()
parser.add_argument("--apply", action="store_true")
args = parser.parse_args()

special_credits = {
    "Uthmani script edition": [],
    "Omar Khayyam (trans. Edward FitzGerald)": [
        ("Omar Khayyam", "author"),
        ("Edward FitzGerald", "translator"),
    ],
    "Hamza Yusuf (translator)": [
        ("Hamza Yusuf", "translator"),
    ],
    "Peter Thiel with Blake Masters": [
        ("Peter Thiel", "author"),
        ("Blake Masters", "contributor"),
    ],
    "Malcolm X with Alex Haley": [
        ("Malcolm X", "author"),
        ("Alex Haley", "contributor"),
    ],
    "Abdullah Yusuf Ali": [
        ("Abdullah Yusuf Ali", "translator"),
    ],
    "Marmaduke Pickthall": [
        ("Marmaduke Pickthall", "translator"),
    ],
    "Dr. Mustafa Khattab": [
        ("Dr. Mustafa Khattab", "translator"),
    ],
    "Muhammad Muhsin Khan & Muhammad Taqi-ud-Din al-Hilali": [
        ("Muhammad Muhsin Khan", "translator"),
        ("Muhammad Taqi-ud-Din al-Hilali", "translator"),
    ],
}

def extract_credits(value):
    value = (value or "").strip()

    if value in special_credits:
        return special_credits[value]

    value = value.removesuffix(" et al.").strip()

    names = value.replace(" & ", ", ").split(", ")

    return [
        (name.strip(), "author")
        for name in names
        if name.strip()
    ]

with SessionLocal() as db:
    books = db.scalars(select(Book)).all()

    authors = {
        author.display_name.casefold(): author
        for author in db.scalars(select(Author)).all()
    }

    existing_links = {
        (link.book_id, link.author_id)
        for link in db.scalars(select(BookAuthor)).all()
    }

    created_authors = 0
    created_links = 0
    skipped_books = 0

    try:
        for book in books:
            credits = extract_credits(book.author)

            if not credits:
                skipped_books += 1
                print("SKIPPED:", book.id, book.title)
                continue

            for order, (name, role) in enumerate(credits):
                key = name.casefold()

                if key not in authors:
                    author = Author(
                        display_name=name,
                        biography="",
                    )

                    db.add(author)
                    db.flush()

                    authors[key] = author
                    created_authors += 1

                author = authors[key]
                link_key = (book.id, author.id)

                if link_key not in existing_links:
                    db.add(
                        BookAuthor(
                            book_id=book.id,
                            author_id=author.id,
                            author_order=order,
                            role=role,
                        )
                    )

                    existing_links.add(link_key)
                    created_links += 1

        db.flush()

        print("\n" + "=" * 50)
        print("BOOKVERSE AUTHOR IMPORT")
        print("=" * 50)
        print("Total books:", len(books))
        print("New authors:", created_authors)
        print("New book-author links:", created_links)
        print("Skipped books:", skipped_books)
        print("Total authors:", db.scalar(
            select(func.count()).select_from(Author)
        ))
        print("Total links:", db.scalar(
            select(func.count()).select_from(BookAuthor)
        ))

        if args.apply:
            db.commit()
            print("AUTHOR DATABASE UPDATED SUCCESSFULLY")
        else:
            db.rollback()
            print("DRY RUN COMPLETE - NO CHANGES SAVED")

    except Exception:
        db.rollback()
        raise