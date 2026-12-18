
from datetime import date
from getpass import getpass
from uuid import uuid4

from sqlalchemy import select

from app.database import SessionLocal
from app.models import User
from app.services.auth import hash_password


def main():
    print("\n========== BOOKVERSE ADMIN SETUP ==========\n")

    name = input("Administrator name: ").strip()
    email = input("Administrator email: ").strip().lower()

    if not name or not email:
        print("Name and email are required.")
        return

    password = getpass("Administrator password: ")
    confirm = getpass("Confirm password: ")

    if len(password) < 10:
        print("Password must contain at least 10 characters.")
        return

    if password != confirm:
        print("Passwords do not match.")
        return

    with SessionLocal() as db:
        user = db.scalar(
            select(User).where(User.email == email)
        )

        if user:
            if user.role == "admin":
                print("This account is already an administrator.")
                return

            user.role = "admin"
            print("Existing account will be promoted.")
        else:
            user = User(
                id=str(uuid4()),
                name=name,
                email=email,
                password_hash=hash_password(password),
                joined_on=date.today(),
                role="admin",
                is_active=True,
            )
            db.add(user)

        db.commit()

        print("\nAdmin account successfully configured.")
        print("Email:", user.email)
        print("Role:", user.role)
        print("Active:", user.is_active)


if __name__ == "__main__":
    main()
