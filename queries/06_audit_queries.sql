-- ============================================================
-- File: 06_audit_queries.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Phase VI audit reports. Reads AUDIT_LOG and
--              HOLIDAYS to show every attempt, the rule result,
--              the acting user and the holiday calendar used by
--              the triggers.
-- ============================================================

SET LINESIZE 220
SET PAGESIZE 100
SET FEEDBACK OFF

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb FROM dual;

-- ============================================================
-- 1. Rule state for today
-- ============================================================

SELECT TO_CHAR(pkg_audit_ctx.fn_check_date, 'YYYY-MM-DD DY',
               'NLS_DATE_LANGUAGE=ENGLISH') AS effective_date,
       fn_is_working_day(pkg_audit_ctx.fn_check_date) AS day_type,
       NVL(fn_get_block_reason(), 'NULL (change allowed)') AS block_reason
FROM dual;

-- ============================================================
-- 2. Every attempt: user, date and time, table, operation,
--    result. This is the main audit report.
-- ============================================================

COLUMN action_time FORMAT A20
COLUMN db_user     FORMAT A14
COLUMN table_name  FORMAT A22
COLUMN operation   FORMAT A9
COLUMN row_key     FORMAT A12
COLUMN result      FORMAT A8
COLUMN reason      FORMAT A32

SELECT audit_id,
       db_user,
       NVL(os_user, '-') AS os_user,
       TO_CHAR(action_date, 'DD-MON-YY HH24:MI:SS') AS action_time,
       table_name,
       operation,
       row_key,
       result,
       reason
FROM audit_log
ORDER BY audit_id DESC
FETCH FIRST 25 ROWS ONLY;

-- ============================================================
-- 3. Attempts by result
-- ============================================================

SELECT result, COUNT(*) AS attempts
FROM audit_log
GROUP BY result
ORDER BY result;

-- ============================================================
-- 4. Denied attempts by day and reason
-- ============================================================

SELECT TO_CHAR(action_date, 'DD-MON-YYYY') AS action_day,
       reason,
       COUNT(*) AS denied_attempts
FROM audit_log
WHERE result = 'DENIED'
GROUP BY TO_CHAR(action_date, 'DD-MON-YYYY'), reason
ORDER BY action_day;

-- ============================================================
-- 5. Denied attempts by table and operation
-- ============================================================

SELECT table_name, operation, COUNT(*) AS denied_attempts
FROM audit_log
WHERE result = 'DENIED'
GROUP BY table_name, operation
ORDER BY table_name, operation;

-- ============================================================
-- 6. Who attempted what: user activity
-- ============================================================

SELECT db_user,
       COUNT(*) AS attempts,
       SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END) AS denied,
       SUM(CASE WHEN result = 'ALLOWED' THEN 1 ELSE 0 END) AS allowed
FROM audit_log
GROUP BY db_user
ORDER BY attempts DESC;

-- ============================================================
-- 7. The full message the user saw for denied attempts
-- ============================================================

COLUMN message FORMAT A110

SELECT audit_id,
       TO_CHAR(action_date, 'DD-MON-YY HH24:MI') AS action_time,
       table_name,
       operation,
       message
FROM audit_log
WHERE result = 'DENIED'
ORDER BY audit_id DESC
FETCH FIRST 5 ROWS ONLY;

-- ============================================================
-- 8. Trace one record through the audit log
-- ============================================================

SELECT audit_id, TO_CHAR(action_date, 'DD-MON-YY HH24:MI:SS') AS action_time,
       table_name, operation, result, reason
FROM audit_log
WHERE row_key = '999997'
ORDER BY audit_id;

-- ============================================================
-- 9. Holiday calendar used by the rule
-- ============================================================

SELECT holiday_id,
       TO_CHAR(holiday_date, 'DD-MON-YYYY') AS holiday_day,
       holiday_name,
       holiday_type,
       is_recurring
FROM holidays
ORDER BY TO_CHAR(holiday_date, 'MM-DD');

-- ============================================================
-- 10. Holidays inside the upcoming month
-- ============================================================

SELECT TO_CHAR(holiday_date, 'DD-MON-YYYY') AS holiday_day,
       holiday_name,
       is_recurring
FROM holidays
WHERE holiday_date BETWEEN TRUNC(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1), 'MM')
                       AND LAST_DAY(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1))
   OR (is_recurring = 'Y'
       AND TO_CHAR(holiday_date, 'MM') = TO_CHAR(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1), 'MM'))
ORDER BY TO_CHAR(holidays.holiday_date, 'DD');

-- ============================================================
-- END OF SCRIPT
-- ============================================================
