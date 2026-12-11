-- ============================================================
-- File: 06_trg_consumption_compound.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Compound guard trigger for CONSUMPTION_RECORDS.
--              This table receives bulk loads from
--              PRC_PROCESS_HOURLY_BILLING, so the date rule is
--              checked once per statement (BEFORE STATEMENT),
--              a denied statement writes one audit row
--              (BEFORE EACH ROW, first row only), and an allowed
--              statement writes its audit rows in AFTER STATEMENT.
-- ============================================================

CREATE OR REPLACE TRIGGER trg_consumption_compound
FOR INSERT OR UPDATE OR DELETE ON consumption_records
COMPOUND TRIGGER

    -- Row keys collected by BEFORE EACH ROW, logged by
    -- AFTER STATEMENT in one pass.
    TYPE t_key_tab IS TABLE OF VARCHAR2(50) INDEX BY PLS_INTEGER;

    g_keys          t_key_tab;
    g_operation     VARCHAR2(10);
    g_reason        VARCHAR2(200);
    g_denied_logged BOOLEAN := FALSE;

    -- ========================================================
    -- BEFORE STATEMENT: one date check for the whole statement.
    -- ========================================================
    BEFORE STATEMENT IS
    BEGIN
        g_keys.DELETE;
        g_operation := NULL;
        g_denied_logged := FALSE;
        g_reason := fn_get_block_reason();
    END BEFORE STATEMENT;

    -- ========================================================
    -- BEFORE EACH ROW: block on the first row of a denied
    -- statement. A single audit row is written, because the
    -- raise stops the statement at once.
    -- ========================================================
    BEFORE EACH ROW IS
        l_key VARCHAR2(50);
    BEGIN
        IF INSERTING THEN
            g_operation := 'INSERT';
            l_key := TO_CHAR(:NEW.consumption_id);
        ELSIF UPDATING THEN
            g_operation := 'UPDATE';
            l_key := TO_CHAR(:NEW.consumption_id);
        ELSE
            g_operation := 'DELETE';
            l_key := TO_CHAR(:OLD.consumption_id);
        END IF;

        IF g_reason IS NOT NULL THEN
            IF NOT g_denied_logged THEN
                g_denied_logged := TRUE;
                prc_deny_action('CONSUMPTION_RECORDS', g_operation, l_key, g_reason);
            END IF;
        ELSE
            g_keys(g_keys.COUNT + 1) := l_key;
        END IF;
    END BEFORE EACH ROW;

    -- ========================================================
    -- AFTER STATEMENT: log every accepted row of the statement.
    -- ========================================================
    AFTER STATEMENT IS
    BEGIN
        IF g_reason IS NULL THEN
            FOR i IN 1 .. g_keys.COUNT LOOP
                prc_log_audit(
                    'CONSUMPTION_RECORDS',
                    g_operation,
                    g_keys(i),
                    'ALLOWED',
                    'RULE SATISFIED',
                    'Change accepted on a weekend.'
                );
            END LOOP;
        END IF;
    END AFTER STATEMENT;

END trg_consumption_compound;
/

SHOW ERRORS TRIGGER trg_consumption_compound;

-- ============================================================
-- VERIFY
-- ============================================================

SELECT trigger_name, table_name, status, trigger_type
FROM user_triggers
WHERE trigger_name = 'TRG_CONSUMPTION_COMPOUND';

-- ============================================================
-- END OF SCRIPT
-- ============================================================
