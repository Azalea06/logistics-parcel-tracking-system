INSERT INTO customers (full_name, phone, email, address)
VALUES
    ('Shauna Sadecki', '+1-201-555-0101', 'shauna@example.com', 'Wiskayok, New Jersey'),
    ('Taissa Turner', '+1-201-555-0102', 'taissa@example.com', 'Wiskayok, New Jersey'),
    ('Misty Quigley', '+1-201-555-0103', 'misty@example.com', 'Wiskayok, New Jersey'),
    ('Natalie Scatorccio', '+1-201-555-0104', 'natalie@example.com', 'Wiskayok, New Jersey'),
    ('Lottie Matthews', '+1-201-555-0105', 'lottie@example.com', 'Wiskayok, New Jersey'),
    ('Van Palmer', '+1-201-555-0106', 'van@example.com', 'Wiskayok, New Jersey');

-- Branches
INSERT INTO branches (branch_name, city, address)
VALUES
    ('Wiskayok Main Branch', 'Wiskayok', 'Wiskayok, New Jersey'),
    ('Newark Airport Branch', 'Newark', 'Newark, New Jersey'),
    ('Canadian Wilderness Station', 'Northern Canada', 'Northern Canada');


-- Employees
-- Azalea is the branch manager. The other three employees report to her.
-- Temporary password hashes are replaced by setup_employees.py.

INSERT INTO employees (
    branch_id,
    manager_id,
    full_name,
    position,
    email,
    username,
    password_hash
)
VALUES
    (1, NULL, 'Azalea Turarbekova', 'Branch Manager', 'ta13140@example.com', 'azalea', 'TEMPORARY'),
    (1, 1, 'Aktan Muratov', 'Parcel Clerk', 'aktan@example.com', 'aktan', 'TEMPORARY'),
    (2, 1, 'Medina Muratova', 'Airport Clerk', 'medina@example.com', 'medina', 'TEMPORARY'),
    (3, 1, 'Adilia Kambarova', 'Branch Clerk', 'adilia@example.com', 'adilia', 'TEMPORARY');


-- Parcels
INSERT INTO parcels (
    tracking_number,
    sender_customer_id,
    recipient_customer_id,
    origin_branch_id,
    destination_branch_id,
    weight_kg,
    current_status
)
VALUES
    ('SFW-676767', 1, 2, 1, 2, 2.50, 'Registered'),
    ('SFW-676768', 3, 4, 1, 3, 1.75, 'In Transit'),
    ('SFW-676769', 5, 6, 3, 1, 3.20, 'Arrived at Destination Branch'),
    ('SFW-676770', 4, 1, 2, 1, 0.80, 'Out for Delivery'),
    ('SFW-676771', 6, 5, 1, 2, 4.50, 'Delivered');

-- Tracking history
INSERT INTO tracking_history (
    parcel_id,
    event_number,
    employee_id,
    branch_id,
    status,
    location_note,
    notes
)
VALUES
    (1, 1, 2, 1, 'Registered', 'Wiskayok Main Branch', 'Parcel registered.'),
    (2, 1, 2, 1, 'Registered', 'Wiskayok Main Branch', 'Parcel registered.'),
    (2, 2, 2, NULL, 'In Transit', 'Between branches', 'Parcel is on the way.'),
    (3, 1, 4, 3, 'Registered', 'Canadian Wilderness Station', 'Parcel registered.'),
    (3, 2, 4, NULL, 'In Transit', 'Between branches', 'Parcel is on the way.'),
    (3, 3, 2, 1, 'Arrived at Destination Branch', 'Wiskayok Main Branch', 'Parcel arrived at destination branch.'),
    (4, 1, 3, 2, 'Registered', 'Newark Airport Branch', 'Parcel registered.'),
    (4, 2, 3, NULL, 'In Transit', 'Between branches', 'Parcel is on the way.'),
    (4, 3, 2, 1, 'Arrived at Destination Branch', 'Wiskayok Main Branch', 'Parcel arrived at destination branch.'),
    (4, 4, 2, 1, 'Out for Delivery', 'Wiskayok Main Branch', 'Parcel is out for delivery.'),
    (5, 1, 2, 1, 'Registered', 'Wiskayok Main Branch', 'Parcel registered.'),
    (5, 2, 2, NULL, 'In Transit', 'Between branches', 'Parcel is on the way.'),
    (5, 3, 3, 2, 'Arrived at Destination Branch', 'Newark Airport Branch', 'Parcel arrived at destination branch.'),
    (5, 4, 3, 2, 'Out for Delivery', 'Newark Airport Branch', 'Parcel is out for delivery.'),
    (5, 5, 3, 2, 'Delivered', 'Newark Airport Branch', 'Parcel delivered successfully.');


-- Delivery confirmation for the delivered parcel.
INSERT INTO delivery_confirmations (parcel_id, received_by, notes)
VALUES (5, 'Lottie Matthews', 'Parcel received successfully.');
