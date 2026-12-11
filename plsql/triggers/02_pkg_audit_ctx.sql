-- ============================================================
-- File: 02_pkg_audit_ctx.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Small context package for the Phase VI rule.
--              FN_CHECK_DATE returns the effective date used by
--              the triggers. In production it is SYSDATE. Tests
--              set G_SIMULATED_DATE to prove weekend and holiday
--              behaviour on a normal weekday. The override is
--              session scoped and reset by PRC_RESET_DATE.
-- ============================================================

CREATE OR REPLACE PACKAGE pkg_audit_ctx AS
    -- Session-only test override. NULL in production.
    g_simulated_date DATE;

    -- Effective date used by the guard triggers.
    FUNCTION fn_check_date RETURN DATE;

    -- Test helpers.
    PROCEDURE prc_simulate_date (p_date IN DATE);
    PROCEDURE prc_reset_date;
END pkg_audit_ctx;
/

SHOW ERRORS PACKAGE pkg_audit_ctx;

CREATE OR REPLACE PACKAGE BODY pkg_audit_ctx AS

    FUNCTION fn_check_date RETURN DATE
    IS
    BEGIN
        RETURN NVL(g_simulated_date, SYSDATE);
    END fn_check_date;

    PROCEDURE prc_simulate_date (p_date IN DATE)
    IS
    BEGIN
        IF p_date IS NULL THEN
            RAISE_APPLICATION_ERROR(
                -20022,
                'A simulated date is required. Use PRC_RESET_DATE to return to SYSDATE.'
            );
        END IF;

        g_simulated_date := p_date;
    END prc_simulate_date;

    PROCEDURE prc_reset_date
    IS
    BEGIN
        g_simulated_date := NULL;
    END prc_reset_date;

END pkg_audit_ctx;
/

SHOW ERRORS PACKAGE BODY pkg_audit_ctx;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
