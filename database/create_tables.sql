CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(150) UNIQUE,
    address TEXT NOT NULL
);

CREATE TABLE branches (
    branch_id SERIAL PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL,
    address TEXT NOT NULL,
    phone VARCHAR(20)
);

CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    branch_id INTEGER NOT NULL REFERENCES branches(branch_id),
    manager_id INTEGER REFERENCES employees(employee_id),
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL,
    email VARCHAR(150) UNIQUE,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL
);

CREATE TABLE parcels (
    parcel_id SERIAL PRIMARY KEY,
    tracking_number VARCHAR(30) UNIQUE NOT NULL,
    sender_customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    recipient_customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    origin_branch_id INTEGER NOT NULL REFERENCES branches(branch_id),
    destination_branch_id INTEGER NOT NULL REFERENCES branches(branch_id),
    weight_kg DECIMAL(8,2) NOT NULL CHECK (weight_kg > 0),
    current_status VARCHAR(50) NOT NULL CHECK (
        current_status IN (
            'Registered',
            'In Transit',
            'Arrived at Airport',
            'Departed from Airport',
            'Arrived at Destination Branch',
            'Out for Delivery',
            'Delivered'
        )
    ),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE tracking_history (
    parcel_id INTEGER NOT NULL REFERENCES parcels(parcel_id),
    event_number INTEGER NOT NULL,
    employee_id INTEGER NOT NULL REFERENCES employees(employee_id),
    branch_id INTEGER REFERENCES branches(branch_id),
    status VARCHAR(50) NOT NULL CHECK (
        status IN (
            'Registered',
            'In Transit',
            'Arrived at Airport',
            'Departed from Airport',
            'Arrived at Destination Branch',
            'Out for Delivery',
            'Delivered'
        )
    ),
    event_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    location_note VARCHAR(150),
    notes TEXT,
    PRIMARY KEY (parcel_id, event_number)
);

CREATE TABLE delivery_confirmations (
    parcel_id INTEGER PRIMARY KEY REFERENCES parcels(parcel_id),
    received_by VARCHAR(100) NOT NULL,
    confirmed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notes TEXT
);

CREATE INDEX idx_tracking_history_employee_id
ON tracking_history(employee_id);
