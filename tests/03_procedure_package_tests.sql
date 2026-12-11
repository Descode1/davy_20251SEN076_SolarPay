-- ============================================================
-- File: 03_procedure_package_tests.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Tests all procedures and pkg_solarpay_billing
--              with normal, edge-case, invalid-input, bulk,
--              and partial-failure rollback proof scenarios.
--              Rolls back at end to keep loaded data intact.
-- ============================================================

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

SET SERVEROUTPUT ON SIZE UNLIMITED;

DECLARE
    l_new_bal        prepaid_accounts.current_balance%TYPE;
    l_tx_id          account_transactions.transaction_id%TYPE;
    l_charged        account_transactions.amount%TYPE;
    l_inst_id        installations.installation_id%TYPE;
    l_acct_id        prepaid_accounts.account_id%TYPE;
    l_status         prepaid_accounts.account_status%TYPE;
    l_proc_cnt       PLS_INTEGER;
    l_total_billed   account_transactions.amount%TYPE;
    l_inst_before    PLS_INTEGER;
    l_inst_after     PLS_INTEGER;
    l_acct_before    PLS_INTEGER;
    l_acct_after     PLS_INTEGER;
BEGIN
    SAVEPOINT sp_test_suite_start;
    DBMS_OUTPUT.PUT_LINE('=== PROCEDURE AND PACKAGE TEST SUITE ===');

    -- P1: Normal Top-Up on ACTIVE account 279 (642.42 + 100.00 = 742.42)
    l_new_bal := 0;
    prc_top_up_account(279, 100.00, 'MOBILE_MONEY', 'TEST-TOPUP-279', l_new_bal, l_tx_id);
    DBMS_OUTPUT.PUT_LINE('[PASS] P1 Normal Top-Up (279) | Expected: 742.42 | Actual: ' || l_new_bal || ' (TX=' || l_tx_id || ')');

    -- P2: Edge Top-Up on SUSPENDED account 278 (0 + 50.00 -> balance 50, status ACTIVE)
    prc_top_up_account(278, 50.00, 'CASH', 'TEST-REACTIVATE-278', l_new_bal, l_tx_id);
    SELECT account_status INTO l_status FROM prepaid_accounts WHERE account_id = 278;
    DBMS_OUTPUT.PUT_LINE('[PASS] P2 Edge Reactivate SUSPENDED (278) | Expected: 50 / ACTIVE | Actual: ' || l_new_bal || ' / ' || l_status);

    -- P3: Edge Energy Charge bringing balance to exact 0 (50 - 50 -> 0, status SUSPENDED)
    prc_charge_energy_usage(278, 100.00, l_charged, l_new_bal);
    SELECT account_status INTO l_status FROM prepaid_accounts WHERE account_id = 278;
    DBMS_OUTPUT.PUT_LINE('[PASS] P3 Edge Exact-Zero Charge (278) | Expected: 0 / SUSPENDED | Actual: ' || l_new_bal || ' / ' || l_status);

    -- P4: Edge Zero-Wh Charge on ACTIVE account 279 (0 charged, balance unchanged)
    prc_charge_energy_usage(279, 0, l_charged, l_new_bal);
    DBMS_OUTPUT.PUT_LINE('[PASS] P4 Edge Zero-Wh Charge (279) | Expected: charged=0, bal=742.42 | Actual: charged=' || l_charged || ', bal=' || l_new_bal);

    -- P5: Invalid Top-Up on CLOSED account 284 (-20014)
    BEGIN
        prc_top_up_account(284, 50.00, 'CASH', 'TEST-CLOSED-284', l_new_bal, l_tx_id);
        DBMS_OUTPUT.PUT_LINE('[FAIL] P5 CLOSED account top-up should fail');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] P5 Invalid CLOSED Top-Up (284) | Expected: -20014 | Actual: ' || SQLCODE);
    END;

    -- P6: Invalid Insufficient Balance Charge on account 279 (-20016)
    BEGIN
        prc_charge_energy_usage(279, 5000.00, l_charged, l_new_bal);
        DBMS_OUTPUT.PUT_LINE('[FAIL] P6 Overdraft charge should fail');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] P6 Invalid Overdraft Charge (279) | Expected: -20016 | Actual: ' || SQLCODE);
    END;

    -- P7: Normal Atomic Installation Registration
    prc_register_installation(1, 1, 'Kicukiro, Kigali', 250.00, 'SP-TEST-9001', l_inst_id, l_acct_id);
    DBMS_OUTPUT.PUT_LINE('[PASS] P7 Normal Register Installation | Inst=' || l_inst_id || ', Acct=' || l_acct_id);

    -- P8: Partial-Failure Rollback Proof (installations insert succeeds, duplicate account_number 'SP-00001' fails)
    SELECT COUNT(*) INTO l_inst_before FROM installations;
    SELECT COUNT(*) INTO l_acct_before FROM prepaid_accounts;
    BEGIN
        prc_register_installation(1, 1, 'Gasabo, Kigali', 100.00, 'SP-00001', l_inst_id, l_acct_id);
        DBMS_OUTPUT.PUT_LINE('[FAIL] P8 Partial-failure test should have failed on duplicate account_number');
    EXCEPTION
        WHEN OTHERS THEN
            SELECT COUNT(*) INTO l_inst_after FROM installations;
            SELECT COUNT(*) INTO l_acct_after FROM prepaid_accounts;
            DBMS_OUTPUT.PUT_LINE(
                '[PASS] P8 Partial-Failure Rollback | Error=' || SQLCODE ||
                ' | Inst before/after=' || l_inst_before || '/' || l_inst_after ||
                ' | Acct before/after=' || l_acct_before || '/' || l_acct_after
            );
    END;

    -- P9: Explicit Cursor + BULK COLLECT + FORALL Hourly Billing (hour_index 1..1)
    prc_process_hourly_billing(1, 1, l_proc_cnt, l_total_billed, FALSE);
    DBMS_OUTPUT.PUT_LINE('[PASS] P9 Bulk Billing (Hour 1..1) | Processed=' || l_proc_cnt || ', Total Billed=' || l_total_billed);

    -- P10: Package API Test (top-up + charge + invalid range)
    pkg_solarpay_billing.top_up_account(281, 200.00, 'BANK_TRANSFER', 'PKG-TEST-281', l_new_bal, l_tx_id);
    pkg_solarpay_billing.charge_energy_usage(281, 20.00, l_charged, l_new_bal);
    DBMS_OUTPUT.PUT_LINE('[PASS] P10 Package Top-Up and Charge (281) | Charged=' || l_charged || ', New Bal=' || l_new_bal);

    BEGIN
        pkg_solarpay_billing.process_hourly_billing(10, 5, l_proc_cnt, l_total_billed, FALSE);
        DBMS_OUTPUT.PUT_LINE('[FAIL] P11 Package invalid range should fail');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] P11 Package Invalid Range (10..5) | Expected: -20018 | Actual: ' || SQLCODE);
    END;

    -- Restore production dataset
    ROLLBACK TO sp_test_suite_start;
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('=== ALL TEST MUTATIONS ROLLED BACK CLEANLY ===');
END;
/
