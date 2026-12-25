# SQL Injection Demonstration

This folder contains a practical demonstration of SQL Injection and how to protect a database from this type of attack.

## 1. What is SQL Injection?

SQL Injection is an attack in which someone enters specially written SQL code into an input field to change how a database query works.

It can allow unauthorized access to information or bypass login checks.

## 2. Vulnerable Query

The first example uses string formatting to create an SQL query.

User input is added directly to the query. This allows an attacker to change its conditions.

In this demonstration, a special input is used to bypass a login check and return the demo accounts even when the password is incorrect.

## 3. Protected Query

The second example uses parameterized SQL queries.

User input is passed separately from the SQL command. It is treated as ordinary text rather than executable SQL code.

As a result, the same attack input does not change the query conditions, and the login attempt is rejected.

## 4. Running the Demonstration

The demonstration uses a separate PostgreSQL database named `sql_injection_demo`.

It does not use or modify the main project database, `logistics_db`.

### Requirements

- Python
- PostgreSQL
- Installed project dependencies

### Step 1. Create the Test Database

Create a new PostgreSQL database in pgAdmin named:

`sql_injection_demo`

### Step 2. Set Environment Variables

Set your PostgreSQL username and password:

```bash
export POSTGRES_USER="your_username"
export POSTGRES_PASSWORD="your_password"
```

The script also supports `POSTGRES_HOST` and `POSTGRES_PORT`. By default, it uses `localhost` and port `5432`.

### Step 3. Run the Python Script

From the root project folder, run:

```bash
python security/sql_injection_demo.py
```

The script automatically creates a test table and inserts demo accounts.

## 5. Results

The demonstration compares two login approaches.

**Vulnerable query:**
- The injected input changes the SQL query conditions.
- The query returns the demo accounts even though the supplied password is incorrect.
- The login check is bypassed.

**Protected query:**
- The same input is treated as ordinary text.
- No matching account is returned.
- The login attempt is rejected.

## 6. Security in the Main Project

The main Flask application uses parameterized queries with psycopg2.

For example:

```python
cursor.execute(
    """
    SELECT employee_id, full_name, position,
           branch_id, password_hash
    FROM employees
    WHERE username = %s
    """,
    (username,)
)
```

This separates user input from SQL commands and protects this database operation against SQL Injection.

The project also uses Werkzeug to hash and check employee passwords instead of storing real passwords as plain text.

## 7. Conclusion

This demonstration shows why building SQL queries through string formatting is unsafe.

Using parameterized queries is an effective way to protect database operations from SQL Injection.

The vulnerable example is included for educational purposes only and is not used in the main application.