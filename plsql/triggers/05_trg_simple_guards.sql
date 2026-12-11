-- ============================================================
-- File: 05_trg_simple_guards.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Four simple row-level guard triggers for Phase VI.
--              They block INSERT, UPDATE and DELETE on weekdays
--              and on public holidays, and write every attempt to
--              AUDIT_LOG. Failures never stop the audit row.
-- ============================================================

-- ============================================================
-- 1. CUSTOMERS
-- ============================================================

CREATE OR REPLACE TRIGGER trg_customers_guard
BEFORE INSERT OR UPDATE OR DELETE ON customers
FOR EACH ROW
DECLARE
    l_reason     VARCHAR2(200);
    l_operation  VARCHAR2(10);
    l_key        VARCHAR2(50);
BEGIN
    l_reason := fn_get_block_reason();

    IF INSERTING THEN
        l_operation := 'INSERT';
        l_key := TO_CHAR(:NEW.customer_id);
    ELSIF UPDATING THEN
        l_operation := 'UPDATE';
        l_key := TO_CHAR(:NEW.customer_id);
    ELSE
        l_operation := 'DELETE';
        l_key := TO_CHAR(:OLD.customer_id);
    END IF;

    IF l_reason IS NOT NULL THEN
        prc_deny_action('CUSTOMERS', l_operation, l_key, l_reason);
    ELSE
        prc_log_audit(
            'CUSTOMERS', l_operation, l_key, 'ALLOWED',
            'RULE SATISFIED', 'Change accepted on a weekend.'
        );
    END IF;
END trg_customers_guard;
/

SHOW ERRORS TRIGGER trg_customers_guard;

-- ============================================================
-- 2. INSTALLATIONS
-- ============================================================

CREATE OR REPLACE TRIGGER trg_installations_guard
BEFORE INSERT OR UPDATE OR DELETE ON installations
FOR EACH ROW
DECLARE
    l_reason     VARCHAR2(200);
    l_operation  VARCHAR2(10);
    l_key        VARCHAR2(50);
BEGIN
    l_reason := fn_get_block_reason();

    IF INSERTING THEN
        l_operation := 'INSERT';
        l_key := TO_CHAR(:NEW.installation_id);
    ELSIF UPDATING THEN
        l_operation := 'UPDATE';
        l_key := TO_CHAR(:NEW.installation_id);
    ELSE
        l_operation := 'DELETE';
        l_key := TO_CHAR(:OLD.installation_id);
    END IF;

    IF l_reason IS NOT NULL THEN
        prc_deny_action('INSTALLATIONS', l_operation, l_key, l_reason);
    ELSE
        prc_log_audit(
            'INSTALLATIONS', l_operation, l_key, 'ALLOWED',
            'RULE SATISFIED', 'Change accepted on a weekend.'
        );
    END IF;
END trg_installations_guard;
/

SHOW ERRORS TRIGGER trg_installations_guard;

-- ============================================================
-- 3. PREPAID_ACCOUNTS
-- ============================================================

CREATE OR REPLACE TRIGGER trg_prepaid_accounts_guard
BEFORE INSERT OR UPDATE OR DELETE ON prepaid_accounts
FOR EACH ROW
DECLARE
    l_reason     VARCHAR2(200);
    l_operation  VARCHAR2(10);
    l_key        VARCHAR2(50);
BEGIN
    l_reason := fn_get_block_reason();

    IF INSERTING THEN
        l_operation := 'INSERT';
        l_key := TO_CHAR(:NEW.account_id);
    ELSIF UPDATING THEN
        l_operation := 'UPDATE';
        l_key := TO_CHAR(:NEW.account_id);
    ELSE
        l_operation := 'DELETE';
        l_key := TO_CHAR(:OLD.account_id);
    END IF;

    IF l_reason IS NOT NULL THEN
        prc_deny_action('PREPAID_ACCOUNTS', l_operation, l_key, l_reason);
    ELSE
        prc_log_audit(
            'PREPAID_ACCOUNTS', l_operation, l_key, 'ALLOWED',
            'RULE SATISFIED', 'Change accepted on a weekend.'
        );
    END IF;
END trg_prepaid_accounts_guard;
/

SHOW ERRORS TRIGGER trg_prepaid_accounts_guard;

-- ============================================================
-- 4. ACCOUNT_TRANSACTIONS
-- ============================================================

CREATE OR REPLACE TRIGGER trg_account_transactions_guard
BEFORE INSERT OR UPDATE OR DELETE ON account_transactions
FOR EACH ROW
DECLARE
    l_reason     VARCHAR2(200);
    l_operation  VARCHAR2(10);
    l_key        VARCHAR2(50);
BEGIN
    l_reason := fn_get_block_reason();

    IF INSERTING THEN
        l_operation := 'INSERT';
        l_key := TO_CHAR(:NEW.transaction_id);
    ELSIF UPDATING THEN
        l_operation := 'UPDATE';
        l_key := TO_CHAR(:NEW.transaction_id);
    ELSE
        l_operation := 'DELETE';
        l_key := TO_CHAR(:OLD.transaction_id);
    END IF;

    IF l_reason IS NOT NULL THEN
        prc_deny_action('ACCOUNT_TRANSACTIONS', l_operation, l_key, l_reason);
    ELSE
        prc_log_audit(
            'ACCOUNT_TRANSACTIONS', l_operation, l_key, 'ALLOWED',
            'RULE SATISFIED', 'Change accepted on a weekend.'
        );
    END IF;
END trg_account_transactions_guard;
/

SHOW ERRORS TRIGGER trg_account_transactions_guard;

-- ============================================================
-- 5. VERIFY TRIGGER STATUS
-- ============================================================

SELECT trigger_name, table_name, status, trigger_type
FROM user_triggers
WHERE trigger_name LIKE 'TRG\_%' ESCAPE '\'
ORDER BY trigger_name;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
