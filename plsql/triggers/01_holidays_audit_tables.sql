-- ============================================================
-- File: 01_holidays_audit_tables.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Creates the PHASE VI HOLIDAYS table, the AUDIT_LOG
--              table, their sequences and constraints, and seeds
--              public holidays for 2026 and 2027.
-- ============================================================

-- ============================================================
-- 1. HOLIDAYS
--    One row per public holiday date.
--    IS_RECURRING = 'Y' means the holiday repeats on the same
--    MM-DD every year (Christmas, New Year, Labour Day, ...).
--    Movable feasts (Umuganura, Easter-based dates) must be
--    inserted again each year with IS_RECURRING = 'N'.
-- ============================================================

CREATE TABLE holidays (
    holiday_id    NUMBER(10)      NOT NULL,
    holiday_date  DATE            NOT NULL,
    holiday_name  VARCHAR2(100)   NOT NULL,
    holiday_type  VARCHAR2(20)    NOT NULL,
    is_recurring  CHAR(1)         DEFAULT 'N' NOT NULL,
    created_on    DATE            DEFAULT SYSDATE NOT NULL
);

ALTER TABLE holidays
ADD CONSTRAINT pk_holidays
PRIMARY KEY (holiday_id)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE holidays
ADD CONSTRAINT uq_holidays_date_name
UNIQUE (holiday_date, holiday_name)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE holidays
ADD CONSTRAINT ck_holidays_type
CHECK (holiday_type IN ('PUBLIC', 'RELIGIOUS', 'NATIONAL'));

ALTER TABLE holidays
ADD CONSTRAINT ck_holidays_is_recurring
CHECK (is_recurring IN ('Y', 'N'));

CREATE SEQUENCE seq_holidays
START WITH 1
INCREMENT BY 1
NOCACHE;

CREATE INDEX idx_holidays_recurring_md
ON holidays(
    CASE WHEN is_recurring = 'Y' THEN TO_CHAR(holiday_date, 'MM-DD') END
)
TABLESPACE SP_IDX;

-- ============================================================
-- 2. AUDIT_LOG
--    Records every attempt on a protected table, allowed or
--    denied. Written by PRC_LOG_AUDIT in its own transaction
--    (PRAGMA AUTONOMOUS_TRANSACTION), so a rolled back or
--    rejected DML statement still leaves its row here.
-- ============================================================

CREATE TABLE audit_log (
    audit_id    NUMBER(12)      NOT NULL,
    db_user     VARCHAR2(30)    NOT NULL,
    os_user     VARCHAR2(100),
    action_date DATE            DEFAULT SYSDATE NOT NULL,
    table_name  VARCHAR2(30)    NOT NULL,
    operation   VARCHAR2(10)    NOT NULL,
    row_key     VARCHAR2(50),
    result      VARCHAR2(10)    NOT NULL,
    reason      VARCHAR2(200),
    message     VARCHAR2(400)
);

ALTER TABLE audit_log
ADD CONSTRAINT pk_audit_log
PRIMARY KEY (audit_id)
USING INDEX TABLESPACE SP_IDX;

ALTER TABLE audit_log
ADD CONSTRAINT ck_audit_log_result
CHECK (result IN ('ALLOWED', 'DENIED'));

ALTER TABLE audit_log
ADD CONSTRAINT ck_audit_log_operation
CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE'));

CREATE SEQUENCE seq_audit_log
START WITH 1
INCREMENT BY 1
NOCACHE;

CREATE INDEX idx_audit_log_date_result
ON audit_log(action_date, result)
TABLESPACE SP_IDX;

CREATE INDEX idx_audit_log_user
ON audit_log(db_user, action_date)
TABLESPACE SP_IDX;

-- ============================================================
-- 3. SEED PUBLIC HOLIDAYS
--    Every INSERT is guarded, so the script can be re-run.
-- ============================================================

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-12-25', 'Christmas Day', 'RELIGIOUS', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Christmas Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-12-26', 'Boxing Day', 'PUBLIC', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Boxing Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-01-01', 'New Year''s Day', 'PUBLIC', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'New Year''s Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-01-02', 'Day after New Year', 'PUBLIC', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Day after New Year');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-02-01', 'National Heroes'' Day', 'NATIONAL', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'National Heroes'' Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-04-07', 'Genocide Memorial Day', 'NATIONAL', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Genocide Memorial Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-05-01', 'Labour Day', 'PUBLIC', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Labour Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-07-01', 'Independence Day', 'NATIONAL', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Independence Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-07-04', 'Liberation Day', 'NATIONAL', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Liberation Day');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2026-08-15', 'Assumption Day', 'RELIGIOUS', 'Y' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_name = 'Assumption Day');

-- Movable feast: first Friday of August 2027. Insert a new row
-- each year with IS_RECURRING = 'N'.
INSERT INTO holidays (holiday_id, holiday_date, holiday_name, holiday_type, is_recurring)
SELECT seq_holidays.NEXTVAL, DATE '2027-08-06', 'Umuganura Day', 'NATIONAL', 'N' FROM dual
WHERE NOT EXISTS (
    SELECT 1 FROM holidays
    WHERE holiday_name = 'Umuganura Day'
      AND holiday_date = DATE '2027-08-06'
);

COMMIT;

-- ============================================================
-- 4. VERIFY
-- ============================================================

SELECT COUNT(*) AS holiday_count FROM holidays;

SELECT holiday_id, holiday_date, holiday_name, holiday_type, is_recurring
FROM holidays
ORDER BY holiday_date;

SELECT sequence_name, last_number
FROM user_sequences
WHERE sequence_name IN ('SEQ_HOLIDAYS', 'SEQ_AUDIT_LOG');

-- ============================================================
-- END OF SCRIPT
-- ============================================================
