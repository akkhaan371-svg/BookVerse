class DatabaseUnavailable(Exception):
    """Raised when the database readiness check cannot reach PostgreSQL."""
