
-- ============================================================
-- File: 02_constraints.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Adds named PK, FK, UNIQUE and CHECK constraints.
-- ============================================================

-- ============================================================
-- 1. CUSTOMERS
-- ============================================================

ALTER TABLE customers
ADD CONSTRAINT pk_customers
PRIMARY KEY (customer_id)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE customers
ADD CONSTRAINT uq_customers_phone_number
UNIQUE (phone_number)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE customers
ADD CONSTRAINT uq_customers_email
UNIQUE (email)
USING INDEX TABLESPACE SP_IDX;


-- ============================================================
-- 2. SOLAR_SYSTEMS
-- ============================================================

ALTER TABLE solar_systems
ADD CONSTRAINT pk_solar_systems
PRIMARY KEY (system_id)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE solar_systems
ADD CONSTRAINT uq_solar_systems_system_code
UNIQUE (system_code)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE solar_systems
ADD CONSTRAINT ck_solar_systems_capacity_wh
CHECK (capacity_wh IS NULL OR capacity_wh > 0);

ALTER TABLE solar_systems
ADD CONSTRAINT ck_solar_systems_system_status
CHECK (
    system_status IN ('ACTIVE', 'INACTIVE', 'MAINTENANCE')
);


-- ============================================================
-- 3. INSTALLATIONS
-- ============================================================

ALTER TABLE installations
ADD CONSTRAINT pk_installations
PRIMARY KEY (installation_id)
USING INDEX TABLESPACE SP_IDX;

-- Oracle default delete behavior: NO ACTION.
ALTER TABLE installations
ADD CONSTRAINT fk_installations_customers
FOREIGN KEY (customer_id)
REFERENCES customers(customer_id);

-- Oracle default delete behavior: NO ACTION.
ALTER TABLE installations
ADD CONSTRAINT fk_installations_solar_systems
FOREIGN KEY (system_id)
REFERENCES solar_systems(system_id);

ALTER TABLE installations
ADD CONSTRAINT ck_installations_installation_status
CHECK (
    installation_status IN ('PENDING', 'COMPLETED', 'CANCELLED')
);


-- ============================================================
-- 4. PREPAID_ACCOUNTS
-- ============================================================

ALTER TABLE prepaid_accounts
ADD CONSTRAINT pk_prepaid_accounts
PRIMARY KEY (account_id)
USING INDEX TABLESPACE SP_IDX;

-- Oracle default delete behavior: NO ACTION.
ALTER TABLE prepaid_accounts
ADD CONSTRAINT fk_prepaid_accounts_installations
FOREIGN KEY (installation_id)
REFERENCES installations(installation_id);

ALTER TABLE prepaid_accounts
ADD CONSTRAINT uq_prepaid_accounts_installation_id
UNIQUE (installation_id)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE prepaid_accounts
ADD CONSTRAINT uq_prepaid_accounts_account_number
UNIQUE (account_number)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE prepaid_accounts
ADD CONSTRAINT ck_prepaid_accounts_current_balance
CHECK (current_balance >= 0);

ALTER TABLE prepaid_accounts
ADD CONSTRAINT ck_prepaid_accounts_account_status
CHECK (
    account_status IN ('ACTIVE', 'SUSPENDED', 'CLOSED')
);


-- ============================================================
-- 5. ACCOUNT_TRANSACTIONS
-- ============================================================

ALTER TABLE account_transactions
ADD CONSTRAINT pk_account_transactions
PRIMARY KEY (transaction_id)
USING INDEX TABLESPACE SP_IDX;

-- Deleting an account deletes its associated transactions.
ALTER TABLE account_transactions
ADD CONSTRAINT fk_account_transactions_prepaid_accounts
FOREIGN KEY (account_id)
REFERENCES prepaid_accounts(account_id)
ON DELETE CASCADE;

ALTER TABLE account_transactions
ADD CONSTRAINT ck_account_transactions_transaction_type
CHECK (
    transaction_type IN ('TOP_UP', 'ENERGY_CHARGE')
);

ALTER TABLE account_transactions
ADD CONSTRAINT ck_account_transactions_amount
CHECK (amount > 0);

ALTER TABLE account_transactions
ADD CONSTRAINT uq_account_transactions_payment_reference
UNIQUE (payment_reference)
USING INDEX TABLESPACE SP_IDX;


-- ============================================================
-- 6. CONSUMPTION_RECORDS
-- ============================================================

ALTER TABLE consumption_records
ADD CONSTRAINT pk_consumption_records
PRIMARY KEY (consumption_id)
USING INDEX TABLESPACE SP_IDX;

-- Oracle default delete behavior: NO ACTION.
ALTER TABLE consumption_records
ADD CONSTRAINT fk_consumption_records_solar_systems
FOREIGN KEY (system_id)
REFERENCES solar_systems(system_id);

ALTER TABLE consumption_records
ADD CONSTRAINT uq_consumption_records_system_hour
UNIQUE (system_id, hour_index)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE consumption_records
ADD CONSTRAINT ck_consumption_records_consumption_wh
CHECK (
    consumption_wh IS NULL OR consumption_wh >= 0
);


-- ============================================================
-- 7. VERIFY CONSTRAINT STATUS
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
-- 8. VERIFY NO DISABLED OR UNVALIDATED CONSTRAINTS
-- ============================================================

SELECT
    constraint_name,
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
AND (status <> 'ENABLED' OR validated <> 'VALIDATED');


-- ============================================================
-- END OF SCRIPT
-- ============================================================
