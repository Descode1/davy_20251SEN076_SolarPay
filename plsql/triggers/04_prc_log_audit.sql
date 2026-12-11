-- ============================================================
-- File: 04_prc_log_audit.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Audit writer for Phase VI.
--              PRC_LOG_AUDIT writes one AUDIT_LOG row in its own
--              transaction (PRAGMA AUTONOMOUS_TRANSACTION) and
--              commits it. A denied DML statement is rolled back,
--              but its audit row stays saved.
--              PRC_DENY_ACTION logs a DENIED row and then raises
--              ORA-20021 with a clear message for the user.
-- ============================================================

-- ============================================================
-- 1. PRC_LOG_AUDIT
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_log_audit (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE,
    p_row_key    IN audit_log.row_key%TYPE,
    p_result     IN audit_log.result%TYPE,
    p_reason     IN audit_log.reason%TYPE,
    p_message    IN audit_log.message%TYPE
)
IS
    PRAGMA AUTONOMOUS_TRANSACTION;

    l_user     VARCHAR2(30);
    l_os_user  VARCHAR2(100);
BEGIN
    l_user := SYS_CONTEXT('USERENV', 'SESSION_USER');
    l_os_user := SYS_CONTEXT('USERENV', 'OS_USER');

    INSERT INTO audit_log (
        audit_id,
        db_user,
        os_user,
        action_date,
        table_name,
        operation,
        row_key,
        result,
        reason,
        message
    )
    VALUES (
        seq_audit_log.NEXTVAL,
        l_user,
        l_os_user,
        SYSDATE,
        UPPER(p_table_name),
        UPPER(p_operation),
        p_row_key,
        UPPER(p_result),
        p_reason,
        SUBSTR(p_message, 1, 400)
    );

    -- Own transaction: commit here so the row survives a rollback
    -- of the statement that was denied.
    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        -- The audit write must not hide the original rule error.
        DBMS_OUTPUT.PUT_LINE('AUDIT_LOG write failed: ' || SQLERRM);
END prc_log_audit;
/

SHOW ERRORS PROCEDURE prc_log_audit;

-- ============================================================
-- 2. PRC_DENY_ACTION
--    Logs the denied attempt, then raises ORA-20021.
--    The audit write happens before the raise, so the DENIED
--    row is already committed when the statement fails.
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_deny_action (
    p_table_name IN audit_log.table_name%TYPE,
    p_operation  IN audit_log.operation%TYPE,
    p_row_key    IN audit_log.row_key%TYPE,
    p_reason     IN audit_log.reason%TYPE
)
IS
    c_error_code CONSTANT NUMBER := -20021;

    l_message    VARCHAR2(400);
    l_today      VARCHAR2(30);
BEGIN
    l_today := TO_CHAR(
        pkg_audit_ctx.fn_check_date,
        'YYYY-MM-DD DY',
        'NLS_DATE_LANGUAGE=ENGLISH'
    );

    l_message :=
        'SolarPay rule: ' || UPPER(p_operation) || ' on ' ||
        UPPER(p_table_name) || ' is not allowed today (' || l_today ||
        '). Reason: ' || p_reason ||
        '. Weekday and holiday changes are blocked. ' ||
        'This attempt was logged in AUDIT_LOG.';

    prc_log_audit(
        p_table_name => p_table_name,
        p_operation  => p_operation,
        p_row_key    => p_row_key,
        p_result     => 'DENIED',
        p_reason     => p_reason,
        p_message    => l_message
    );

    RAISE_APPLICATION_ERROR(c_error_code, l_message, TRUE);
END prc_deny_action;
/

SHOW ERRORS PROCEDURE prc_deny_action;

-- ============================================================
-- 3. VERIFY COMPILATION
-- ============================================================

SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN ('PRC_LOG_AUDIT', 'PRC_DENY_ACTION', 'PKG_AUDIT_CTX')
ORDER BY object_name, object_type;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
