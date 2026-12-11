-- ============================================================
-- File: 04_fn_get_system_total_wh.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Lookup/calculation function returning total
--              measured watt-hours for a solar system.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_get_system_total_wh (
    p_system_id IN solar_systems.system_id%TYPE
) RETURN consumption_records.consumption_wh%TYPE
IS
    l_exists   NUMBER(1);
    l_total_wh consumption_records.consumption_wh%TYPE;
    e_null_id  EXCEPTION;
BEGIN
    IF p_system_id IS NULL THEN
        RAISE e_null_id;
    END IF;

    -- Confirm the solar system exists before aggregating readings.
    SELECT 1
    INTO l_exists
    FROM solar_systems
    WHERE system_id = p_system_id;

    SELECT NVL(SUM(consumption_wh), 0)
    INTO l_total_wh
    FROM consumption_records
    WHERE system_id = p_system_id;

    RETURN ROUND(l_total_wh, 2);

EXCEPTION
    WHEN e_null_id THEN
        RAISE_APPLICATION_ERROR(
            -20012,
            'System ID cannot be NULL.'
        );
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Solar system ID ' || p_system_id || ' was not found.'
        );
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(
            -20099,
            'Error aggregating solar system consumption: ' || SQLERRM
        );
END fn_get_system_total_wh;
/

SHOW ERRORS FUNCTION fn_get_system_total_wh;
