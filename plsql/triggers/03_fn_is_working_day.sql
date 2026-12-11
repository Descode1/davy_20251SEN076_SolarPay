-- ============================================================
-- File: 03_fn_is_working_day.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Rule functions for Phase VI.
--              FN_IS_WORKING_DAY  returns WORKDAY, WEEKEND or HOLIDAY.
--              FN_GET_BLOCK_REASON returns NULL when changes are
--              allowed, otherwise the reason text used by the
--              triggers and the audit log.
--              Holidays are resolved for the current month and the
--              upcoming month, using ADD_MONTHS so month end and
--              year end are handled without special cases.
-- ============================================================

-- ============================================================
-- 1. FN_IS_WORKING_DAY
--    P_CHECK_DATE is required. The triggers pass the effective
--    date from PKG_AUDIT_CTX, so tests can simulate a date.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_is_working_day (
    p_check_date IN DATE
) RETURN VARCHAR2
IS
    c_weekend   CONSTANT VARCHAR2(10) := 'WEEKEND';
    c_holiday   CONSTANT VARCHAR2(10) := 'HOLIDAY';
    c_workday   CONSTANT VARCHAR2(10) := 'WORKDAY';

    l_day_name  VARCHAR2(12);
    l_holiday   holidays.holiday_name%TYPE;
BEGIN
    IF p_check_date IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20020,
            'A date is required to check the working day rule.'
        );
    END IF;

    -- Saturday or Sunday, in any language setting.
    l_day_name := TO_CHAR(p_check_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');

    IF l_day_name IN ('SAT', 'SUN') THEN
        RETURN c_weekend;
    END IF;

    -- Holiday on the exact date, or a recurring holiday with the
    -- same month and day. The MM-DD comparison makes a recurring
    -- row valid in every year, without new rows at year end.
    SELECT holiday_name
    INTO l_holiday
    FROM holidays
    WHERE holiday_date = p_check_date
       OR (
              is_recurring = 'Y'
          AND TO_CHAR(holiday_date, 'MM-DD') = TO_CHAR(p_check_date, 'MM-DD')
          )
    ORDER BY is_recurring
    FETCH FIRST 1 ROWS ONLY;

    RETURN c_holiday;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN c_workday;
END fn_is_working_day;
/

SHOW ERRORS FUNCTION fn_is_working_day;

-- ============================================================
-- 2. FN_GET_UPCOMING_MONTH_HOLIDAY
--    The upcoming month is the month after the effective date
--    (today, or the simulated date in a test). Returns the
--    holiday name when P_CHECK_DATE falls inside that month and
--    is a holiday, else NULL.
--    Used by the report and by the tests to prove the window.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_get_upcoming_month_holiday (
    p_check_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
    c_date      DATE;
    l_holiday   holidays.holiday_name%TYPE;
    l_start     DATE;
    l_end       DATE;
BEGIN
    l_start := TRUNC(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1), 'MM');
    l_end   := LAST_DAY(ADD_MONTHS(pkg_audit_ctx.fn_check_date, 1));

    c_date := NVL(p_check_date, l_start);

    IF c_date NOT BETWEEN l_start AND l_end THEN
        RETURN NULL;
    END IF;

    SELECT holiday_name
    INTO l_holiday
    FROM holidays
    WHERE holiday_date = c_date
       OR (
              is_recurring = 'Y'
          AND TO_CHAR(holiday_date, 'MM-DD') = TO_CHAR(c_date, 'MM-DD')
          )
    ORDER BY is_recurring
    FETCH FIRST 1 ROWS ONLY;

    RETURN l_holiday;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END fn_get_upcoming_month_holiday;
/

SHOW ERRORS FUNCTION fn_get_upcoming_month_holiday;

-- ============================================================
-- 3. FN_GET_BLOCK_REASON
--    Returns NULL when a change is allowed today.
--    Returns 'WEEKDAY (FRIDAY)' or 'HOLIDAY (Labour Day)' when
--    the change must be blocked.
--    P_CHECK_DATE defaults to the effective date, so the triggers
--    call it with no argument.
-- ============================================================

CREATE OR REPLACE FUNCTION fn_get_block_reason (
    p_check_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
    c_date      DATE;
    l_day_name  VARCHAR2(12);
    l_day_code  VARCHAR2(10);
    l_holiday   holidays.holiday_name%TYPE;
BEGIN
    c_date := NVL(p_check_date, pkg_audit_ctx.fn_check_date);
    l_day_name := TO_CHAR(c_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');

    l_day_code := fn_is_working_day(c_date);

    IF l_day_code = 'WEEKEND' THEN
        RETURN NULL;
    END IF;

    IF l_day_code = 'HOLIDAY' THEN
        -- Fetch the name for a clear message.
        BEGIN
            SELECT holiday_name
            INTO l_holiday
            FROM holidays
            WHERE holiday_date = c_date
               OR (
                      is_recurring = 'Y'
                  AND TO_CHAR(holiday_date, 'MM-DD') = TO_CHAR(c_date, 'MM-DD')
                  )
            ORDER BY is_recurring
            FETCH FIRST 1 ROWS ONLY;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                l_holiday := 'Public holiday';
        END;

        RETURN 'HOLIDAY (' || l_holiday || ')';
    END IF;

    RETURN 'WEEKDAY (' || TRIM(l_day_name) || ')';
END fn_get_block_reason;
/

SHOW ERRORS FUNCTION fn_get_block_reason;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
