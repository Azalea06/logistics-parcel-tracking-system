-- ____________________________________________________________
-- LAB 12: QUERYING DATA
-- ____________________________________________________________

-- Find parcels with selected statuses.
SELECT tracking_number, current_status
FROM parcels
WHERE current_status IN ('In Transit', 'Out for Delivery');


-- Find parcels in a weight range.
SELECT tracking_number, weight_kg
FROM parcels
WHERE weight_kg BETWEEN 1 AND 3;

-- Find customers whose names start with S.
SELECT full_name
FROM customers
WHERE full_name LIKE 'S%';


-- Find customers whose names start with s, ignoring case.
SELECT full_name
FROM customers
WHERE full_name ILIKE 's%';


-- Find customer names starting with M or S.
SELECT full_name
FROM customers
WHERE full_name ~ '^[MS]';


-- Find parcels that have a Delivered event.
SELECT tracking_number, current_status
FROM parcels
WHERE EXISTS (
    SELECT 1
    FROM tracking_history
    WHERE tracking_history.parcel_id = parcels.parcel_id
      AND tracking_history.status = 'Delivered'
);


-- Assign a readable delivery stage using CASE.
SELECT
    tracking_number,
    current_status,
    CASE
        WHEN current_status = 'Delivered' THEN 'Completed'
        WHEN current_status = 'Out for Delivery' THEN 'Almost Delivered'
        ELSE 'In Progress'
    END AS delivery_stage
FROM parcels;


-- List parcels that are not delivered.
WITH parcel_list AS (
    SELECT tracking_number, current_status
    FROM parcels
    WHERE current_status <> 'Delivered'
)
SELECT *
FROM parcel_list;


-- Find tracking events without a specific branch.
SELECT parcel_id, event_number, status, location_note
FROM tracking_history
WHERE branch_id IS NULL;


-- Find tracking events with a branch.
SELECT parcel_id, event_number, status, branch_id
FROM tracking_history
WHERE branch_id IS NOT NULL;


-- Find parcels that are in transit or out for delivery, but not delivered.
SELECT tracking_number, current_status
FROM parcels
WHERE NOT (current_status = 'Delivered')
  AND (
      current_status = 'In Transit'
      OR current_status = 'Out for Delivery'
  );


-- ____________________________________________________________
-- LAB 13: AGGREGATE FUNCTIONS
-- ____________________________________________________________


-- Count all parcels.
SELECT COUNT(*) AS total_parcels
FROM parcels;


-- Calculate the total weight of all parcels.
SELECT SUM(weight_kg) AS total_weight
FROM parcels;


-- Calculate average, maximum, and minimum parcel weight.
SELECT
    AVG(weight_kg) AS average_weight,
    MAX(weight_kg) AS heaviest_parcel,
    MIN(weight_kg) AS lightest_parcel
FROM parcels;


-- Count tracking events for each parcel.
SELECT parcel_id, COUNT(*) AS total_events
FROM tracking_history
GROUP BY parcel_id
ORDER BY parcel_id;


-- Show parcels with at least three tracking events.
SELECT parcel_id, COUNT(*) AS total_events
FROM tracking_history
GROUP BY parcel_id
HAVING COUNT(*) >= 3
ORDER BY parcel_id;


-- Combine tracking statuses into one ordered text value.
SELECT
    parcel_id,
    STRING_AGG(status, ' -> ' ORDER BY event_number) AS tracking_steps
FROM tracking_history
GROUP BY parcel_id
ORDER BY parcel_id;


-- List employees in each branch as an array.
SELECT
    branch_id,
    ARRAY_AGG(full_name ORDER BY full_name) AS employees
FROM employees
GROUP BY branch_id
ORDER BY branch_id;


-- Calculate standard deviation and variance of parcel weight.
SELECT
    STDDEV(weight_kg) AS weight_std_dev,
    VARIANCE(weight_kg) AS weight_variance
FROM parcels;


-- Calculate the percentage of parcels in each current status.
SELECT
    current_status,
    COUNT(*) AS parcel_count,
    COUNT(*)::FLOAT / (SELECT COUNT(*) FROM parcels) * 100 AS percentage_of_parcels
FROM parcels
GROUP BY current_status
ORDER BY current_status;


-- Compare all events with events that have a non-NULL branch_id.
SELECT
    COUNT(*) AS total_events,
    COUNT(branch_id) AS events_at_branches,
    COUNT(*) - COUNT(branch_id) AS events_between_branches
FROM tracking_history;


-- Show each parcel with the average weight for its origin branch.
SELECT
    tracking_number,
    origin_branch_id,
    weight_kg,
    AVG(weight_kg) OVER (PARTITION BY origin_branch_id) AS average_branch_weight
FROM parcels;


-- Count parcels by selected statuses using conditional aggregation.
SELECT
    COUNT(*) AS total_parcels,
    COUNT(CASE WHEN current_status = 'Delivered' THEN 1 END) AS delivered_parcels,
    COUNT(CASE WHEN current_status = 'In Transit' THEN 1 END) AS parcels_in_transit,
    COUNT(CASE WHEN current_status = 'Out for Delivery' THEN 1 END) AS out_for_delivery
FROM parcels;


-- ____________________________________________________________
-- LAB 14: JOINING TABLES
-- ____________________________________________________________


-- LEFT JOIN: includes every employee.
SELECT
    employees.full_name,
    tracking_history.parcel_id,
    tracking_history.status
FROM employees
LEFT JOIN tracking_history
    ON employees.employee_id = tracking_history.employee_id
ORDER BY employees.employee_id;


-- RIGHT JOIN: includes every customer in the result.
SELECT
    customers.full_name,
    parcels.tracking_number,
    parcels.current_status
FROM parcels
RIGHT JOIN customers
    ON parcels.sender_customer_id = customers.customer_id
ORDER BY customers.customer_id;


-- FULL OUTER JOIN: include rows from both sides.
SELECT
    customers.full_name,
    parcels.tracking_number,
    parcels.current_status
FROM customers
FULL OUTER JOIN parcels
    ON customers.customer_id = parcels.sender_customer_id
ORDER BY customers.customer_id;


-- SELF JOIN: show employees and their managers.
SELECT
    e1.full_name AS employee,
    e2.full_name AS manager
FROM employees e1
LEFT JOIN employees e2
    ON e1.manager_id = e2.employee_id
ORDER BY e1.employee_id;


-- Join parcels with their senders and origin branches.
SELECT
    parcels.tracking_number,
    customers.full_name AS sender,
    branches.branch_name AS origin_branch,
    parcels.current_status
FROM parcels
INNER JOIN customers
    ON parcels.sender_customer_id = customers.customer_id
INNER JOIN branches
    ON parcels.origin_branch_id = branches.branch_id
ORDER BY parcels.tracking_number;


-- Show the delivery confirmation for a parcel.
SELECT
    parcels.tracking_number,
    parcels.current_status,
    delivery_confirmations.received_by,
    delivery_confirmations.confirmed_at
FROM parcels
INNER JOIN delivery_confirmations
    ON parcels.parcel_id = delivery_confirmations.parcel_id;


-- Join conditions: show parcels currently out for delivery.
SELECT
    parcels.tracking_number,
    customers.full_name AS sender,
    branches.branch_name AS origin_branch,
    parcels.current_status
FROM parcels
INNER JOIN customers
    ON parcels.sender_customer_id = customers.customer_id
INNER JOIN branches
    ON parcels.origin_branch_id = branches.branch_id
WHERE parcels.current_status = 'Out for Delivery';


-- CROSS JOIN: list all possible routes between different branches.
SELECT
    origin.branch_name AS origin_branch,
    destination.branch_name AS destination_branch
FROM branches origin
CROSS JOIN branches destination
WHERE origin.branch_id <> destination.branch_id
ORDER BY origin.branch_id, destination.branch_id;


-- One-to-many: show each parcel with its tracking events.
SELECT
    parcels.tracking_number,
    tracking_history.event_number,
    tracking_history.status
FROM parcels
INNER JOIN tracking_history
    ON parcels.parcel_id = tracking_history.parcel_id
ORDER BY parcels.parcel_id, tracking_history.event_number;


-- Many-to-many: show which employees recorded events for which parcels.
SELECT
    parcels.tracking_number,
    employees.full_name AS employee,
    tracking_history.status,
    tracking_history.event_number
FROM parcels
INNER JOIN tracking_history
    ON parcels.parcel_id = tracking_history.parcel_id
INNER JOIN employees
    ON tracking_history.employee_id = employees.employee_id
ORDER BY parcels.parcel_id, tracking_history.event_number;


-- ____________________________________________________________
-- LAB 15: ADVANCED QUERYING
-- ____________________________________________________________

-- Find parcels heavier than the average.
SELECT tracking_number, weight_kg
FROM parcels
WHERE weight_kg > (
    SELECT AVG(weight_kg)
    FROM parcels
);


-- Build the employee hierarchy.
WITH RECURSIVE org_chart AS (
    SELECT employee_id, full_name, manager_id
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT e.employee_id, e.full_name, e.manager_id
    FROM employees e
    INNER JOIN org_chart oc
        ON e.manager_id = oc.employee_id
)
SELECT *
FROM org_chart;


-- List unique customers who were senders or recipients.
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.sender_customer_id
UNION
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.recipient_customer_id
ORDER BY full_name;


-- Customers who were both senders and recipients.
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.sender_customer_id
INTERSECT
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.recipient_customer_id
ORDER BY full_name;


-- Keep repeated sender/recipient names.
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.sender_customer_id
UNION ALL
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.recipient_customer_id;


-- Customers who sent parcels but did not receive any.
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.sender_customer_id
EXCEPT
SELECT customers.full_name
FROM customers
INNER JOIN parcels
    ON customers.customer_id = parcels.recipient_customer_id;


-- Rank parcels by weight.
SELECT
    tracking_number,
    weight_kg,
    RANK() OVER (ORDER BY weight_kg DESC) AS weight_rank
FROM parcels;


-- Show the previous tracking status for each parcel.
SELECT
    parcel_id,
    event_number,
    status,
    LAG(status) OVER (
        PARTITION BY parcel_id
        ORDER BY event_number
    ) AS previous_status
FROM tracking_history
ORDER BY parcel_id, event_number;

-- Show the next tracking status for each parcel.
SELECT
    parcel_id,
    event_number,
    status,
    LEAD(status) OVER (
        PARTITION BY parcel_id
        ORDER BY event_number
    ) AS next_status
FROM tracking_history
ORDER BY parcel_id, event_number;

-- Number parcels from heaviest to lightest.
SELECT
    tracking_number,
    weight_kg,
    ROW_NUMBER() OVER (ORDER BY weight_kg DESC) AS row_number
FROM parcels;

-- Rank parcels by weight without gaps for ties.
SELECT
    tracking_number,
    weight_kg,
    DENSE_RANK() OVER (ORDER BY weight_kg DESC) AS weight_rank
FROM parcels;

-- Show each parcel and its origin branch's average weight.
SELECT
    tracking_number,
    origin_branch_id,
    weight_kg,
    AVG(weight_kg) OVER (PARTITION BY origin_branch_id) AS average_branch_weight
FROM parcels;

-- Count selected statuses per branch.
SELECT
    branches.branch_id,
    branches.branch_name,
    SUM(CASE WHEN parcels.current_status = 'Registered' THEN 1 ELSE 0 END) AS registered,
    SUM(CASE WHEN parcels.current_status = 'In Transit' THEN 1 ELSE 0 END) AS in_transit,
    SUM(CASE WHEN parcels.current_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered
FROM branches
LEFT JOIN parcels
    ON branches.branch_id = parcels.origin_branch_id
GROUP BY branches.branch_id, branches.branch_name
ORDER BY branches.branch_id;

-- Unpivot the previous report with UNION ALL.
WITH branch_status_counts AS (
    SELECT
        branches.branch_id,
        branches.branch_name,
        SUM(CASE WHEN parcels.current_status = 'Registered' THEN 1 ELSE 0 END) AS registered,
        SUM(CASE WHEN parcels.current_status = 'In Transit' THEN 1 ELSE 0 END) AS in_transit,
        SUM(CASE WHEN parcels.current_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered
    FROM branches
    LEFT JOIN parcels
        ON branches.branch_id = parcels.origin_branch_id
    GROUP BY branches.branch_id, branches.branch_name
)
SELECT branch_id, branch_name, 'Registered' AS status, registered AS parcel_count
FROM branch_status_counts

UNION ALL

SELECT branch_id, branch_name, 'In Transit', in_transit
FROM branch_status_counts

UNION ALL

SELECT branch_id, branch_name, 'Delivered', delivered
FROM branch_status_counts

ORDER BY branch_id, status;

-- Show status counts on every parcel row.
SELECT
    tracking_number,
    current_status,
    COUNT(*) FILTER (WHERE current_status = 'Delivered') OVER () AS delivered_parcels,
    COUNT(*) FILTER (WHERE current_status = 'In Transit') OVER () AS parcels_in_transit
FROM parcels;

-- Order parcels by delivery progress.
SELECT tracking_number, current_status
FROM parcels
ORDER BY
    CASE current_status
        WHEN 'Registered' THEN 1
        WHEN 'In Transit' THEN 2
        WHEN 'Arrived at Airport' THEN 3
        WHEN 'Departed from Airport' THEN 4
        WHEN 'Arrived at Destination Branch' THEN 5
        WHEN 'Out for Delivery' THEN 6
        WHEN 'Delivered' THEN 7
    END;

-- Show the planned query execution.
EXPLAIN
SELECT tracking_number, current_status
FROM parcels
WHERE current_status = 'Delivered';

-- Execute the query and show actual execution details.
EXPLAIN ANALYZE
SELECT tracking_number, current_status
FROM parcels
WHERE current_status = 'Delivered';

-- Find parcels with the same sender/recipient pair as SFW-676767.
SELECT
    tracking_number,
    sender_customer_id,
    recipient_customer_id
FROM parcels
WHERE (sender_customer_id, recipient_customer_id) = (
    SELECT sender_customer_id, recipient_customer_id
    FROM parcels
    WHERE tracking_number = 'SFW-676767'
);
