-- ============================================================
-- File: 08_constraint_tests.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Negative test cases proving PK, NOT NULL, UNIQUE,
--              CHECK and FOREIGN KEY constraints reject invalid data.
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- ============================================================
-- 2. PRIMARY KEY (PK) VIOLATION TESTS (Expected: ORA-00001)
-- ============================================================

-- Test 2.1: pk_customers (duplicate customer_id = 1)
INSERT INTO customers (
    customer_id, first_name, last_name, phone_number,
    email, address, registration_date
)
VALUES (
    1, 'Test', 'DuplicatePK', '+250780000901',
    'dup.pk1@example.com', 'Kigali, Rwanda', DATE '2025-12-01'
);

-- Test 2.2: pk_solar_systems (duplicate system_id = 1)
INSERT INTO solar_systems (
    system_id, system_code, system_type, capacity_wh, system_status
)
VALUES (
    1, 'System_9901', 'SHS-100W', 1000, 'ACTIVE'
);

-- Test 2.3: pk_installations (duplicate installation_id = 1)
INSERT INTO installations (
    installation_id, customer_id, system_id,
    installation_date, installation_address, installation_status
)
VALUES (
    1, 1, 1, DATE '2025-12-01', 'Kigali, Rwanda', 'COMPLETED'
);

-- Test 2.4: pk_prepaid_accounts (duplicate account_id = 1)
INSERT INTO prepaid_accounts (
    account_id, installation_id, account_number,
    current_balance, account_status, activation_date
)
VALUES (
    1, 2, 'SP-99001', 100.00, 'ACTIVE', DATE '2025-12-01'
);

-- Test 2.5: pk_account_transactions (duplicate transaction_id = 1)
INSERT INTO account_transactions (
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
)
VALUES (
    1, 1, 'TOP_UP', 50.00,
    DATE '2025-12-01', 'MOBILE_MONEY', 'REF-99001', 'Duplicate PK test'
);

-- Test 2.6: pk_consumption_records (duplicate consumption_id = 1)
INSERT INTO consumption_records (
    consumption_id, system_id, hour_index, consumption_wh
)
VALUES (
    1, 1, 99999, 12.50
);

-- ============================================================
-- 3. NOT NULL VIOLATION TESTS (Expected: ORA-01400 / ORA-01407)
-- ============================================================

-- Test 3.1: INSERT NULL into NOT NULL column (customers.first_name)
INSERT INTO customers (
    customer_id, first_name, last_name, phone_number,
    email, address, registration_date
)
VALUES (
    9001, NULL, 'TestUser', '+250780000902',
    'null.fn@example.com', 'Kigali, Rwanda', DATE '2025-12-01'
);

-- Test 3.2: UPDATE NOT NULL column to NULL (prepaid_accounts.account_status)
UPDATE prepaid_accounts
SET account_status = NULL
WHERE account_id = 1;

-- ============================================================
-- 4. UNIQUE CONSTRAINT VIOLATION TESTS (Expected: ORA-00001)
-- ============================================================

-- Test 4.1: uq_customers_phone_number (duplicate phone '+250791867825' from customer 1)
INSERT INTO customers (
    customer_id, first_name, last_name, phone_number,
    email, address, registration_date
)
VALUES (
    9002, 'Unique', 'PhoneTest', '+250791867825',
    'unique.phone@example.com', 'Kigali, Rwanda', DATE '2025-12-01'
);

-- Test 4.2: uq_customers_email (duplicate email from customer 1)
INSERT INTO customers (
    customer_id, first_name, last_name, phone_number,
    email, address, registration_date
)
VALUES (
    9003, 'Unique', 'EmailTest', '+250780000903',
    'vestine.niyomugabo1@example.com', 'Kigali, Rwanda', DATE '2025-12-01'
);

-- Test 4.3: uq_solar_systems_system_code (duplicate 'System_1')
INSERT INTO solar_systems (
    system_id, system_code, system_type, capacity_wh, system_status
)
VALUES (
    9001, 'System_1', 'SHS-100W', 1000, 'ACTIVE'
);

-- Test 4.4: uq_prepaid_accounts_installation_id (second account for installation_id = 1)
INSERT INTO prepaid_accounts (
    account_id, installation_id, account_number,
    current_balance, account_status, activation_date
)
VALUES (
    9001, 1, 'SP-99002', 50.00, 'ACTIVE', DATE '2025-12-01'
);

-- Test 4.5: uq_prepaid_accounts_account_number (duplicate 'SP-00001' on account 2)
UPDATE prepaid_accounts
SET account_number = 'SP-00001'
WHERE account_id = 2;

-- Test 4.6: uq_account_transactions_payment_reference (duplicate 'TOPUP-0001-1')
INSERT INTO account_transactions (
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
)
VALUES (
    9001, 1, 'TOP_UP', 25.00,
    DATE '2025-12-01', 'MOBILE_MONEY', 'TOPUP-0001-1', 'Duplicate reference test'
);

-- Test 4.7: uq_consumption_records_system_hour (duplicate system_id=1, hour_index=1)
INSERT INTO consumption_records (
    consumption_id, system_id, hour_index, consumption_wh
)
VALUES (
    900001, 1, 1, 5.00
);

-- ============================================================
-- 5. CHECK CONSTRAINT VIOLATION TESTS (Expected: ORA-02290)
-- ============================================================

-- Test 5.1: ck_solar_systems_capacity_wh (capacity_wh <= 0)
INSERT INTO solar_systems (
    system_id, system_code, system_type, capacity_wh, system_status
)
VALUES (
    9002, 'System_9902', 'SHS-100W', 0, 'ACTIVE'
);

-- Test 5.2: ck_solar_systems_system_status (invalid status 'BROKEN')
UPDATE solar_systems
SET system_status = 'BROKEN'
WHERE system_id = 1;

-- Test 5.3: ck_installations_installation_status (invalid status 'UNKNOWN')
UPDATE installations
SET installation_status = 'UNKNOWN'
WHERE installation_id = 1;

-- Test 5.4: ck_prepaid_accounts_current_balance (negative balance)
UPDATE prepaid_accounts
SET current_balance = -10.00
WHERE account_id = 1;

-- Test 5.5: ck_prepaid_accounts_account_status (invalid status 'FROZEN')
UPDATE prepaid_accounts
SET account_status = 'FROZEN'
WHERE account_id = 1;

-- Test 5.6: ck_account_transactions_transaction_type (invalid type 'REFUND')
INSERT INTO account_transactions (
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
)
VALUES (
    9002, 1, 'REFUND', 20.00,
    DATE '2025-12-01', 'MOBILE_MONEY', 'REF-99002', 'Invalid type test'
);

-- Test 5.7: ck_account_transactions_amount (amount <= 0)
INSERT INTO account_transactions (
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
)
VALUES (
    9003, 1, 'TOP_UP', 0.00,
    DATE '2025-12-01', 'MOBILE_MONEY', 'REF-99003', 'Zero amount test'
);

-- Test 5.8: ck_consumption_records_consumption_wh (negative consumption)
INSERT INTO consumption_records (
    consumption_id, system_id, hour_index, consumption_wh
)
VALUES (
    900002, 1, 99999, -2.50
);

-- ============================================================
-- 6. FOREIGN KEY VIOLATION TESTS (Expected: ORA-02291)
-- ============================================================

-- Test 6.1: fk_installations_customers (non-existent customer_id = 99999)
INSERT INTO installations (
    installation_id, customer_id, system_id,
    installation_date, installation_address, installation_status
)
VALUES (
    9001, 99999, 1, DATE '2025-12-01', 'Kigali, Rwanda', 'PENDING'
);

-- Test 6.2: fk_installations_solar_systems (non-existent system_id = 99999)
INSERT INTO installations (
    installation_id, customer_id, system_id,
    installation_date, installation_address, installation_status
)
VALUES (
    9002, 1, 99999, DATE '2025-12-01', 'Kigali, Rwanda', 'PENDING'
);

-- Test 6.3: fk_prepaid_accounts_installations (non-existent installation_id = 99999)
INSERT INTO prepaid_accounts (
    account_id, installation_id, account_number,
    current_balance, account_status, activation_date
)
VALUES (
    9002, 99999, 'SP-99003', 100.00, 'ACTIVE', DATE '2025-12-01'
);

-- Test 6.4: fk_account_transactions_prepaid_accounts (non-existent account_id = 99999)
INSERT INTO account_transactions (
    transaction_id, account_id, transaction_type, amount,
    transaction_date, payment_method, payment_reference, description
)
VALUES (
    9004, 99999, 'TOP_UP', 50.00,
    DATE '2025-12-01', 'MOBILE_MONEY', 'REF-99004', 'Orphan transaction test'
);

-- Test 6.5: fk_consumption_records_solar_systems (non-existent system_id = 99999)
INSERT INTO consumption_records (
    consumption_id, system_id, hour_index, consumption_wh
)
VALUES (
    900003, 99999, 1, 10.00
);

-- Ensure no uncommitted changes remain.
ROLLBACK;

-- ============================================================
-- 7. VERIFY ALL CONSTRAINTS REMAIN ENABLED AND VALIDATED
-- ============================================================
SELECT
    constraint_name,
    constraint_type,
    table_name,
    status,
    validated
FROM user_constraints
WHERE table_name IN (
    'CUSTOMERS',
    'SOLAR_SYSTEMS',
    'INSTALLATIONS',
    'PREPAID_ACCOUNTS',
    'ACCOUNT_TRANSACTIONS',
    'CONSUMPTION_RECORDS'
)
ORDER BY table_name, constraint_type, constraint_name;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
