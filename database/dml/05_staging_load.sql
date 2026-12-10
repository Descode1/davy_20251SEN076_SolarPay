
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 Database Development with PL/SQL
-- Script: 05_staging_load.sql
-- Purpose: Create raw staging tables for CSV imports
-- ============================================================

SHOW CON_NAME;

-- 1. Customers
CREATE TABLE stg_customers_raw (
    customer_id       VARCHAR2(30),
    first_name        VARCHAR2(100),
    last_name         VARCHAR2(100),
    phone_number      VARCHAR2(50),
    email             VARCHAR2(150),
    address           VARCHAR2(300),
    registration_date VARCHAR2(30)
) TABLESPACE SP_DATA;

-- 2. Solar systems
CREATE TABLE stg_solar_systems_raw (
    system_id    VARCHAR2(30),
    system_code  VARCHAR2(50),
    system_type  VARCHAR2(100),
    capacity_wh  VARCHAR2(50),
    system_status VARCHAR2(30)
) TABLESPACE SP_DATA;

-- 3. Installations
CREATE TABLE stg_installations_raw (
    installation_id      VARCHAR2(30),
    customer_id          VARCHAR2(30),
    system_id            VARCHAR2(30),
    installation_date    VARCHAR2(30),
    installation_address VARCHAR2(300),
    installation_status  VARCHAR2(30)
) TABLESPACE SP_DATA;

-- 4. Prepaid accounts
CREATE TABLE stg_prepaid_accounts_raw (
    account_id      VARCHAR2(30),
    installation_id VARCHAR2(30),
    account_number  VARCHAR2(50),
    current_balance VARCHAR2(50),
    account_status  VARCHAR2(30),
    activation_date VARCHAR2(30)
) TABLESPACE SP_DATA;

-- 5. Account transactions
CREATE TABLE stg_account_transactions_raw (
    transaction_id   VARCHAR2(30),
    account_id       VARCHAR2(30),
    transaction_type VARCHAR2(30),
    amount           VARCHAR2(50),
    transaction_date VARCHAR2(30),
    payment_method   VARCHAR2(50),
    payment_reference VARCHAR2(100),
    description      VARCHAR2(300)
) TABLESPACE SP_DATA;

-- 6. Consumption records
CREATE TABLE stg_consumption_raw (
    hour_index      VARCHAR2(30),
    system_code     VARCHAR2(50),
    consumption_wh  VARCHAR2(50)
) TABLESPACE SP_DATA;


SELECT 'CUSTOMERS' AS source_table, COUNT(*) AS row_count
FROM stg_customers_raw
UNION ALL
SELECT 'SOLAR_SYSTEMS', COUNT(*) FROM stg_solar_systems_raw
UNION ALL
SELECT 'INSTALLATIONS', COUNT(*) FROM stg_installations_raw
UNION ALL
SELECT 'PREPAID_ACCOUNTS', COUNT(*) FROM stg_prepaid_accounts_raw
UNION ALL
SELECT 'ACCOUNT_TRANSACTIONS', COUNT(*) FROM stg_account_transactions_raw
UNION ALL
SELECT 'CONSUMPTION_RECORDS', COUNT(*) FROM stg_consumption_raw;
