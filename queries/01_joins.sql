-- ============================================================
-- File: 01_joins.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Multi-table JOIN test queries across SolarPay tables.
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- 2. Customer installations and prepaid account overview (4-table join)
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.phone_number,
    s.system_code,
    i.installation_date,
    i.installation_status,
    p.account_number,
    p.current_balance,
    p.account_status
FROM customers c
JOIN installations i
    ON c.customer_id = i.customer_id
JOIN solar_systems s
    ON i.system_id = s.system_id
LEFT JOIN prepaid_accounts p
    ON i.installation_id = p.installation_id
ORDER BY c.customer_id
FETCH FIRST 20 ROWS ONLY;

-- 3. Recent account transactions with customer and account details
SELECT
    t.transaction_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    p.account_number,
    t.transaction_type,
    t.amount,
    t.transaction_date,
    t.payment_method,
    t.payment_reference
FROM account_transactions t
JOIN prepaid_accounts p
    ON t.account_id = p.account_id
JOIN installations i
    ON p.installation_id = i.installation_id
JOIN customers c
    ON i.customer_id = c.customer_id
ORDER BY t.transaction_date DESC, t.transaction_id DESC
FETCH FIRST 20 ROWS ONLY;

-- 4. Hourly consumption joined with customer and system information
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    s.system_code,
    cr.hour_index,
    cr.consumption_wh
FROM consumption_records cr
JOIN solar_systems s
    ON cr.system_id = s.system_id
JOIN installations i
    ON s.system_id = i.system_id
JOIN customers c
    ON i.customer_id = c.customer_id
WHERE cr.hour_index <= 5
ORDER BY s.system_id, cr.hour_index
FETCH FIRST 25 ROWS ONLY;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
