-- ============================================================
-- File: 02_fn_is_account_active.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Validation function returning 'Y' if a prepaid
--              account exists and is ACTIVE, otherwise 'N'.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_is_account_active (
    p_account_id IN prepaid_accounts.account_id%TYPE
) RETURN VARCHAR2
IS
    c_status_active CONSTANT prepaid_accounts.account_status%TYPE := 'ACTIVE';
    c_yes           CONSTANT VARCHAR2(1) := 'Y';
    c_no            CONSTANT VARCHAR2(1) := 'N';

    l_status        prepaid_accounts.account_status%TYPE;
    e_null_id       EXCEPTION;
BEGIN
    IF p_account_id IS NULL THEN
        RAISE e_null_id;
    END IF;

    SELECT account_status
    INTO l_status
    FROM prepaid_accounts
    WHERE account_id = p_account_id;

    IF l_status = c_status_active THEN
        RETURN c_yes;
    ELSE
        RETURN c_no;
    END IF;

EXCEPTION
    WHEN e_null_id THEN
        RAISE_APPLICATION_ERROR(
            -20012,
            'Account ID cannot be NULL when checking account status.'
        );
    WHEN NO_DATA_FOUND THEN
        RETURN c_no;
    WHEN TOO_MANY_ROWS THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Data integrity error: multiple prepaid accounts found for ID ' || p_account_id || '.'
        );
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(
            -20099,
            'Error validating account status: ' || SQLERRM
        );
END fn_is_account_active;
/

SHOW ERRORS FUNCTION fn_is_account_active;
