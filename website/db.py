import os
import psycopg2


def get_connection():
    postgres_user = os.environ.get("POSTGRES_USER")
    postgres_password = os.environ.get("POSTGRES_PASSWORD")

    if not postgres_user or not postgres_password:
        raise RuntimeError(
            "POSTGRES_USER and POSTGRES_PASSWORD "
            "environment variables must be set."
        )

    connection = psycopg2.connect(
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        database=os.environ.get("POSTGRES_DB", "logistics_db"),
        user=postgres_user,
        password=postgres_password,
        port=os.environ.get("POSTGRES_PORT", "5432"),
        connect_timeout=5
    )

    return connection
