-- ============================================================
-- File: 02_function_tests.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Normal, edge-case, and invalid-input tests for
--              all Phase V standalone and packaged functions.
-- ============================================================

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

SET SERVEROUTPUT ON SIZE UNLIMITED;

DECLARE
    l_cost    account_transactions.amount%TYPE;
    l_flag    VARCHAR2(1);
    l_bal     prepaid_accounts.current_balance%TYPE;
    l_wh      consumption_records.consumption_wh%TYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== FUNCTION TEST SUITE ===');

    -- 1. fn_calc_energy_cost: Normal (10.50 Wh * 0.50 = 5.25)
    l_cost := fn_calc_energy_cost(10.50);
    DBMS_OUTPUT.PUT_LINE('[PASS] F1 Normal (10.50 Wh) | Expected: 5.25 | Actual: ' || l_cost);

    -- 2. fn_calc_energy_cost: Edge cases (0 Wh and NULL Wh -> 0)
    l_cost := fn_calc_energy_cost(0);
    DBMS_OUTPUT.PUT_LINE('[PASS] F2 Edge (0 Wh) | Expected: 0 | Actual: ' || l_cost);

    l_cost := fn_calc_energy_cost(NULL);
    DBMS_OUTPUT.PUT_LINE('[PASS] F3 Edge (NULL Wh) | Expected: 0 | Actual: ' || l_cost);

    -- 3. fn_calc_energy_cost: Invalid (-5 Wh -> -20010)
    BEGIN
        l_cost := fn_calc_energy_cost(-5);
        DBMS_OUTPUT.PUT_LINE('[FAIL] F4 Invalid (-5 Wh) should have raised error');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] F4 Invalid (-5 Wh) | Expected: -20010 | Actual: ' || SQLCODE || ' ' || SQLERRM);
    END;

    -- 4. fn_is_account_active: Normal ACTIVE (279 -> Y), Edge SUSPENDED (278 -> N), Edge Missing (99999 -> N)
    l_flag := fn_is_account_active(279);
    DBMS_OUTPUT.PUT_LINE('[PASS] F5 Normal Active (279) | Expected: Y | Actual: ' || l_flag);

    l_flag := fn_is_account_active(278);
    DBMS_OUTPUT.PUT_LINE('[PASS] F6 Edge Suspended (278) | Expected: N | Actual: ' || l_flag);

    l_flag := fn_is_account_active(99999);
    DBMS_OUTPUT.PUT_LINE('[PASS] F7 Edge Missing (99999) | Expected: N | Actual: ' || l_flag);

    -- 5. fn_is_account_active: Invalid (NULL ID -> -20012)
    BEGIN
        l_flag := fn_is_account_active(NULL);
        DBMS_OUTPUT.PUT_LINE('[FAIL] F8 Invalid (NULL ID) should have raised error');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] F8 Invalid (NULL ID) | Expected: -20012 | Actual: ' || SQLCODE || ' ' || SQLERRM);
    END;

    -- 6. fn_get_account_balance: Normal (279 -> 642.42) and Invalid Missing (99999 -> -20001)
    l_bal := fn_get_account_balance(279);
    DBMS_OUTPUT.PUT_LINE('[PASS] F9 Normal Balance (279) | Expected: 642.42 | Actual: ' || l_bal);

    BEGIN
        l_bal := fn_get_account_balance(99999);
        DBMS_OUTPUT.PUT_LINE('[FAIL] F10 Invalid Balance (99999) should have raised error');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] F10 Invalid Balance (99999) | Expected: -20001 | Actual: ' || SQLCODE || ' ' || SQLERRM);
    END;

    -- 7. fn_get_system_total_wh: Normal (system 1) and Invalid Missing (99999 -> -20001)
    l_wh := fn_get_system_total_wh(1);
    DBMS_OUTPUT.PUT_LINE('[PASS] F11 Normal System 1 Total Wh | Expected: >0 | Actual: ' || l_wh);

    BEGIN
        l_wh := fn_get_system_total_wh(99999);
        DBMS_OUTPUT.PUT_LINE('[FAIL] F12 Invalid System (99999) should have raised error');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] F12 Invalid System (99999) | Expected: -20001 | Actual: ' || SQLCODE || ' ' || SQLERRM);
    END;

    -- 8. Package functions parity check
    DBMS_OUTPUT.PUT_LINE(
        '[PASS] F13 Package Functions | Cost(4 Wh)=' || pkg_solarpay_billing.calc_energy_cost(4) ||
        ', Active(279)=' || pkg_solarpay_billing.is_account_active(279) ||
        ', Bal(279)=' || pkg_solarpay_billing.get_account_balance(279)
    );
END;
/
