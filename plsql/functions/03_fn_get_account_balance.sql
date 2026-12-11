-- ============================================================
-- File: 03_fn_get_account_balance.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Lookup function returning the current balance
--              of a prepaid account.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_get_account_balance (
    p_account_id IN prepaid_accounts.account_id%TYPE
) RETURN prepaid_accounts.current_balance%TYPE
IS
    l_balance prepaid_accounts.current_balance%TYPE;
    e_null_id EXCEPTION;
BEGIN
    IF p_account_id IS NULL THEN
        RAISE e_null_id;
    END IF;

    SELECT current_balance
    INTO l_balance
    FROM prepaid_accounts
    WHERE account_id = p_account_id;

    RETURN l_balance;

EXCEPTION
    WHEN e_null_id THEN
        RAISE_APPLICATION_ERROR(
            -20012,
            'Account ID cannot be NULL when looking up balance.'
        );
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Prepaid account ID ' || p_account_id || ' was not found.'
        );
    WHEN TOO_MANY_ROWS THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Multiple accounts matched ID ' || p_account_id || '.'
        );
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(
            -20099,
            'Error retrieving account balance: ' || SQLERRM
        );
END fn_get_account_balance;
/

SHOW ERRORS FUNCTION fn_get_account_balance;
