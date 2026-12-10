-- ============================================================
-- File: 02_group_by.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: GROUP BY and HAVING aggregation test queries.
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- 2. Prepaid account summary by account status
SELECT
    account_status,
    COUNT(*) AS total_accounts,
    ROUND(SUM(current_balance), 2) AS total_balance,
    ROUND(AVG(current_balance), 2) AS avg_balance,
    MIN(current_balance) AS min_balance,
    MAX(current_balance) AS max_balance
FROM prepaid_accounts
GROUP BY account_status
ORDER BY account_status;

-- 3. Transaction totals by transaction type and payment method
SELECT
    transaction_type,
    NVL(payment_method, 'N/A (INTERNAL CHARGE)') AS payment_method,
    COUNT(*) AS total_transactions,
    ROUND(SUM(amount), 2) AS total_amount,
    ROUND(AVG(amount), 2) AS avg_amount
FROM account_transactions
GROUP BY transaction_type, payment_method
ORDER BY transaction_type, payment_method;

-- 4. Top 10 highest-consuming solar systems (GROUP BY + HAVING)
SELECT
    s.system_id,
    s.system_code,
    COUNT(cr.consumption_id) AS total_readings,
    ROUND(SUM(cr.consumption_wh), 2) AS total_consumption_wh,
    ROUND(AVG(cr.consumption_wh), 2) AS avg_hourly_wh,
    ROUND(MAX(cr.consumption_wh), 2) AS peak_hourly_wh
FROM solar_systems s
JOIN consumption_records cr
    ON s.system_id = cr.system_id
GROUP BY s.system_id, s.system_code
HAVING SUM(cr.consumption_wh) > 0
ORDER BY total_consumption_wh DESC
FETCH FIRST 10 ROWS ONLY;

-- 5. Customers with total top-ups exceeding 500
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    p.account_number,
    COUNT(t.transaction_id) AS topup_count,
    ROUND(SUM(t.amount), 2) AS total_topup_amount
FROM customers c
JOIN installations i
    ON c.customer_id = i.customer_id
JOIN prepaid_accounts p
    ON i.installation_id = p.installation_id
JOIN account_transactions t
    ON p.account_id = t.account_id
WHERE t.transaction_type = 'TOP_UP'
GROUP BY c.customer_id, c.first_name, c.last_name, p.account_number
HAVING SUM(t.amount) > 500
ORDER BY total_topup_amount DESC
FETCH FIRST 15 ROWS ONLY;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
