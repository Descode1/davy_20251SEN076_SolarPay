
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- ============================================================
-- Run as SYSDBA or an authorized administrator.

ALTER SESSION SET CONTAINER = b_20251sen076_davy_sp_db;

GRANT DBA TO davy_admin;

-- Verify administrator account
SELECT username, account_status
FROM dba_users
WHERE username = 'DAVY_ADMIN';

-- Verify assigned roles
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee = 'DAVY_ADMIN'
ORDER BY granted_role;
