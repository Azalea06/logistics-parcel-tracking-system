# Logistics and Parcel Tracking System

A database course project built using PostgreSQL, Python, and Flask.

## 1. About the Project

The Logistics and Parcel Tracking System is a web application for managing parcels and tracking their delivery.

Customers can enter a tracking number to see the current status of their parcel and its delivery history.

Employees can log in, view parcels, register new parcels, and update their statuses. Each employee has different permissions based on their position.

## 2. Technologies Used

- Python 3.13
- Flask
- PostgreSQL
- psycopg2
- HTML and CSS
- Werkzeug

## 3. Main Features

### Customers
- Track parcels using a tracking number.
- View the current parcel status.
- View the parcel's delivery history.

### Employees
- Log in to their accounts.
- View parcels available to their branch.
- Register new parcels (based on their role).
- Update parcel statuses according to their permissions.

### Branch Manager
- View parcels in the system.
- Change parcel statuses when necessary.
- Add a reason for status corrections.

## 4. Database Tables

The database has six main tables:

| Table | Description |
|---|---|
| customers | Stores customer information. |
| branches | Stores branch information. |
| employees | Stores employee accounts and positions. |
| parcels | Stores parcel details and current statuses. |
| tracking_history | Stores parcel status changes and delivery history. |
| delivery_confirmations | Stores delivery confirmation details. |

The tables are connected using primary keys and foreign keys. The database also uses constraints to keep the data correct.

## 5. Employee Roles

The system has four employee roles:

| Employee | Position | Main Responsibility |
|---|---|---|
| Azalea | Branch Manager | Manages parcel operations and corrects statuses. |
| Aktan | Parcel Clerk | Registers parcels and sends them in transit. |
| Medina | Airport Clerk | Updates parcel statuses at the airport. |
| Adilia | Branch Clerk | Handles parcels after they leave the airport and manages final delivery. |

Each role has its own permissions for changing parcel statuses.

## 6. Parcel Statuses

A parcel can have the following statuses:

1. Registered
2. In Transit
3. Arrived at Airport
4. Departed from Airport
5. Arrived at Destination Branch
6. Out for Delivery
7. Delivered

Every status change is saved in the `tracking_history` table.

## 7. Project Structure

## 7. Project Structure

The project is organized into two main folders: `database` and `website`.

```text
logistics-parcel-tracking-system/
│
├── database/                  # SQL scripts and sample data
│   ├── create_tables.sql      # Creates database tables
│   ├── insert_data.sql        # Inserts initial sample data
│   ├── parcels.csv            # Parcel data for import
│   ├── queries.sql             # SQL queries from Labs 12–15
│   └── transactions.sql       # Transaction examples from Lab 16
│
├── website/                   # Flask web application
│   │
│   ├── static/
│   │   └── style.css          # Website styles
│   │
│   ├── templates/             # HTML pages
│   │   ├── welcome.html
│   │   ├── index.html
│   │   ├── employee_login.html
│   │   ├── employee.html
│   │   ├── create_parcel.html
│   │   ├── update_status.html
│   │   └── parcel_created.html
│   │
│   ├── app.py                 # Main Flask application
│   ├── db.py                  # PostgreSQL connection
│   └── setup_employees.py     # Employee password setup
│
├── .gitignore                 # Files excluded from Git
├── ORACLE.pdf                 # Oracle certificate
├── README.md                  # Project documentation
├── requirements.txt           # Python dependencies
└── logistics-db.png           # Database diagram
```



## 8. How to Run the Project

### Requirements

Before starting, make sure you have:
- Python 3.13 or later
- PostgreSQL
- pgAdmin 4

### Step 1. Download the Project

```bash
git clone https://github.com/Azalea06/logistics-parcel-tracking-system.git
cd logistics-parcel-tracking-system
```

### Step 2. Create a Virtual Environment

```bash
python3 -m venv .venv
source .venv/bin/activate
```

### Step 3. Install the Required Packages

```bash
pip install -r requirements.txt
```

### Step 4. Create the Database

Open pgAdmin and create a database named:

```text
logistics_db
```

Open Query Tool and run these SQL files in order:

1. `database/create_tables.sql`
2. `database/insert_data.sql`

These files create the tables and add the initial data.

Run them on a new, empty database.

### Step 5. Set Environment Variables

Enter your PostgreSQL username and password in the terminal:

```bash
export POSTGRES_USER="your_username"
export POSTGRES_PASSWORD="your_password"
export POSTGRES_HOST="localhost"
export POSTGRES_DB="logistics_db"
export POSTGRES_PORT="5432"
```

Generate a secret key for Flask:

```bash
python -c "import secrets; print(secrets.token_hex(32))"
```

Copy the generated key and set it:

```bash
export FLASK_SECRET_KEY="your_generated_key"
```

Do not upload your real passwords or secret key to GitHub.

### Step 6. Set Employee Passwords

Run:

```bash
python website/setup_employees.py
```

The script will ask you to create passwords for the four employee accounts.

### Step 7. Start the Application

Run:

```bash
python website/app.py
```

Open this address in your browser:

http://127.0.0.1:5001

## 9. SQL Topics

The project uses different SQL topics from the database course, including:

- Creating tables and adding constraints.
- Inserting and updating data.
- Filtering and searching data.
- Aggregate functions.
- JOIN operations.
- Subqueries and CTEs.
- Recursive queries.
- Window functions.
- Transactions and ACID properties.
- COMMIT, ROLLBACK, and SAVEPOINT.
- Transaction isolation levels.
- Error handling.
- Database locks.
- Query performance using EXPLAIN and EXPLAIN ANALYZE.

Examples can be found in the SQL files inside the `database` folder.

## 10. Security

The project uses several basic security methods:

- Parameterized SQL queries to protect against SQL injection.
- Password hashing to avoid storing plain-text passwords.
- Login sessions for employees.
- Different permissions for different employee roles.
- Environment variables to store database credentials and secret keys.

---

**Project:** Logistics and Parcel Tracking System  
**Course:** Database  
**Database:** PostgreSQL
