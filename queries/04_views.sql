-- ============================================================
-- File: 04_views.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Queries all three SolarPay views and verifies
--              that the WITH READ ONLY view blocks DML writes.
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- 2. Query Reporting View: VW_CUSTOMER_INSTALLATIONS
SELECT
    customer_id,
    first_name,
    last_name,
    system_code,
    installation_status,
    account_number,
    current_balance,
    account_status
FROM vw_customer_installations
ORDER BY customer_id
FETCH FIRST 15 ROWS ONLY;

-- 3. Query Summary View: VW_SYSTEM_CONSUMPTION_SUMMARY
SELECT
    system_id,
    system_code,
    total_records,
    measured_records,
    ROUND(total_consumption_wh, 2) AS total_consumption_wh,
    ROUND(average_consumption_wh, 2) AS average_consumption_wh
FROM vw_system_consumption_summary
ORDER BY total_consumption_wh DESC
FETCH FIRST 15 ROWS ONLY;

-- 4. Query Protected View: VW_ACTIVE_PREPAID_ACCOUNTS
SELECT
    account_id,
    installation_id,
    account_number,
    current_balance,
    account_status,
    activation_date
FROM vw_active_prepaid_accounts
ORDER BY account_id
FETCH FIRST 15 ROWS ONLY;

-- 5. Negative Test on Protected View (Expected: ORA-42399)
-- Verifies WITH READ ONLY prevents INSERT/UPDATE operations.
UPDATE vw_active_prepaid_accounts
SET current_balance = 9999.99
WHERE account_id = 1;

INSERT INTO vw_active_prepaid_accounts (
    account_id, installation_id, account_number,
    current_balance, account_status, activation_date
)
VALUES (
    9999, 9999, 'SP-99999', 100.00, 'ACTIVE', DATE '2025-12-01'
);

-- ============================================================
-- END OF SCRIPT
-- ============================================================
