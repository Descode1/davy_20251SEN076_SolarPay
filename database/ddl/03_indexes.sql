
-- ============================================================
-- File: 03_indexes.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Creates indexes for foreign keys and queries.
-- Index tablespace: SP_IDX
-- ============================================================

-- Index for installations.customer_id foreign key.
CREATE INDEX idx_installations_customer_id
ON installations(customer_id)
TABLESPACE SP_IDX;

-- Index for installations.system_id foreign key.
CREATE INDEX idx_installations_system_id
ON installations(system_id)
TABLESPACE SP_IDX;

-- Composite index for account transaction lookups by account
-- and chronological ordering/filtering by transaction date.
-- Its leading column also indexes the account_id foreign key.
CREATE INDEX idx_account_transactions_account_date
ON account_transactions(account_id, transaction_date)
TABLESPACE SP_IDX;

-- Index for consumption_records.system_id foreign key.
CREATE INDEX idx_consumption_records_system_id
ON consumption_records(system_id)
TABLESPACE SP_IDX;

-- The unique constraint on prepaid_accounts.installation_id
-- already creates a unique index and supports its foreign key.
-- The unique constraints in Script 02 create unique indexes
-- for the other unique columns and combinations.

-- Verify indexes and their tablespaces.
SELECT
    index_name,
    table_name,
    uniqueness,
    tablespace_name,
    status
FROM user_indexes
WHERE table_name IN (
    'CUSTOMERS',
    'SOLAR_SYSTEMS',
    'INSTALLATIONS',
    'PREPAID_ACCOUNTS',
    'ACCOUNT_TRANSACTIONS',
    'CONSUMPTION_RECORDS'
)
ORDER BY table_name, index_name;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
