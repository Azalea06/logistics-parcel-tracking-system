import math
import os
import secrets
from contextlib import closing

from flask import Flask, abort, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash

from db import get_connection


app = Flask(__name__)

APP_ENV = os.environ.get("APP_ENV", "development").lower()
FLASK_SECRET_KEY = os.environ.get("FLASK_SECRET_KEY")

if APP_ENV == "production" and not FLASK_SECRET_KEY:
    raise RuntimeError(
        "FLASK_SECRET_KEY must be set when APP_ENV=production."
    )

if not FLASK_SECRET_KEY:
    # Local development fallback. Set FLASK_SECRET_KEY to keep sessions valid
    # across application restarts.
    FLASK_SECRET_KEY = secrets.token_hex(32)
    app.logger.warning(
        "FLASK_SECRET_KEY is not set; a temporary development key was generated."
    )

app.config.update(
    SECRET_KEY=FLASK_SECRET_KEY,
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=(APP_ENV == "production"),
)


PARCEL_STATUSES = [
    "Registered",
    "In Transit",
    "Arrived at Airport",
    "Departed from Airport",
    "Arrived at Destination Branch",
    "Out for Delivery",
    "Delivered",
]


# ---------------------------------------------------------------------------
# Access-control helpers
# ---------------------------------------------------------------------------

def allowed_statuses_for_employee(position, current_status):
    """Return the statuses an employee may assign from the current state."""
    if position == "Branch Manager":
        return [status for status in PARCEL_STATUSES if status != current_status]

    transitions = {
        "Parcel Clerk": {
            "Registered": ["In Transit"],
        },
        "Airport Clerk": {
            "In Transit": ["Arrived at Airport"],
            "Arrived at Airport": ["Departed from Airport"],
        },
        "Branch Clerk": {
            "Departed from Airport": ["Arrived at Destination Branch"],
            "Arrived at Destination Branch": ["Out for Delivery"],
            "Out for Delivery": ["Delivered"],
        },
    }

    return transitions.get(position, {}).get(current_status, [])


def can_update_status(position, current_status):
    return bool(allowed_statuses_for_employee(position, current_status))


def can_view_parcel(cursor, employee, parcel_id):
    """Check whether an employee is allowed to access a parcel."""
    position = employee["position"]
    branch_id = employee["branch_id"]

    if position == "Branch Manager":
        return True

    if position == "Parcel Clerk":
        cursor.execute(
            """
            SELECT 1
            FROM parcels
            WHERE parcel_id = %s
              AND origin_branch_id = %s
            """,
            (parcel_id, branch_id),
        )

    elif position == "Airport Clerk":
        cursor.execute(
            """
            SELECT 1
            FROM parcels p
            WHERE p.parcel_id = %s
              AND (
                  p.current_status IN (
                      'In Transit',
                      'Arrived at Airport',
                      'Departed from Airport'
                  )
                  OR EXISTS (
                      SELECT 1
                      FROM tracking_history th
                      WHERE th.parcel_id = p.parcel_id
                        AND th.branch_id = %s
                  )
              )
            """,
            (parcel_id, branch_id),
        )

    elif position == "Branch Clerk":
        cursor.execute(
            """
            SELECT 1
            FROM parcels p
            WHERE p.parcel_id = %s
              AND (
                  p.destination_branch_id = %s
                  OR EXISTS (
                      SELECT 1
                      FROM tracking_history th
                      WHERE th.parcel_id = p.parcel_id
                        AND th.branch_id = %s
                  )
              )
            """,
            (parcel_id, branch_id, branch_id),
        )

    else:
        return False

    return cursor.fetchone() is not None


def get_tracking_result(tracking_number):
    """Fetch a parcel and its history without storing database rows in a cookie."""
    with closing(get_connection()) as connection:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                SELECT tracking_number, current_status
                FROM parcels
                WHERE tracking_number = %s
                """,
                (tracking_number,),
            )
            parcel = cursor.fetchone()

            if parcel is None:
                return None, []

            cursor.execute(
                """
                SELECT status, event_time, location_note, notes
                FROM tracking_history
                WHERE parcel_id = (
                    SELECT parcel_id
                    FROM parcels
                    WHERE tracking_number = %s
                )
                ORDER BY event_time ASC, event_number ASC
                """,
                (tracking_number,),
            )
            history = cursor.fetchall()

    return parcel, history


# ---------------------------------------------------------------------------
# Customer routes
# ---------------------------------------------------------------------------

@app.route("/")
def home():
    return render_template("welcome.html")


@app.route("/customer")
def customer():
    tracking_number = session.pop("tracking_number", None)
    searched = session.pop("searched", False)

    parcel = None
    history = []

    if tracking_number:
        try:
            parcel, history = get_tracking_result(tracking_number)
        except Exception:
            app.logger.exception(
                "Could not retrieve parcel tracking information.")
            abort(503)

    return render_template(
        "index.html",
        parcel=parcel,
        history=history,
        searched=searched,
    )


@app.route("/track", methods=["POST"])
def track_parcel():
    tracking_number = request.form.get("tracking_number", "").strip()

    # Keep only the tracking number in the signed session cookie.
    # Parcel details and tracking history are fetched from PostgreSQL.
    session["tracking_number"] = tracking_number or None
    session["searched"] = True

    return redirect(url_for("customer"))


# ---------------------------------------------------------------------------
# Employee authentication and dashboard
# ---------------------------------------------------------------------------

@app.route("/employee/login", methods=["GET", "POST"])
def employee_login():
    if request.method == "POST":
        username = request.form.get("username", "").strip()
        password = request.form.get("password", "")

        if not username or not password:
            return render_template(
                "employee_login.html",
                error="Please enter both username and password.",
            )

        with closing(get_connection()) as connection:
            with connection.cursor() as cursor:
                cursor.execute(
                    """
                    SELECT employee_id, full_name, position,
                           branch_id, password_hash
                    FROM employees
                    WHERE username = %s
                    """,
                    (username,),
                )
                employee = cursor.fetchone()

        if employee and employee[4] and check_password_hash(employee[4], password):
            session.clear()
            session["employee_id"] = employee[0]
            session["employee_name"] = employee[1]
            session["position"] = employee[2]
            session["branch_id"] = employee[3]

            return redirect(url_for("employee_dashboard"))

        return render_template(
            "employee_login.html",
            error="Incorrect username or password. Please try again.",
        )

    return render_template("employee_login.html")


@app.route("/employee")
def employee_dashboard():
    if "employee_id" not in session:
        return redirect(url_for("employee_login"))

    employee = {
        "position": session.get("position"),
        "branch_id": session.get("branch_id"),
    }

    with closing(get_connection()) as connection:
        with connection.cursor() as cursor:

            if employee["position"] == "Branch Manager":
                cursor.execute(
                    """
                    SELECT parcel_id, tracking_number,
                           current_status, created_at
                    FROM parcels
                    ORDER BY created_at DESC
                    """
                )

            elif employee["position"] == "Parcel Clerk":
                cursor.execute(
                    """
                    SELECT parcel_id, tracking_number,
                           current_status, created_at
                    FROM parcels
                    WHERE origin_branch_id = %s
                    ORDER BY created_at DESC
                    """,
                    (employee["branch_id"],),
                )

            elif employee["position"] == "Airport Clerk":
                cursor.execute(
                    """
                    SELECT DISTINCT p.parcel_id, p.tracking_number,
                           p.current_status, p.created_at
                    FROM parcels p
                    LEFT JOIN tracking_history th
                        ON p.parcel_id = th.parcel_id
                    WHERE p.current_status IN (
                              'In Transit',
                              'Arrived at Airport',
                              'Departed from Airport'
                          )
                       OR th.branch_id = %s
                    ORDER BY p.created_at DESC
                    """,
                    (employee["branch_id"],),
                )

            elif employee["position"] == "Branch Clerk":
                cursor.execute(
                    """
                    SELECT DISTINCT p.parcel_id, p.tracking_number,
                           p.current_status, p.created_at
                    FROM parcels p
                    LEFT JOIN tracking_history th
                        ON p.parcel_id = th.parcel_id
                    WHERE p.destination_branch_id = %s
                       OR th.branch_id = %s
                    ORDER BY p.created_at DESC
                    """,
                    (employee["branch_id"], employee["branch_id"]),
                )

            else:
                abort(403)

            parcels = cursor.fetchall()

    can_update = {
        parcel[0]: can_update_status(employee["position"], parcel[2])
        for parcel in parcels
    }

    return render_template(
        "employee.html",
        parcels=parcels,
        can_update=can_update,
    )


# ---------------------------------------------------------------------------
# Parcel creation
# ---------------------------------------------------------------------------

@app.route("/employee/create-parcel", methods=["GET", "POST"])
def create_parcel():
    if "employee_id" not in session:
        return redirect(url_for("employee_login"))

    if session.get("position") not in ["Branch Manager", "Parcel Clerk"]:
        abort(403)

    connection = get_connection()
    cursor = connection.cursor()

    customers = []
    branches = []
    error = None
    created_parcel = None

    try:
        cursor.execute(
            """
            SELECT customer_id, full_name
            FROM customers
            ORDER BY full_name
            """
        )
        customers = cursor.fetchall()

        cursor.execute(
            """
            SELECT branch_id, branch_name, city
            FROM branches
            ORDER BY branch_name
            """
        )
        branches = cursor.fetchall()

        if request.method == "POST":
            try:
                sender_id = int(request.form.get("sender", ""))
                recipient_id = int(request.form.get("recipient", ""))
                destination_id = int(request.form.get("destination", ""))
                weight = float(request.form.get("weight", ""))

                origin_id = session["branch_id"]
                employee_id = session["employee_id"]

                if sender_id == recipient_id:
                    raise ValueError("Sender and recipient must be different.")

                if not math.isfinite(weight) or weight <= 0:
                    raise ValueError(
                        "Weight must be a valid number greater than zero."
                    )

                if destination_id == origin_id:
                    raise ValueError(
                        "Destination must be different from the origin branch."
                    )

                valid_customer_ids = {customer[0] for customer in customers}
                valid_branch_ids = {branch[0] for branch in branches}

                if sender_id not in valid_customer_ids:
                    raise ValueError("Invalid sender.")

                if recipient_id not in valid_customer_ids:
                    raise ValueError("Invalid recipient.")

                if destination_id not in valid_branch_ids:
                    raise ValueError("Invalid destination branch.")

                cursor.execute(
                    """
                    SELECT branch_name
                    FROM branches
                    WHERE branch_id = %s
                    """,
                    (origin_id,),
                )
                origin_branch = cursor.fetchone()

                if not origin_branch:
                    raise ValueError("Your branch could not be found.")

                cursor.execute(
                    """
                    SELECT branch_name
                    FROM branches
                    WHERE branch_id = %s
                    """,
                    (destination_id,),
                )
                destination_branch = cursor.fetchone()

                if not destination_branch:
                    raise ValueError("Destination branch could not be found.")

                # Keep the existing customer-facing tracking-number format.
                # The database should also enforce UNIQUE(tracking_number).
                while True:
                    tracking_number = f"SFW-{secrets.randbelow(900000) + 100000}"

                    cursor.execute(
                        """
                        SELECT 1
                        FROM parcels
                        WHERE tracking_number = %s
                        """,
                        (tracking_number,),
                    )

                    if cursor.fetchone() is None:
                        break

                cursor.execute(
                    """
                    INSERT INTO parcels (
                        tracking_number,
                        sender_customer_id,
                        recipient_customer_id,
                        origin_branch_id,
                        destination_branch_id,
                        weight_kg,
                        current_status
                    )
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    RETURNING parcel_id
                    """,
                    (
                        tracking_number,
                        sender_id,
                        recipient_id,
                        origin_id,
                        destination_id,
                        weight,
                        "Registered",
                    ),
                )

                parcel_id = cursor.fetchone()[0]

                cursor.execute(
                    """
                    INSERT INTO tracking_history (
                        parcel_id,
                        event_number,
                        employee_id,
                        branch_id,
                        status,
                        location_note,
                        notes
                    )
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    """,
                    (
                        parcel_id,
                        1,
                        employee_id,
                        origin_id,
                        "Registered",
                        origin_branch[0],
                        "Parcel registered",
                    ),
                )

                connection.commit()
                created_parcel = (tracking_number, parcel_id)

            except (ValueError, TypeError) as validation_error:
                connection.rollback()
                error = str(validation_error)

            except Exception:
                connection.rollback()
                app.logger.exception("Failed to create a parcel.")
                error = "The parcel could not be created. Please try again."

    finally:
        cursor.close()
        connection.close()

    if created_parcel:
        return render_template(
            "parcel_created.html",
            tracking_number=created_parcel[0],
            parcel_id=created_parcel[1],
        )

    return render_template(
        "create_parcel.html",
        customers=customers,
        branches=branches,
        error=error,
    )


# ---------------------------------------------------------------------------
# Parcel status updates
# ---------------------------------------------------------------------------

@app.route("/employee/update/<int:parcel_id>", methods=["GET", "POST"])
def update_parcel_status(parcel_id):
    if "employee_id" not in session:
        return redirect(url_for("employee_login"))

    employee = {
        "employee_id": session["employee_id"],
        "position": session.get("position"),
        "branch_id": session.get("branch_id"),
    }

    connection = get_connection()
    cursor = connection.cursor()

    try:
        # Lock the parcel only while processing a POST update.
        lock_clause = " FOR UPDATE" if request.method == "POST" else ""

        cursor.execute(
            """
            SELECT parcel_id, tracking_number, current_status
            FROM parcels
            WHERE parcel_id = %s
            """ + lock_clause,
            (parcel_id,),
        )

        parcel = cursor.fetchone()

        if not parcel:
            abort(404)

        if not can_view_parcel(cursor, employee, parcel_id):
            abort(403)

        allowed_statuses = allowed_statuses_for_employee(
            employee["position"],
            parcel[2],
        )

        if request.method == "POST":
            new_status = request.form.get("status")
            reason = request.form.get("reason", "").strip()

            if new_status not in allowed_statuses:
                abort(403)

            if employee["position"] == "Branch Manager":
                if not reason:
                    connection.rollback()

                    return render_template(
                        "update_status.html",
                        parcel=parcel,
                        allowed_statuses=allowed_statuses,
                        error="Please provide a reason for this status change.",
                    )

                notes = "MANAGER_CORRECTION: " + reason

            else:
                notes = "Employee status update"

            cursor.execute(
                """
                SELECT COALESCE(MAX(event_number), 0) + 1
                FROM tracking_history
                WHERE parcel_id = %s
                """,
                (parcel_id,),
            )

            next_event_number = cursor.fetchone()[0]

            cursor.execute(
                """
                SELECT branch_name
                FROM branches
                WHERE branch_id = %s
                """,
                (employee["branch_id"],),
            )

            branch = cursor.fetchone()
            location_note = branch[0] if branch else "Location not specified"

            cursor.execute(
                """
                UPDATE parcels
                SET current_status = %s
                WHERE parcel_id = %s
                """,
                (new_status, parcel_id),
            )

            cursor.execute(
                """
                INSERT INTO tracking_history (
                    parcel_id,
                    event_number,
                    employee_id,
                    branch_id,
                    status,
                    location_note,
                    notes
                )
                VALUES (%s, %s, %s, %s, %s, %s, %s)
                """,
                (
                    parcel_id,
                    next_event_number,
                    employee["employee_id"],
                    employee["branch_id"],
                    new_status,
                    location_note,
                    notes,
                ),
            )

            connection.commit()

            return redirect(url_for("employee_dashboard"))

        return render_template(
            "update_status.html",
            parcel=parcel,
            allowed_statuses=allowed_statuses,
            error=None,
        )

    except Exception:
        connection.rollback()
        raise

    finally:
        cursor.close()
        connection.close()


@app.route("/employee/logout")
def employee_logout():
    session.clear()
    return redirect(url_for("home"))


# ---------------------------------------------------------------------------
# Application entry point
# ---------------------------------------------------------------------------

if __name__ == "__main__":
    app.run(
        host="127.0.0.1",
        port=int(os.environ.get("PORT", "5001")),
        debug=os.environ.get("FLASK_DEBUG", "0") == "1",
    )
