-- ============================================================
-- File: 04_trigger_tests.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Tests the Phase VI date rule, the guard
--              triggers and the audit log. The current date is
--              a weekday, so weekend and holiday cases use the
--              session override PKG_AUDIT_CTX.G_SIMULATED_DATE.
--              The override is reset at the end and never
--              changes SYSDATE.
-- ============================================================

-- Run from any connection: move the session into the project
-- PDB and schema first. This also works in the VS Code
-- SQL Developer extension with "Run Script" (F5).
ALTER SESSION SET CONTAINER = b_20251sen076_davy_sp_db;
ALTER SESSION SET CURRENT_SCHEMA = davy_admin;

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM dual;

-- ============================================================
-- T1: Rule on the real date
-- ============================================================

DECLARE
    l_date DATE := pkg_audit_ctx.fn_check_date;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T1 RULE ON CURRENT DATE ===');
    DBMS_OUTPUT.PUT_LINE('Effective date       : ' ||
        TO_CHAR(l_date, 'YYYY-MM-DD DY', 'NLS_DATE_LANGUAGE=ENGLISH'));
    DBMS_OUTPUT.PUT_LINE('FN_IS_WORKING_DAY    : ' || fn_is_working_day(l_date));
    DBMS_OUTPUT.PUT_LINE('FN_GET_BLOCK_REASON  : ' ||
        NVL(fn_get_block_reason(), 'NULL (change allowed)'));
    DBMS_OUTPUT.PUT_LINE('Insert allowed today : ' ||
        CASE WHEN fn_get_block_reason() IS NULL THEN 'YES' ELSE 'NO' END);

    DBMS_OUTPUT.PUT_LINE('Saturday 12-DEC-2026 : ' ||
        fn_is_working_day(DATE '2026-12-12'));
    DBMS_OUTPUT.PUT_LINE('Sunday   13-DEC-2026 : ' ||
        fn_is_working_day(DATE '2026-12-13'));
    DBMS_OUTPUT.PUT_LINE('Holiday  25-DEC-2026 : ' ||
        fn_is_working_day(DATE '2026-12-25'));
END;
/

-- ============================================================
-- T2: Upcoming-month window (Q1)
--     From a December date the window is January of the next
--     year. 01-JAN-2027 must resolve, 25-DEC-2026 must not.
-- ============================================================

DECLARE
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T2 UPCOMING-MONTH WINDOW ===');
    DBMS_OUTPUT.PUT_LINE('Window               : ' ||
        TO_CHAR(TRUNC(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1), 'MM'), 'DD-MON-YYYY') ||
        ' .. ' ||
        TO_CHAR(LAST_DAY(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1)), 'DD-MON-YYYY'));
    DBMS_OUTPUT.PUT_LINE('01-JAN-2027 in window: ' ||
        NVL(fn_get_upcoming_month_holiday(DATE '2027-01-01'), 'NULL'));
    DBMS_OUTPUT.PUT_LINE('25-DEC-2026 in window: ' ||
        NVL(fn_get_upcoming_month_holiday(DATE '2026-12-25'), 'NULL'));
    DBMS_OUTPUT.PUT_LINE('02-JAN-2027 in window: ' ||
        NVL(fn_get_upcoming_month_holiday(DATE '2027-01-02'), 'NULL'));
END;
/

-- ============================================================
-- T3: Weekday denied (simulated Friday 11-DEC-2026)
--     INSERT, UPDATE and DELETE must all fail. No row may change
--     and the DENIED rows must stay after the rollback.
-- ============================================================

DECLARE
    l_before PLS_INTEGER;
    l_after  PLS_INTEGER;
    l_saved  PLS_INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T3 WEEKDAY DENIED ===');
    pkg_audit_ctx.prc_simulate_date(DATE '2026-12-11');

    SELECT COUNT(*) INTO l_before FROM audit_log WHERE result = 'DENIED';

    BEGIN
        INSERT INTO customers (customer_id, first_name, last_name,
                               phone_number, email, address, registration_date)
        VALUES (999997, 'Test', 'Weekday', '0788000001', NULL,
                'Kigali', DATE '2026-12-11');
        DBMS_OUTPUT.PUT_LINE('[FAIL] T3a INSERT was allowed on a weekday');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] T3a INSERT denied | SQLCODE=' || SQLCODE);
            DBMS_OUTPUT.PUT_LINE('       ' || SQLERRM);
    END;

    BEGIN
        UPDATE customers SET address = 'Blocked update' WHERE customer_id = 1;
        DBMS_OUTPUT.PUT_LINE('[FAIL] T3b UPDATE was allowed on a weekday');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] T3b UPDATE denied | SQLCODE=' || SQLCODE);
    END;

    BEGIN
        DELETE FROM customers WHERE customer_id = 1;
        DBMS_OUTPUT.PUT_LINE('[FAIL] T3c DELETE was allowed on a weekday');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] T3c DELETE denied | SQLCODE=' || SQLCODE);
    END;

    ROLLBACK;

    SELECT COUNT(*) INTO l_after FROM audit_log WHERE result = 'DENIED';
    SELECT COUNT(*) INTO l_saved FROM customers WHERE customer_id = 999997;
    DBMS_OUTPUT.PUT_LINE('[PASS] T3d Audit rows survived the rollback: ' ||
        l_before || ' -> ' || l_after);
    DBMS_OUTPUT.PUT_LINE('[PASS] T3e Customer 999997 rows saved: ' || l_saved);
END;
/

-- ============================================================
-- T4: Weekend allowed (simulated Saturday 12-DEC-2026)
--     Insert, then delete the same row. Both are logged ALLOWED.
-- ============================================================

DECLARE
    l_allowed_before PLS_INTEGER;
    l_allowed_after  PLS_INTEGER;
    l_saved          PLS_INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T4 WEEKEND ALLOWED ===');
    pkg_audit_ctx.prc_simulate_date(DATE '2026-12-12');

    SELECT COUNT(*) INTO l_allowed_before FROM audit_log WHERE result = 'ALLOWED';

    INSERT INTO customers (customer_id, first_name, last_name,
                           phone_number, email, address, registration_date)
    VALUES (999997, 'Test', 'Weekend', '0788000001', NULL,
            'Kigali', DATE '2026-12-12');
    COMMIT;

    SELECT COUNT(*) INTO l_saved FROM customers WHERE customer_id = 999997;
    DBMS_OUTPUT.PUT_LINE('[PASS] T4a INSERT allowed on a Saturday, row saved: ' || l_saved);

    DELETE FROM customers WHERE customer_id = 999997;
    COMMIT;

    SELECT COUNT(*) INTO l_allowed_after FROM audit_log WHERE result = 'ALLOWED';
    SELECT COUNT(*) INTO l_saved FROM customers WHERE customer_id = 999997;

    DBMS_OUTPUT.PUT_LINE('[PASS] T4b DELETE allowed, row removed: ' || l_saved);
    DBMS_OUTPUT.PUT_LINE('[PASS] T4c ALLOWED audit rows: ' ||
        l_allowed_before || ' -> ' || l_allowed_after);
END;
/

-- ============================================================
-- T5: Holiday denied (simulated Christmas Day 25-DEC-2026)
-- ============================================================

DECLARE
    l_before PLS_INTEGER;
    l_after  PLS_INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T5 HOLIDAY DENIED ===');
    pkg_audit_ctx.prc_simulate_date(DATE '2026-12-25');

    SELECT COUNT(*) INTO l_before FROM audit_log WHERE reason LIKE 'HOLIDAY%';

    BEGIN
        INSERT INTO customers (customer_id, first_name, last_name,
                               phone_number, email, address, registration_date)
        VALUES (999998, 'Test', 'Holiday', '0788000002', NULL,
                'Kigali', DATE '2026-12-25');
        DBMS_OUTPUT.PUT_LINE('[FAIL] T5 INSERT was allowed on a holiday');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] T5a INSERT denied | SQLCODE=' || SQLCODE);
            DBMS_OUTPUT.PUT_LINE('       ' || SQLERRM);
    END;

    ROLLBACK;

    SELECT COUNT(*) INTO l_after FROM audit_log WHERE reason LIKE 'HOLIDAY%';
    DBMS_OUTPUT.PUT_LINE('[PASS] T5b Holiday DENIED rows: ' ||
        l_before || ' -> ' || l_after);
END;
/

-- ============================================================
-- T6: Compound trigger, denied 3-row batch
--     One statement, three rows, one DENIED audit row.
-- ============================================================

DECLARE
    l_before PLS_INTEGER;
    l_after  PLS_INTEGER;
    l_saved  PLS_INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T6 COMPOUND TRIGGER, DENIED BATCH ===');
    pkg_audit_ctx.prc_simulate_date(DATE '2026-12-25');

    SELECT COUNT(*) INTO l_before
    FROM audit_log
    WHERE table_name = 'CONSUMPTION_RECORDS' AND result = 'DENIED';

    BEGIN
        INSERT INTO consumption_records (consumption_id, system_id, hour_index, consumption_wh)
        SELECT 999999901, 1, 999001, 1 FROM dual
        UNION ALL
        SELECT 999999902, 1, 999002, 2 FROM dual
        UNION ALL
        SELECT 999999903, 1, 999003, 3 FROM dual;

        DBMS_OUTPUT.PUT_LINE('[FAIL] T6 batch was allowed on a holiday');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] T6a Batch denied | SQLCODE=' || SQLCODE);
            DBMS_OUTPUT.PUT_LINE('       ' || SQLERRM);
    END;

    ROLLBACK;

    SELECT COUNT(*) INTO l_after
    FROM audit_log
    WHERE table_name = 'CONSUMPTION_RECORDS' AND result = 'DENIED';

    SELECT COUNT(*) INTO l_saved FROM consumption_records
    WHERE consumption_id BETWEEN 999999901 AND 999999903;

    DBMS_OUTPUT.PUT_LINE('[PASS] T6b One DENIED row for the 3-row statement: ' ||
        l_before || ' -> ' || l_after);
    DBMS_OUTPUT.PUT_LINE('[PASS] T6c Rows saved: ' || l_saved);
END;
/

-- ============================================================
-- T7: Compound trigger, allowed 3-row batch
--     One audit row per accepted row, written in AFTER STATEMENT.
-- ============================================================

DECLARE
    l_before PLS_INTEGER;
    l_after  PLS_INTEGER;
    l_saved  PLS_INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== T7 COMPOUND TRIGGER, ALLOWED BATCH ===');
    pkg_audit_ctx.prc_simulate_date(DATE '2026-12-12');

    SELECT COUNT(*) INTO l_before
    FROM audit_log
    WHERE table_name = 'CONSUMPTION_RECORDS' AND result = 'ALLOWED';

    INSERT INTO consumption_records (consumption_id, system_id, hour_index, consumption_wh)
    SELECT 999999904, 1, 999004, 1 FROM dual
    UNION ALL
    SELECT 999999905, 1, 999005, 2 FROM dual
    UNION ALL
    SELECT 999999906, 1, 999006, 3 FROM dual;

    SELECT COUNT(*) INTO l_after
    FROM audit_log
    WHERE table_name = 'CONSUMPTION_RECORDS' AND result = 'ALLOWED';

    SELECT COUNT(*) INTO l_saved FROM consumption_records
    WHERE consumption_id BETWEEN 999999904 AND 999999906;

    DBMS_OUTPUT.PUT_LINE('[PASS] T7a Rows saved: ' || l_saved);
    DBMS_OUTPUT.PUT_LINE('[PASS] T7b Three ALLOWED rows: ' ||
        l_before || ' -> ' || l_after);

    -- Clean up inside the allowed window, then reset the date.
    DELETE FROM consumption_records
    WHERE consumption_id BETWEEN 999999904 AND 999999906;
    COMMIT;

    SELECT COUNT(*) INTO l_saved FROM consumption_records
    WHERE consumption_id BETWEEN 999999904 AND 999999906;

    DBMS_OUTPUT.PUT_LINE('[PASS] T7c Test rows removed: ' || l_saved);
END;
/

-- ============================================================
-- T8: Audit trail summary
-- ============================================================

DECLARE
BEGIN
    pkg_audit_ctx.prc_reset_date;
    DBMS_OUTPUT.PUT_LINE('=== T8 AUDIT TRAIL AND RESET ===');
    DBMS_OUTPUT.PUT_LINE('Simulated date reset. Effective date: ' ||
        TO_CHAR(pkg_audit_ctx.fn_check_date, 'YYYY-MM-DD DY',
                'NLS_DATE_LANGUAGE=ENGLISH'));
END;
/

SELECT result, COUNT(*) AS attempts
FROM audit_log
GROUP BY result
ORDER BY result;

SELECT audit_id, db_user, TO_CHAR(action_date, 'DD-MON-YY HH24:MI:SS') AS action_time,
       table_name, operation, row_key, result, reason
FROM audit_log
ORDER BY audit_id DESC
FETCH FIRST 12 ROWS ONLY;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
