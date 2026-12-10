
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- Script: 10_validation.sql
-- Purpose: Validate loaded data and database relationships.
-- ============================================================

-- 1. CONFIRM CURRENT PDB

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;


-- 2. COMPARE RAW, CLEAN AND FINAL ROW COUNTS

SELECT 'CUSTOMERS' AS table_name,
       (SELECT COUNT(*) FROM STG_CUSTOMERS_RAW) AS raw_rows,
       (SELECT COUNT(*) FROM STG_CUSTOMERS_CLEAN) AS clean_rows,
       (SELECT COUNT(*) FROM CUSTOMERS) AS final_rows
FROM DUAL

UNION ALL

SELECT 'SOLAR_SYSTEMS',
       (SELECT COUNT(*) FROM STG_SOLAR_SYSTEMS_RAW),
       (SELECT COUNT(*) FROM STG_SOLAR_SYSTEMS_CLEAN),
       (SELECT COUNT(*) FROM SOLAR_SYSTEMS)
FROM DUAL

UNION ALL

SELECT 'INSTALLATIONS',
       (SELECT COUNT(*) FROM STG_INSTALLATIONS_RAW),
       (SELECT COUNT(*) FROM STG_INSTALLATIONS_CLEAN),
       (SELECT COUNT(*) FROM INSTALLATIONS)
FROM DUAL

UNION ALL

SELECT 'PREPAID_ACCOUNTS',
       (SELECT COUNT(*) FROM STG_PREPAID_ACCOUNTS_RAW),
       (SELECT COUNT(*) FROM STG_PREPAID_ACCOUNTS_CLEAN),
       (SELECT COUNT(*) FROM PREPAID_ACCOUNTS)
FROM DUAL

UNION ALL

SELECT 'ACCOUNT_TRANSACTIONS',
       (SELECT COUNT(*) FROM STG_ACCOUNT_TRANSACTIONS_RAW),
       (SELECT COUNT(*) FROM STG_ACCOUNT_TRANSACTIONS_CLEAN),
       (SELECT COUNT(*) FROM ACCOUNT_TRANSACTIONS)
FROM DUAL

UNION ALL

SELECT 'CONSUMPTION_RECORDS',
       (SELECT COUNT(*) FROM STG_CONSUMPTION_RAW),
       (SELECT COUNT(*) FROM STG_CONSUMPTION_CLEAN),
       (SELECT COUNT(*) FROM CONSUMPTION_RECORDS)
FROM DUAL;


-- 3. CHECK FOR ORPHAN RECORDS

-- Installations without customers
SELECT COUNT(*) AS orphan_installations_customers
FROM INSTALLATIONS i
LEFT JOIN CUSTOMERS c ON i.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- Installations without solar systems
SELECT COUNT(*) AS orphan_installations_systems
FROM INSTALLATIONS i
LEFT JOIN SOLAR_SYSTEMS s ON i.system_id = s.system_id
WHERE s.system_id IS NULL;

-- Accounts without installations
SELECT COUNT(*) AS orphan_accounts
FROM PREPAID_ACCOUNTS p
LEFT JOIN INSTALLATIONS i
    ON p.installation_id = i.installation_id
WHERE i.installation_id IS NULL;

-- Transactions without accounts
SELECT COUNT(*) AS orphan_transactions
FROM ACCOUNT_TRANSACTIONS t
LEFT JOIN PREPAID_ACCOUNTS p
    ON t.account_id = p.account_id
WHERE p.account_id IS NULL;

-- Consumption records without solar systems
SELECT COUNT(*) AS orphan_consumption
FROM CONSUMPTION_RECORDS cr
LEFT JOIN SOLAR_SYSTEMS s ON cr.system_id = s.system_id
WHERE s.system_id IS NULL;


-- 4. VERIFY CONSTRAINT STATUS

SELECT
    constraint_name,
    table_name,
    constraint_type,
    status,
    validated
FROM USER_CONSTRAINTS
WHERE table_name IN (
    'CUSTOMERS',
    'SOLAR_SYSTEMS',
    'INSTALLATIONS',
    'PREPAID_ACCOUNTS',
    'ACCOUNT_TRANSACTIONS',
    'CONSUMPTION_RECORDS'
)
ORDER BY table_name, constraint_type, constraint_name;


-- 5. JOIN QUERY
-- Display customers, their installations and solar systems.

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    i.installation_id,
    s.system_code,
    s.system_status
FROM CUSTOMERS c
JOIN INSTALLATIONS i
    ON c.customer_id = i.customer_id
JOIN SOLAR_SYSTEMS s
    ON i.system_id = s.system_id
ORDER BY c.customer_id
FETCH FIRST 20 ROWS ONLY;


-- 6. GROUP BY QUERY
-- Count solar systems by operational status.

SELECT
    system_status,
    COUNT(*) AS total_systems
FROM SOLAR_SYSTEMS
GROUP BY system_status
ORDER BY system_status;


-- 7. SUBQUERY
-- Find customers who have prepaid accounts.

SELECT
    customer_id,
    first_name,
    last_name
FROM CUSTOMERS
WHERE customer_id IN (
    SELECT i.customer_id
    FROM INSTALLATIONS i
    WHERE i.installation_id IN (
        SELECT p.installation_id
        FROM PREPAID_ACCOUNTS p
    )
)
ORDER BY customer_id;


-- 8. CONSUMPTION SUMMARY
-- Calculate total and average recorded consumption per system.

SELECT
    s.system_code,
    COUNT(cr.consumption_id) AS total_readings,
    SUM(cr.consumption_wh) AS total_consumption_wh,
    ROUND(AVG(cr.consumption_wh), 2) AS average_consumption_wh
FROM SOLAR_SYSTEMS s
JOIN CONSUMPTION_RECORDS cr
    ON s.system_id = cr.system_id
GROUP BY s.system_code
ORDER BY s.system_code;
