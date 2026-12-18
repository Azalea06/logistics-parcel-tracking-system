-- ____________________________________________________________
-- LAB 16: TRANSACTIONS AND ACID PROPERTIES
-- ____________________________________________________________

-- Test ROLLBACK with a parcel status.
BEGIN;

UPDATE parcels
SET current_status = 'In Transit'
WHERE tracking_number = 'SFW-676767';

ROLLBACK;

-- Check if the old status is back.
SELECT tracking_number, current_status
FROM parcels
WHERE tracking_number = 'SFW-676767';


-- Test COMMIT with a delivery note.
BEGIN;

UPDATE delivery_confirmations
SET notes = 'COMMIT test'
WHERE parcel_id = 5;

COMMIT;

-- Put the old note back after the test.
UPDATE delivery_confirmations
SET notes = 'Parcel received successfully.'
WHERE parcel_id = 5;

-- Check if the old note is back.
SELECT parcel_id, notes
FROM delivery_confirmations
WHERE parcel_id = 5;


-- ____________________________________________________________
-- SAVEPOINT
-- ____________________________________________________________

BEGIN;

UPDATE delivery_confirmations
SET notes = 'First savepoint change'
WHERE parcel_id = 5;

SAVEPOINT first_point;

UPDATE delivery_confirmations
SET notes = 'Second savepoint change'
WHERE parcel_id = 5;

ROLLBACK TO SAVEPOINT first_point;

-- Check the note after rollback to savepoint.
SELECT parcel_id, notes
FROM delivery_confirmations
WHERE parcel_id = 5;

ROLLBACK;

-- Check if the old note is back.
SELECT parcel_id, notes
FROM delivery_confirmations
WHERE parcel_id = 5;


-- ____________________________________________________________
-- TRANSACTION ISOLATION LEVELS
-- ____________________________________________________________

-- Check REPEATABLE READ.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SHOW transaction_isolation;
COMMIT;

-- Check READ COMMITTED.
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SHOW transaction_isolation;
COMMIT;

-- Check SERIALIZABLE.
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SHOW transaction_isolation;
COMMIT;

-- Check READ UNCOMMITTED.
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SHOW transaction_isolation;
COMMIT;


-- ____________________________________________________________
-- ERROR HANDLING
-- ____________________________________________________________

DO $$
DECLARE
    parcel_weight DECIMAL;
BEGIN
    SELECT weight_kg INTO STRICT parcel_weight
    FROM parcels
    WHERE tracking_number = 'SFW-999999';

    RAISE NOTICE 'Parcel weight: %', parcel_weight;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE NOTICE 'Error: Parcel was not found';
END $$;


-- ____________________________________________________________
-- CHECK LOCKS IN THE DATABASE
-- ____________________________________________________________

SELECT
    pg_stat_activity.pid,
    pg_stat_activity.usename,
    pg_locks.locktype,
    pg_locks.mode,
    pg_locks.granted,
    pg_stat_activity.query
FROM pg_catalog.pg_locks
INNER JOIN pg_catalog.pg_stat_activity
    ON pg_locks.pid = pg_stat_activity.pid
WHERE pg_stat_activity.datname = 'logistics_db'
ORDER BY pg_stat_activity.pid;
