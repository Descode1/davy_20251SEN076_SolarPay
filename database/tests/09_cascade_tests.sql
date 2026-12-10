-- ============================================================
-- File: 09_cascade_tests.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Demonstrates referential actions (NO ACTION and
--              ON DELETE CASCADE) on parent/child relationships.
--              Uses SAVEPOINT and ROLLBACK to preserve data.
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- 2. DISPLAY CONFIGURED FOREIGN KEY DELETE RULES
SELECT
    constraint_name,
    table_name AS child_table,
    r_constraint_name AS referenced_pk,
    delete_rule,
    status,
    validated
FROM user_constraints
WHERE constraint_type = 'R'
  AND table_name IN (
      'INSTALLATIONS',
      'PREPAID_ACCOUNTS',
      'ACCOUNT_TRANSACTIONS',
      'CONSUMPTION_RECORDS'
  )
ORDER BY table_name, constraint_name;

-- ============================================================
-- 3. NO ACTION TESTS (Expected: ORA-02292 Delete Rejected)
-- ============================================================

-- Test 3.1: fk_installations_customers (NO ACTION)
-- Deleting a customer with existing installations must fail.
SELECT COUNT(*) AS installations_for_customer_1
FROM installations
WHERE customer_id = 1;

DELETE FROM customers
WHERE customer_id = 1;

-- Test 3.2: fk_installations_solar_systems / fk_consumption_records_solar_systems (NO ACTION)
-- Deleting a solar system referenced by installations or consumption records must fail.
SELECT COUNT(*) AS installations_for_system_1
FROM installations
WHERE system_id = 1;

SELECT COUNT(*) AS consumption_for_system_1
FROM consumption_records
WHERE system_id = 1;

DELETE FROM solar_systems
WHERE system_id = 1;

-- Test 3.3: fk_prepaid_accounts_installations (NO ACTION)
-- Deleting an installation that has a prepaid account must fail.
SELECT COUNT(*) AS accounts_for_installation_1
FROM prepaid_accounts
WHERE installation_id = 1;

DELETE FROM installations
WHERE installation_id = 1;

-- ============================================================
-- 4. ON DELETE CASCADE TEST (fk_account_transactions_prepaid_accounts)
-- ============================================================
-- Deleting a prepaid account automatically deletes all of its
-- child rows in ACCOUNT_TRANSACTIONS.

-- 4.1 Check parent and child counts BEFORE delete
SELECT
    (SELECT COUNT(*) FROM prepaid_accounts WHERE account_id = 1) AS parent_account_before,
    (SELECT COUNT(*) FROM account_transactions WHERE account_id = 1) AS child_tx_before
FROM DUAL;

-- 4.2 Set savepoint so the loaded dataset can be restored after the test
SAVEPOINT before_cascade_test;

-- 4.3 Delete parent prepaid account (cascades to account_transactions)
DELETE FROM prepaid_accounts
WHERE account_id = 1;

-- 4.4 Check parent and child counts AFTER delete (both must be 0)
SELECT
    (SELECT COUNT(*) FROM prepaid_accounts WHERE account_id = 1) AS parent_account_after,
    (SELECT COUNT(*) FROM account_transactions WHERE account_id = 1) AS child_tx_after
FROM DUAL;

-- 4.5 Roll back to preserve the loaded dataset
ROLLBACK TO before_cascade_test;
ROLLBACK;

-- 4.6 Confirm parent and child rows are restored
SELECT
    (SELECT COUNT(*) FROM prepaid_accounts WHERE account_id = 1) AS parent_account_restored,
    (SELECT COUNT(*) FROM account_transactions WHERE account_id = 1) AS child_tx_restored
FROM DUAL;

-- ============================================================
-- 5. DESIGN NOTES ON SET NULL AND ON UPDATE CASCADE
-- ============================================================
-- * ON DELETE SET NULL is intentionally not used in SolarPay because
--   all five foreign key columns are mandatory (NOT NULL) business keys.
-- * Oracle does not support ON UPDATE CASCADE; surrogate primary keys
--   (customer_id, system_id, installation_id, account_id) are immutable.
-- ============================================================
-- END OF SCRIPT
-- ============================================================
