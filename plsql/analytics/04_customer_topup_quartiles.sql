-- ============================================================
-- File: 04_customer_topup_quartiles.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Window-function segmentation of customers into
--              top-up spending quartiles and percentile ranks.
-- Business Question:
--   How do customers segment into spending tiers based on total
--   TOP_UP payments?
-- Business Decision:
--   Marketing offers loyalty credit bonuses to Tier 1 customers
--   and smaller flexible recharge bundles to Tier 4 customers.
-- ============================================================

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    COUNT(t.transaction_id) AS topup_count,
    ROUND(SUM(t.amount), 2) AS total_topup_amount,
    NTILE(4) OVER (ORDER BY SUM(t.amount) DESC) AS spending_quartile,
    ROUND(PERCENT_RANK() OVER (ORDER BY SUM(t.amount)), 4) AS spending_percentile
FROM customers c
JOIN installations i
    ON c.customer_id = i.customer_id
JOIN prepaid_accounts p
    ON i.installation_id = p.installation_id
JOIN account_transactions t
    ON p.account_id = t.account_id
WHERE t.transaction_type = 'TOP_UP'
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_topup_amount DESC
FETCH FIRST 20 ROWS ONLY;
