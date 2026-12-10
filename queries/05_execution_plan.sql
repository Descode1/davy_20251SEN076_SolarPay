-- ============================================================
-- File: 05_execution_plan.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Compares the execution plan for a transaction
--              lookup query BEFORE and AFTER creating the
--              composite index idx_account_transactions_account_date.
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- 2. Gather table statistics so optimizer costs reflect actual rows
BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(
        ownname => USER,
        tabname => 'ACCOUNT_TRANSACTIONS'
    );
END;
/

-- 3. BEFORE INDEX: Temporarily drop the composite index and explain plan
DROP INDEX idx_account_transactions_account_date;

EXPLAIN PLAN FOR
SELECT
    transaction_id,
    transaction_type,
    amount,
    transaction_date
FROM account_transactions
WHERE account_id = 42
  AND transaction_date >= DATE '2025-06-01'
ORDER BY transaction_date;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- 4. AFTER INDEX: Recreate the composite index in SP_IDX and explain plan
CREATE INDEX idx_account_transactions_account_date
ON account_transactions(account_id, transaction_date)
TABLESPACE SP_IDX;

EXPLAIN PLAN FOR
SELECT
    transaction_id,
    transaction_type,
    amount,
    transaction_date
FROM account_transactions
WHERE account_id = 42
  AND transaction_date >= DATE '2025-06-01'
ORDER BY transaction_date;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- 5. Verify index status and tablespace
SELECT
    index_name,
    table_name,
    uniqueness,
    tablespace_name,
    status
FROM user_indexes
WHERE index_name = 'IDX_ACCOUNT_TRANSACTIONS_ACCOUNT_DATE';

-- ============================================================
-- END OF SCRIPT
-- ============================================================
