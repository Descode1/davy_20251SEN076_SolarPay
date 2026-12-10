
-- ============================================================
-- File: 01_create_tables.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Creates the six SolarPay database tables.
-- ============================================================

-- 1. CUSTOMERS
CREATE TABLE customers (
    customer_id       NUMBER(10)      NOT NULL,
    first_name        VARCHAR2(50)    NOT NULL,
    last_name         VARCHAR2(50)    NOT NULL,
    phone_number      VARCHAR2(20)    NOT NULL,
    email             VARCHAR2(100),
    address           VARCHAR2(200)   NOT NULL,
    registration_date DATE            NOT NULL
);

-- 2. SOLAR_SYSTEMS
CREATE TABLE solar_systems (
    system_id         NUMBER(10)      NOT NULL,
    system_code       VARCHAR2(30)    NOT NULL,
    system_type       VARCHAR2(50),
    capacity_wh       NUMBER(10),
    system_status     VARCHAR2(20)    NOT NULL
);

-- 3. INSTALLATIONS
CREATE TABLE installations (
    installation_id      NUMBER(10)      NOT NULL,
    customer_id          NUMBER(10)      NOT NULL,
    system_id            NUMBER(10)      NOT NULL,
    installation_date    DATE            NOT NULL,
    installation_address VARCHAR2(200)   NOT NULL,
    installation_status  VARCHAR2(20)    NOT NULL
);

-- 4. PREPAID_ACCOUNTS
CREATE TABLE prepaid_accounts (
    account_id       NUMBER(10)      NOT NULL,
    installation_id NUMBER(10)      NOT NULL,
    account_number   VARCHAR2(30)    NOT NULL,
    current_balance  NUMBER(12,2)    NOT NULL,
    account_status   VARCHAR2(20)    NOT NULL,
    activation_date  DATE            NOT NULL
);

-- 5. ACCOUNT_TRANSACTIONS
CREATE TABLE account_transactions (
    transaction_id   NUMBER(10)      NOT NULL,
    account_id       NUMBER(10)      NOT NULL,
    transaction_type VARCHAR2(20)    NOT NULL,
    amount           NUMBER(12,2)    NOT NULL,
    transaction_date DATE            NOT NULL,
    payment_method   VARCHAR2(30),
    payment_reference VARCHAR2(50),
    description      VARCHAR2(255)
);

-- 6. CONSUMPTION_RECORDS
CREATE TABLE consumption_records (
    consumption_id NUMBER(10)      NOT NULL,
    system_id      NUMBER(10)      NOT NULL,
    hour_index     NUMBER(10)      NOT NULL,
    consumption_wh NUMBER(12,2)
);

-- ============================================================
-- END OF SCRIPT
-- ============================================================
