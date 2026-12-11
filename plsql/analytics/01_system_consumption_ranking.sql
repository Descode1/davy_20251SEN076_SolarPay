-- ============================================================
-- File: 01_system_consumption_ranking.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Window-function ranking of solar systems by
--              total recorded electricity consumption.
-- Business Question:
--   Which solar systems consume the most total energy, and how
--   do they rank across the fleet for capacity upgrade planning?
-- Business Decision:
--   Operations prioritizes top-ranked systems for higher-capacity
--   battery/panel upgrades and proactive maintenance checks.
-- ============================================================

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb
FROM DUAL;

SELECT
    s.system_id,
    s.system_code,
    ROUND(SUM(cr.consumption_wh), 2) AS total_consumption_wh,
    ROUND(AVG(cr.consumption_wh), 2) AS avg_hourly_wh,
    RANK() OVER (ORDER BY SUM(cr.consumption_wh) DESC) AS consumption_rank,
    DENSE_RANK() OVER (ORDER BY SUM(cr.consumption_wh) DESC) AS dense_rank
FROM solar_systems s
JOIN consumption_records cr
    ON s.system_id = cr.system_id
GROUP BY s.system_id, s.system_code
ORDER BY consumption_rank, s.system_id
FETCH FIRST 15 ROWS ONLY;
