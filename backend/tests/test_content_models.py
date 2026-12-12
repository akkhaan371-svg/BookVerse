
from app.models import Base


def test_content_and_reader_tables_registered():
    expected = {
        "authors",
        "book_authors",
        "book_editions",
        "book_chapters",
        "book_assets",
        "book_entitlements",
        "bookmarks",
        "reader_annotations",
        "favorites",
        "book_reviews",
        "reader_sessions",
        "admin_audit_logs",
    }

    assert expected.issubset(set(Base.metadata.tables))


def test_book_chapters_have_edition_and_unique_order_constraint():
    table = Base.metadata.tables["book_chapters"]

    assert {
        fk.target_fullname for fk in table.foreign_keys
    } == {"book_editions.id"}

    assert any(
        constraint.name == "uq_chapter_edition_number"
        for constraint in table.constraints
    )


def test_book_assets_are_storage_references_not_database_blobs():
    table = Base.metadata.tables["book_assets"]

    assert "object_key" in table.columns
    assert "byte_size" in table.columns
    assert "sha256" in table.columns

    # Check column names rather than SQLAlchemy Column objects.
    assert not any(
        "content" in column.name.lower()
        or "blob" in column.name.lower()
        for column in table.columns
    )
