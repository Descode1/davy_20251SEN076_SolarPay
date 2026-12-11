-- ============================================================
-- File: 01_fn_calc_energy_cost.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Calculation function converting watt-hour (Wh)
--              consumption into a monetary charge.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_calc_energy_cost (
    p_consumption_wh IN consumption_records.consumption_wh%TYPE,
    p_rate_per_wh    IN NUMBER DEFAULT NULL
) RETURN account_transactions.amount%TYPE
IS
    c_default_rate_per_wh CONSTANT NUMBER(10,4) := 0.5000;
    l_effective_rate      NUMBER(10,4);
    l_cost                account_transactions.amount%TYPE;

    e_negative_consumption EXCEPTION;
    e_invalid_rate         EXCEPTION;
BEGIN
    l_effective_rate := NVL(p_rate_per_wh, c_default_rate_per_wh);

    IF p_consumption_wh < 0 THEN
        RAISE e_negative_consumption;
    END IF;

    IF l_effective_rate <= 0 THEN
        RAISE e_invalid_rate;
    END IF;

    -- Missing (NULL) or zero readings yield 0.00 cost.
    l_cost := ROUND(NVL(p_consumption_wh, 0) * l_effective_rate, 2);
    RETURN l_cost;

EXCEPTION
    WHEN e_negative_consumption THEN
        RAISE_APPLICATION_ERROR(
            -20010,
            'Consumption value cannot be negative (' || p_consumption_wh || ' Wh).'
        );
    WHEN e_invalid_rate THEN
        RAISE_APPLICATION_ERROR(
            -20011,
            'Tariff rate per Wh must be greater than zero.'
        );
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(
            -20099,
            'Error calculating energy cost: ' || SQLERRM
        );
END fn_calc_energy_cost;
/

SHOW ERRORS FUNCTION fn_calc_energy_cost;
