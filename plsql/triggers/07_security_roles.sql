-- ============================================================
-- File: 07_security_roles.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Phase VI access control. Creates three roles
--              (application, read-only, auditor), three matching
--              demo users, a login profile, and gives only the
--              object privileges each role needs. There is no
--              "ANY" privilege and no DELETE for the application
--              role. Run as SYS in the PDB.
-- ============================================================

ALTER SESSION SET CONTAINER = b_20251sen076_davy_sp_db;
ALTER SESSION SET CURRENT_SCHEMA = davy_admin;

-- ============================================================
-- 1. LOGIN PROFILE
--    Limits brute-force logins. The demo password below is a
--    teaching value, not a production secret.
-- ============================================================

DECLARE
    l_count PLS_INTEGER;
BEGIN
    SELECT COUNT(*) INTO l_count FROM dba_profiles WHERE profile = 'SP_APP_PROFILE';

    IF l_count = 0 THEN
        EXECUTE IMMEDIATE
            'CREATE PROFILE sp_app_profile LIMIT ' ||
            'FAILED_LOGIN_ATTEMPTS 5 ' ||
            'PASSWORD_LOCK_TIME 1 ' ||
            'IDLE_TIME 30';
    END IF;
END;
/

-- ============================================================
-- 2. ROLES
--    sp_app_role      : application work, no DELETE, no DDL
--    sp_readonly_role : SELECT on business tables only
--    sp_auditor_role  : SELECT on AUDIT_LOG only
-- ============================================================

DECLARE
    PROCEDURE create_role_if_missing (p_role IN VARCHAR2) IS
        l_count PLS_INTEGER;
    BEGIN
        SELECT COUNT(*) INTO l_count FROM dba_roles WHERE role = p_role;

        IF l_count = 0 THEN
            EXECUTE IMMEDIATE 'CREATE ROLE ' || p_role;
        END IF;
    END;
BEGIN
    create_role_if_missing('SP_APP_ROLE');
    create_role_if_missing('SP_READONLY_ROLE');
    create_role_if_missing('SP_AUDITOR_ROLE');
END;
/

-- ============================================================
-- 3. USERS
-- ============================================================

DECLARE
    PROCEDURE create_user_if_missing (
        p_user     IN VARCHAR2,
        p_password IN VARCHAR2
    ) IS
        l_count PLS_INTEGER;
    BEGIN
        SELECT COUNT(*) INTO l_count FROM dba_users WHERE username = p_user;

        IF l_count = 0 THEN
            EXECUTE IMMEDIATE
                'CREATE USER ' || p_user ||
                ' IDENTIFIED BY "' || p_password || '"' ||
                ' DEFAULT TABLESPACE SP_DATA' ||
                ' QUOTA 0 ON SP_DATA' ||
                ' PROFILE sp_app_profile';
        END IF;
    END;
BEGIN
    create_user_if_missing('SP_APP_USER',  'SolarPay#2026');
    create_user_if_missing('SP_READONLY',  'SolarPay#2026');
    create_user_if_missing('SP_AUDITOR',   'SolarPay#2026');
END;
/

-- ============================================================
-- 4. OBJECT PRIVILEGES
--    Only the objects each role needs. No SELECT ANY TABLE,
--    no INSERT ANY TABLE, no DELETE anywhere.
-- ============================================================

-- Application role: read and change business rows, run the API.
GRANT SELECT, INSERT, UPDATE ON davy_admin.customers            TO sp_app_role;
GRANT SELECT, INSERT, UPDATE ON davy_admin.solar_systems        TO sp_app_role;
GRANT SELECT, INSERT, UPDATE ON davy_admin.installations        TO sp_app_role;
GRANT SELECT, INSERT, UPDATE ON davy_admin.prepaid_accounts     TO sp_app_role;
GRANT SELECT, INSERT, UPDATE ON davy_admin.account_transactions TO sp_app_role;
GRANT SELECT, INSERT, UPDATE ON davy_admin.consumption_records  TO sp_app_role;

GRANT SELECT ON davy_admin.holidays                            TO sp_app_role;
GRANT SELECT ON davy_admin.audit_log                           TO sp_app_role;

GRANT EXECUTE ON davy_admin.pkg_solarpay_billing               TO sp_app_role;
GRANT EXECUTE ON davy_admin.prc_search_customers               TO sp_app_role;

-- Read-only role: reports and data analysis.
GRANT SELECT ON davy_admin.customers            TO sp_readonly_role;
GRANT SELECT ON davy_admin.solar_systems        TO sp_readonly_role;
GRANT SELECT ON davy_admin.installations        TO sp_readonly_role;
GRANT SELECT ON davy_admin.prepaid_accounts     TO sp_readonly_role;
GRANT SELECT ON davy_admin.account_transactions TO sp_readonly_role;
GRANT SELECT ON davy_admin.consumption_records  TO sp_readonly_role;
GRANT SELECT ON davy_admin.holidays             TO sp_readonly_role;

-- Auditor role: the audit trail and nothing else.
GRANT SELECT ON davy_admin.audit_log            TO sp_auditor_role;

-- ============================================================
-- 5. ROLE ASSIGNMENT
--    CREATE SESSION comes with the role, so a role alone is
--    enough to log in; the user still cannot create objects
--    because the quota is 0.
-- ============================================================

GRANT CREATE SESSION TO sp_app_role;
GRANT CREATE SESSION TO sp_readonly_role;
GRANT CREATE SESSION TO sp_auditor_role;

GRANT sp_app_role      TO sp_app_user;
GRANT sp_readonly_role TO sp_readonly;
GRANT sp_auditor_role  TO sp_auditor;

-- Default roles: only the assigned role is active at login.
ALTER USER sp_app_user DEFAULT ROLE sp_app_role;
ALTER USER sp_readonly DEFAULT ROLE sp_readonly_role;
ALTER USER sp_auditor  DEFAULT ROLE sp_auditor_role;

-- ============================================================
-- 6. VERIFY
-- ============================================================

SELECT username, account_status, default_tablespace, profile
FROM dba_users
WHERE username IN ('SP_APP_USER', 'SP_READONLY', 'SP_AUDITOR')
ORDER BY username;

SELECT grantee, granted_role, default_role
FROM dba_role_privs
WHERE grantee IN ('SP_APP_USER', 'SP_READONLY', 'SP_AUDITOR')
ORDER BY grantee;

SELECT grantee, owner, table_name, privilege
FROM dba_tab_privs
WHERE grantee IN ('SP_APP_ROLE', 'SP_READONLY_ROLE', 'SP_AUDITOR_ROLE')
ORDER BY grantee, table_name, privilege;

-- The application role must not hold a system privilege.
SELECT grantee, privilege
FROM dba_sys_privs
WHERE grantee IN ('SP_APP_ROLE', 'SP_READONLY_ROLE', 'SP_AUDITOR_ROLE');

-- The application role must not hold DELETE on any table.
SELECT table_name, privilege
FROM dba_tab_privs
WHERE grantee = 'SP_APP_ROLE'
  AND privilege = 'DELETE';

-- ============================================================
-- END OF SCRIPT
-- ============================================================
