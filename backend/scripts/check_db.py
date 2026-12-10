import logging
import sys

from app.core.exceptions import DatabaseUnavailable
from app.database import database_error_details
from app.services.health import check_database


def main() -> int:
    try:
        check_database()
    except DatabaseUnavailable as exc:
        cause = exc.__cause__ or exc
        error_type, detail = database_error_details(cause)
        print(f"Database connection failed ({error_type}): {detail}")
        return 1
    print("Database connection successful.")
    return 0


if __name__ == "__main__":
    logging.basicConfig(level=logging.ERROR)
    sys.exit(main())
