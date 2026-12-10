-- ============================================================
-- File: 03_subqueries.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Subquery test queries (scalar, IN, EXISTS,
--              and correlated subqueries).
-- ============================================================

-- 1. CONFIRM CURRENT PDB
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

-- 2. Scalar subquery: Active prepaid accounts with above-average balance
SELECT
    account_id,
    account_number,
    current_balance,
    account_status
FROM prepaid_accounts
WHERE account_status = 'ACTIVE'
  AND current_balance > (
      SELECT AVG(current_balance)
      FROM prepaid_accounts
      WHERE account_status = 'ACTIVE'
  )
ORDER BY current_balance DESC
FETCH FIRST 15 ROWS ONLY;

-- 3. Correlated subquery: Systems whose average consumption exceeds the global average
SELECT
    s.system_id,
    s.system_code,
    ROUND((
        SELECT AVG(cr.consumption_wh)
        FROM consumption_records cr
        WHERE cr.system_id = s.system_id
    ), 2) AS system_avg_wh
FROM solar_systems s
WHERE (
    SELECT AVG(cr.consumption_wh)
    FROM consumption_records cr
    WHERE cr.system_id = s.system_id
) > (
    SELECT AVG(consumption_wh)
    FROM consumption_records
)
ORDER BY system_avg_wh DESC
FETCH FIRST 15 ROWS ONLY;

-- 4. IN subquery: Customers whose prepaid account is SUSPENDED or CLOSED
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.phone_number
FROM customers c
WHERE c.customer_id IN (
    SELECT i.customer_id
    FROM installations i
    JOIN prepaid_accounts p
        ON i.installation_id = p.installation_id
    WHERE p.account_status IN ('SUSPENDED', 'CLOSED')
)
ORDER BY c.customer_id
FETCH FIRST 20 ROWS ONLY;

-- 5. EXISTS subquery: Customers who have made at least one MOBILE_MONEY top-up
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.phone_number
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM installations i
    JOIN prepaid_accounts p
        ON i.installation_id = p.installation_id
    JOIN account_transactions t
        ON p.account_id = t.account_id
    WHERE i.customer_id = c.customer_id
      AND t.transaction_type = 'TOP_UP'
      AND t.payment_method = 'MOBILE_MONEY'
)
ORDER BY c.customer_id
FETCH FIRST 20 ROWS ONLY;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
