-- ============================================================
-- File: 02_running_account_balance.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Window-function running balance calculation per
--              prepaid account over chronological transactions.
-- Business Question:
--   How does each prepaid account's net credit balance evolve
--   across every TOP_UP and ENERGY_CHARGE transaction?
-- Business Decision:
--   Enables auditable customer billing statements and verifies
--   that cumulative transactions match stored account balances.
-- ============================================================

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

SELECT
    t.account_id,
    p.account_number,
    t.transaction_id,
    t.transaction_date,
    t.transaction_type,
    CASE
        WHEN t.transaction_type = 'TOP_UP' THEN t.amount
        ELSE -t.amount
    END AS signed_amount,
    SUM(
        CASE
            WHEN t.transaction_type = 'TOP_UP' THEN t.amount
            ELSE -t.amount
        END
    ) OVER (
        PARTITION BY t.account_id
        ORDER BY t.transaction_date, t.transaction_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_net_balance
FROM account_transactions t
JOIN prepaid_accounts p
    ON t.account_id = p.account_id
WHERE t.account_id IN (1, 2)
ORDER BY t.account_id, t.transaction_date, t.transaction_id
FETCH FIRST 20 ROWS ONLY;
