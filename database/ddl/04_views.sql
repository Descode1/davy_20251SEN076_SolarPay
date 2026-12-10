
-- ============================================================
-- File: 04_views.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Creates reporting, summary and protected views.
-- ============================================================

-- 1. Reporting view:
-- Combines customer, installation, solar system and account data.
CREATE OR REPLACE VIEW vw_customer_installations AS
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.phone_number,
    i.installation_id,
    i.installation_date,
    i.installation_address,
    i.installation_status,
    s.system_id,
    s.system_code,
    s.system_type,
    s.capacity_wh,
    s.system_status,
    p.account_id,
    p.account_number,
    p.current_balance,
    p.account_status
FROM customers c
JOIN installations i
    ON c.customer_id = i.customer_id
JOIN solar_systems s
    ON i.system_id = s.system_id
LEFT JOIN prepaid_accounts p
    ON i.installation_id = p.installation_id;

-- 2. Summary view:
-- Summarizes hourly consumption for each solar system.
CREATE OR REPLACE VIEW vw_system_consumption_summary AS
SELECT
    s.system_id,
    s.system_code,
    COUNT(cr.consumption_id) AS total_records,
    COUNT(cr.consumption_wh) AS measured_records,
    SUM(cr.consumption_wh) AS total_consumption_wh,
    AVG(cr.consumption_wh) AS average_consumption_wh
FROM solar_systems s
LEFT JOIN consumption_records cr
    ON s.system_id = cr.system_id
GROUP BY
    s.system_id,
    s.system_code;

-- 3. Protected view:
-- Exposes active prepaid accounts for read-only reporting.
CREATE OR REPLACE VIEW vw_active_prepaid_accounts AS
SELECT
    account_id,
    installation_id,
    account_number,
    current_balance,
    account_status,
    activation_date
FROM prepaid_accounts
WHERE account_status = 'ACTIVE'
WITH READ ONLY;

-- Verify the views.
SELECT view_name
FROM user_views
WHERE view_name IN (
    'VW_CUSTOMER_INSTALLATIONS',
    'VW_SYSTEM_CONSUMPTION_SUMMARY',
    'VW_ACTIVE_PREPAID_ACCOUNTS'
)
ORDER BY view_name;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
