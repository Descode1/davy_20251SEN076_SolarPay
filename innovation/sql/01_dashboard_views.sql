-- ============================================================
-- File: 01_dashboard_views.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy (20251SEN076), Group B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Description: Read-only dashboard views used by the Oracle APEX
--              Operations Dashboard (Phase VII innovation).
--              Run as davy_admin in the PDB.
-- ============================================================

-- 1. Operations overview: one row per KPI.
CREATE OR REPLACE VIEW vw_ops_overview AS
SELECT 'Total customers'                AS metric_name,
       TO_CHAR(COUNT(*))                AS metric_value,
       'customers'                      AS unit,
       1                                AS display_order
FROM   customers
UNION ALL
SELECT 'Registered installations',
       TO_CHAR(COUNT(*)),
       'installations',
       2
FROM   installations
UNION ALL
SELECT 'Active prepaid accounts',
       TO_CHAR(COUNT(*)),
       'accounts',
       3
FROM   prepaid_accounts
WHERE  account_status = 'ACTIVE'
UNION ALL
SELECT 'Suspended accounts',
       TO_CHAR(COUNT(*)),
       'accounts',
       4
FROM   prepaid_accounts
WHERE  account_status = 'SUSPENDED'
UNION ALL
SELECT 'Closed accounts',
       TO_CHAR(COUNT(*)),
       'accounts',
       5
FROM   prepaid_accounts
WHERE  account_status = 'CLOSED'
UNION ALL
SELECT 'Total prepaid balance',
       TO_CHAR(SUM(current_balance), 'FM999,999,990.00'),
       'RWF',
       6
FROM   prepaid_accounts
UNION ALL
SELECT 'Total top-ups recorded',
       TO_CHAR(SUM(amount), 'FM999,999,990.00'),
       'RWF',
       7
FROM   account_transactions
WHERE  transaction_type = 'TOP_UP'
UNION ALL
SELECT 'Total energy charges',
       TO_CHAR(SUM(amount), 'FM999,999,990.00'),
       'RWF',
       8
FROM   account_transactions
WHERE  transaction_type = 'ENERGY_CHARGE'
UNION ALL
SELECT 'Metered consumption',
       TO_CHAR(SUM(consumption_wh), 'FM999,999,990.00'),
       'Wh',
       9
FROM   consumption_records
UNION ALL
SELECT 'Accounts with zero balance',
       TO_CHAR(COUNT(*)),
       'accounts',
       10
FROM   prepaid_accounts
WHERE  current_balance = 0;

-- 2. Alerts: accounts that need operator action.
CREATE OR REPLACE VIEW vw_account_alerts AS
SELECT p.account_number,
       c.first_name || ' ' || c.last_name           AS customer_name,
       c.phone_number,
       p.current_balance,
       p.account_status,
       CASE
         WHEN p.account_status = 'SUSPENDED'         THEN 'CRITICAL'
         WHEN p.current_balance = 0                  THEN 'CRITICAL'
         WHEN p.current_balance < 500                THEN 'HIGH'
         WHEN p.current_balance < 1000               THEN 'WATCH'
         ELSE                                             'OK'
       END                                           AS alert_level,
       i.installation_address
FROM   prepaid_accounts p
JOIN   installations i   ON i.installation_id = p.installation_id
JOIN   customers c       ON c.customer_id     = i.customer_id
WHERE  p.account_status <> 'CLOSED'
  AND (p.account_status = 'SUSPENDED'
       OR p.current_balance < 1000);

-- 3. Recharge audit: latest account transactions with customer names.
CREATE OR REPLACE VIEW vw_recent_transactions AS
SELECT t.transaction_id,
       p.account_number,
       c.first_name || ' ' || c.last_name AS customer_name,
       t.transaction_type,
       t.amount,
       t.transaction_date,
       t.payment_method,
       t.payment_reference
FROM   account_transactions t
JOIN   prepaid_accounts p ON p.account_id = t.account_id
JOIN   installations i    ON i.installation_id = p.installation_id
JOIN   customers c        ON c.customer_id = i.customer_id;

-- Verify.
SELECT view_name FROM user_views WHERE view_name LIKE 'VW_%' ORDER BY view_name;
