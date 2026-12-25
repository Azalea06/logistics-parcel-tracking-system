import os
import psycopg2


def get_demo_connection():
    postgres_user = os.environ.get("POSTGRES_USER")
    postgres_password = os.environ.get("POSTGRES_PASSWORD")

    if not postgres_user or not postgres_password:
        raise RuntimeError(
            "POSTGRES_USER and POSTGRES_PASSWORD "
            "environment variables must be set."
        )

    return psycopg2.connect(
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        database="sql_injection_demo",
        user=postgres_user,
        password=postgres_password,
        port=os.environ.get("POSTGRES_PORT", "5432"),
        connect_timeout=5,
    )


def create_demo_data(connection):
    """Create a separate table with fictional test accounts."""

    with connection.cursor() as cursor:
        cursor.execute(
            """
            CREATE TABLE IF NOT EXISTS demo_users (
                user_id SERIAL PRIMARY KEY,
                username VARCHAR(50) UNIQUE NOT NULL,
                demo_password VARCHAR(100) NOT NULL
            )
            """
        )

        cursor.executemany(
            """
            INSERT INTO demo_users (username, demo_password)
            VALUES (%s, %s)
            ON CONFLICT (username) DO NOTHING
            """,
            [
                ("Gulzat", "gulzat67"),
                ("Almaz", "almaz67"),
            ],
        )

    connection.commit()


def vulnerable_login(connection, username, password):
    """
    Demonstrate an unsafe query built using string formatting.
    This function is intentionally vulnerable for educational purposes.
    """

    query = (
        "SELECT username FROM demo_users "
        f"WHERE username = '{username}' "
        f"AND demo_password = '{password}'"
    )

    print("\nSQL query:")
    print(query)

    with connection.cursor() as cursor:
        cursor.execute(query)
        return cursor.fetchall()


def safe_login(connection, username, password):
    """Use parameterized SQL to safely check login details."""

    query = """
        SELECT username
        FROM demo_users
        WHERE username = %s
          AND demo_password = %s
    """

    with connection.cursor() as cursor:
        cursor.execute(query, (username, password))
        return cursor.fetchall()


def main():
    connection = None

    try:
        connection = get_demo_connection()
        create_demo_data(connection)

        # A fictional login attempt containing an SQL injection payload.
        attack_username = "' OR '1'='1' --"
        attack_password = "wrong_password"

        print("=" * 55)
        print("SQL INJECTION DEMONSTRATION")
        print("=" * 55)

        print("\nTest username:", attack_username)

        # 1. Demonstrate the vulnerable query.
        print("\n--- 1. VULNERABLE QUERY ---")

        vulnerable_result = vulnerable_login(
            connection,
            attack_username,
            attack_password,
        )

        print("Returned users:", vulnerable_result)

        if vulnerable_result:
            print("Result: LOGIN BYPASSED!")
        else:
            print("Result: Login rejected.")

        # 2. Demonstrate the protected query.
        print("\n--- 2. PROTECTED QUERY ---")

        safe_result = safe_login(
            connection,
            attack_username,
            attack_password,
        )

        print("Returned users:", safe_result)

        if safe_result:
            print("Result: Login successful.")
        else:
            print("Result: SQL injection prevented. Login rejected.")

        print("\n" + "=" * 55)
        print("DEMONSTRATION COMPLETED")
        print("=" * 55)

    except Exception:
        if connection is not None and not connection.closed:
            connection.rollback()

        raise

    finally:
        if connection is not None:
            connection.close()


if __name__ == "__main__":
    main()
