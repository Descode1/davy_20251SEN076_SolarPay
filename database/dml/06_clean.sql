
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- Script: 06_clean.sql
-- Purpose: Clean and convert raw staging data.
-- ============================================================

-- Populate existing clean staging tables.
-- Does not drop or recreate any tables.
-- ============================================================

-- ============================================================
-- 1. CLEAN CUSTOMERS
-- ============================================================

INSERT INTO STG_CUSTOMERS_CLEAN (
    customer_id, first_name, last_name, phone_number,
    email, address, registration_date
)
WITH parsed AS (
    SELECT
        TO_NUMBER(TRIM(customer_id) DEFAULT NULL ON CONVERSION ERROR) customer_id,
        TRIM(first_name) first_name,
        TRIM(last_name) last_name,
        TRIM(phone_number) phone_number,
        NULLIF(TRIM(email), '') email,
        TRIM(address) address,
        TRIM(registration_date) registration_date_text,
        TO_DATE(TRIM(registration_date) DEFAULT NULL ON CONVERSION ERROR,
                'YYYY-MM-DD') registration_date
    FROM STG_CUSTOMERS_RAW
)
SELECT
    customer_id, first_name, last_name, phone_number,
    email, address, registration_date
FROM parsed
WHERE customer_id IS NOT NULL
  AND first_name IS NOT NULL
  AND last_name IS NOT NULL
  AND phone_number IS NOT NULL
  AND address IS NOT NULL
  AND (registration_date_text IS NULL OR registration_date IS NOT NULL);


-- ============================================================
-- 2. CLEAN SOLAR SYSTEMS
-- ============================================================

INSERT INTO STG_SOLAR_SYSTEMS_CLEAN (
    system_id, system_code, system_type, capacity_wh, system_status
)
WITH parsed AS (
    SELECT
        TO_NUMBER(TRIM(system_id) DEFAULT NULL ON CONVERSION ERROR) system_id,
        TRIM(system_code) system_code,
        TRIM(system_type) system_type,
        TO_NUMBER(NULLIF(TRIM(capacity_wh), '')
                  DEFAULT NULL ON CONVERSION ERROR) capacity_wh,
        TRIM(capacity_wh) capacity_text,
        UPPER(TRIM(system_status)) system_status
    FROM STG_SOLAR_SYSTEMS_RAW
)
SELECT
    system_id, system_code, system_type, capacity_wh, system_status
FROM parsed
WHERE system_id IS NOT NULL
  AND system_code IS NOT NULL
  AND system_type IS NOT NULL
  AND (capacity_text IS NULL OR capacity_wh > 0)
  AND system_status IN ('ACTIVE', 'INACTIVE', 'MAINTENANCE');


-- ============================================================
-- 3. CLEAN INSTALLATIONS
-- ============================================================

INSERT INTO STG_INSTALLATIONS_CLEAN (
    installation_id, customer_id, system_id,
    installation_date, installation_address, installation_status
)
WITH parsed AS (
    SELECT
        TO_NUMBER(TRIM(installation_id) DEFAULT NULL ON CONVERSION ERROR) installation_id,
        TO_NUMBER(TRIM(customer_id) DEFAULT NULL ON CONVERSION ERROR) customer_id,
        TO_NUMBER(TRIM(system_id) DEFAULT NULL ON CONVERSION ERROR) system_id,
        TO_DATE(TRIM(installation_date) DEFAULT NULL ON CONVERSION ERROR,
                'YYYY-MM-DD') installation_date,
        TRIM(installation_address) installation_address,
        UPPER(TRIM(installation_status)) installation_status
    FROM STG_INSTALLATIONS_RAW
)
SELECT
    installation_id, customer_id, system_id,
    installation_date, installation_address, installation_status
FROM parsed
WHERE installation_id IS NOT NULL
  AND customer_id IS NOT NULL
  AND system_id IS NOT NULL
  AND installation_date IS NOT NULL
  AND installation_address IS NOT NULL
  AND installation_status IN ('PENDING', 'COMPLETED', 'CANCELLED');


-- ============================================================
-- 4. CLEAN PREPAID ACCOUNTS
-- ============================================================

INSERT INTO STG_PREPAID_ACCOUNTS_CLEAN (
    account_id, installation_id, account_number,
    current_balance, account_status, activation_date
)
WITH parsed AS (
    SELECT
        TO_NUMBER(TRIM(account_id) DEFAULT NULL ON CONVERSION ERROR) account_id,
        TO_NUMBER(TRIM(installation_id) DEFAULT NULL ON CONVERSION ERROR) installation_id,
        TRIM(account_number) account_number,
        TO_NUMBER(TRIM(current_balance) DEFAULT NULL ON CONVERSION ERROR) current_balance,
        UPPER(TRIM(account_status)) account_status,
        TO_DATE(TRIM(activation_date) DEFAULT NULL ON CONVERSION ERROR,
                'YYYY-MM-DD') activation_date
    FROM STG_PREPAID_ACCOUNTS_RAW
)
SELECT
    account_id, installation_id, account_number,
    current_balance, account_status, activation_date
FROM parsed
WHERE account_id IS NOT NULL
  AND installation_id IS NOT NULL
  AND account_number IS NOT NULL
  AND current_balance >= 0
  AND account_status IN ('ACTIVE', 'SUSPENDED', 'CLOSED')
  AND activation_date IS NOT NULL;


-- ============================================================
-- 5. CLEAN ACCOUNT TRANSACTIONS
-- ============================================================

INSERT INTO STG_ACCOUNT_TRANSACTIONS_CLEAN (
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
)
WITH parsed AS (
    SELECT
        TO_NUMBER(TRIM(transaction_id) DEFAULT NULL ON CONVERSION ERROR) transaction_id,
        TO_NUMBER(TRIM(account_id) DEFAULT NULL ON CONVERSION ERROR) account_id,
        UPPER(TRIM(transaction_type)) transaction_type,
        TO_NUMBER(TRIM(amount) DEFAULT NULL ON CONVERSION ERROR) amount,
        TO_DATE(TRIM(transaction_date) DEFAULT NULL ON CONVERSION ERROR,
                'YYYY-MM-DD') transaction_date,
        NULLIF(TRIM(payment_method), '') payment_method,
        NULLIF(TRIM(payment_reference), '') payment_reference,
        NULLIF(TRIM(description), '') description
    FROM STG_ACCOUNT_TRANSACTIONS_RAW
)
SELECT
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
FROM parsed
WHERE transaction_id IS NOT NULL
  AND account_id IS NOT NULL
  AND transaction_type IN ('TOP_UP', 'ENERGY_CHARGE')
  AND amount > 0
  AND transaction_date IS NOT NULL;


-- ============================================================
-- 6. CLEAN CONSUMPTION RECORDS
-- ============================================================

INSERT INTO STG_CONSUMPTION_CLEAN (
    system_id, hour_index, consumption_wh
)
WITH parsed AS (
    SELECT
        TO_NUMBER(
            REGEXP_SUBSTR(TRIM(system_code), '[0-9]+')
            DEFAULT NULL ON CONVERSION ERROR
        ) system_id,
        TO_NUMBER(TRIM(hour_index) DEFAULT NULL ON CONVERSION ERROR) hour_index,
        TO_NUMBER(TRIM(consumption_wh) DEFAULT NULL ON CONVERSION ERROR) consumption_wh
    FROM STG_CONSUMPTION_RAW
)
SELECT
    system_id, hour_index, consumption_wh
FROM parsed
WHERE system_id BETWEEN 1 AND 500
  AND hour_index >= 0
  AND consumption_wh >= 0;

COMMIT;


-- ============================================================
-- 7. VERIFY CLEANING RESULTS
-- ============================================================

SELECT 'CUSTOMERS' AS table_name, COUNT(*) AS clean_rows
FROM STG_CUSTOMERS_CLEAN
UNION ALL
SELECT 'SOLAR SYSTEMS', COUNT(*)
FROM STG_SOLAR_SYSTEMS_CLEAN
UNION ALL
SELECT 'INSTALLATIONS', COUNT(*)
FROM STG_INSTALLATIONS_CLEAN
UNION ALL
SELECT 'PREPAID ACCOUNTS', COUNT(*)
FROM STG_PREPAID_ACCOUNTS_CLEAN
UNION ALL
SELECT 'ACCOUNT TRANSACTIONS', COUNT(*)
FROM STG_ACCOUNT_TRANSACTIONS_CLEAN
UNION ALL
SELECT 'CONSUMPTION RECORDS', COUNT(*)
FROM STG_CONSUMPTION_CLEAN;
