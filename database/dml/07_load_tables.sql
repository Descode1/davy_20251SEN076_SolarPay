
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- Script: 07_load_tables.sql
-- Purpose: Load cleaned staging data into final tables.
-- ============================================================

-- IMPORTANT:
-- This script replaces existing final-table records.
-- Clean staging tables are not deleted or modified.
-- All changes are rolled back if an error occurs.

BEGIN
    
    -- 1. LOAD PARENT TABLES FIRST

    INSERT INTO CUSTOMERS (
        customer_id, first_name, last_name, phone_number,
        email, address, registration_date
    )
    SELECT
        customer_id, first_name, last_name, phone_number,
        email, address, registration_date
    FROM STG_CUSTOMERS_CLEAN;

    INSERT INTO SOLAR_SYSTEMS (
        system_id, system_code, system_type,
        capacity_wh, system_status
    )
    SELECT
        system_id, system_code, system_type,
        capacity_wh, system_status
    FROM STG_SOLAR_SYSTEMS_CLEAN;

    -- 2. LOAD CHILD TABLES

    INSERT INTO INSTALLATIONS (
        installation_id, customer_id, system_id,
        installation_date, installation_address,
        installation_status
    )
    SELECT
        installation_id, customer_id, system_id,
        installation_date, installation_address,
        installation_status
    FROM STG_INSTALLATIONS_CLEAN;

    INSERT INTO PREPAID_ACCOUNTS (
        account_id, installation_id, account_number,
        current_balance, account_status, activation_date
    )
    SELECT
        account_id, installation_id, account_number,
        current_balance, account_status, activation_date
    FROM STG_PREPAID_ACCOUNTS_CLEAN;

    INSERT INTO ACCOUNT_TRANSACTIONS (
        transaction_id, account_id, transaction_type,
        amount, transaction_date, payment_method,
        payment_reference, description
    )
    SELECT
        transaction_id, account_id, transaction_type,
        amount, transaction_date, payment_method,
        payment_reference, description
    FROM STG_ACCOUNT_TRANSACTIONS_CLEAN;

    -- 3. LOAD CONSUMPTION RECORDS
    -- Generate a unique consumption_id for each record.

    INSERT INTO CONSUMPTION_RECORDS (
        consumption_id, system_id, hour_index, consumption_wh
    )
    SELECT
        ROW_NUMBER() OVER (
            ORDER BY system_id, hour_index
        ),
        system_id,
        hour_index,
        consumption_wh
    FROM STG_CONSUMPTION_CLEAN;

    -- Commit only after every insert succeeds.
    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

-- ============================================================
-- 4. VERIFY FINAL TABLE COUNTS
-- ============================================================

SELECT 'CUSTOMERS' AS table_name, COUNT(*) AS total_rows
FROM CUSTOMERS
UNION ALL
SELECT 'SOLAR_SYSTEMS', COUNT(*) FROM SOLAR_SYSTEMS
UNION ALL
SELECT 'INSTALLATIONS', COUNT(*) FROM INSTALLATIONS
UNION ALL
SELECT 'PREPAID_ACCOUNTS', COUNT(*) FROM PREPAID_ACCOUNTS
UNION ALL
SELECT 'ACCOUNT_TRANSACTIONS', COUNT(*) FROM ACCOUNT_TRANSACTIONS
UNION ALL
SELECT 'CONSUMPTION_RECORDS', COUNT(*) FROM CONSUMPTION_RECORDS;
