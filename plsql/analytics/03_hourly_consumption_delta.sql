-- ============================================================
-- File: 03_hourly_consumption_delta.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Window-function comparison of each hour's energy
--              usage against the previous and next hours.
-- Business Question:
--   How sharply does a system's hourly consumption change from
--   one hour to the next?
-- Business Decision:
--   Technicians investigate sudden drops (possible panel fault
--   or outage) and steep spikes (heavy appliance load or bypass).
-- ============================================================

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

SELECT
    s.system_code,
    cr.hour_index,
    cr.consumption_wh,
    LAG(cr.consumption_wh) OVER (
        PARTITION BY cr.system_id
        ORDER BY cr.hour_index
    ) AS prev_hour_wh,
    ROUND(
        cr.consumption_wh - LAG(cr.consumption_wh) OVER (
            PARTITION BY cr.system_id
            ORDER BY cr.hour_index
        ),
        2
    ) AS delta_from_prev_wh,
    LEAD(cr.consumption_wh) OVER (
        PARTITION BY cr.system_id
        ORDER BY cr.hour_index
    ) AS next_hour_wh
FROM consumption_records cr
JOIN solar_systems s
    ON cr.system_id = s.system_id
WHERE cr.system_id = 1
  AND cr.hour_index <= 20
ORDER BY cr.hour_index
FETCH FIRST 15 ROWS ONLY;
