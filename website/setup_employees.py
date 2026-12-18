from getpass import getpass

from werkzeug.security import generate_password_hash
from db import get_connection


EMPLOYEE_USERNAMES = [
    "azalea",
    "aktan",
    "medina",
    "adilia"
]


def main():
    connection = None

    try:
        connection = get_connection()

        with connection.cursor() as cursor:
            for username in EMPLOYEE_USERNAMES:
                print(f"\nSetting password for: {username}")

                password = getpass("Enter new password: ")
                confirmation = getpass("Confirm password: ")

                if not password:
                    raise ValueError("Password cannot be empty.")

                if password != confirmation:
                    raise ValueError("Passwords do not match.")

                password_hash = generate_password_hash(password)

                cursor.execute(
                    """
                    UPDATE employees
                    SET password_hash = %s
                    WHERE username = %s
                    """,
                    (password_hash, username)
                )

                if cursor.rowcount != 1:
                    raise ValueError(
                        f"Expected one employee named '{username}', "
                        f"but found {cursor.rowcount}."
                    )

        connection.commit()
        print("\nEmployee password hashes were saved successfully.")

    except Exception:
        if connection:
            connection.rollback()
        raise

    finally:
        if connection:
            connection.close()


if __name__ == "__main__":
    main()
