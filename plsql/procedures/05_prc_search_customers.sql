-- ============================================================
-- File: 05_prc_search_customers.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Customer name search used by the Phase VI
--              security test. The text comes from the user, so
--              the procedure uses static SQL with a bind
--              variable. The search text is data, never code.
--              An unsafe version would build the statement with
--              EXECUTE IMMEDIATE and string concatenation:
--                  '... WHERE first_name = ''' || p_name || ''''
--              which lets a value such as  x' OR '1'='1
--              change the WHERE clause. That version is NOT used.
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_search_customers (
    p_name        IN  VARCHAR2,
    p_result      OUT SYS_REFCURSOR,
    p_match_count OUT PLS_INTEGER
)
IS
    c_max_length CONSTANT PLS_INTEGER := 50;

    l_name VARCHAR2(50);
BEGIN
    IF p_name IS NULL THEN
        RAISE_APPLICATION_ERROR(-20023, 'A customer name is required for the search.');
    END IF;

    l_name := TRIM(p_name);

    IF l_name IS NULL THEN
        RAISE_APPLICATION_ERROR(-20023, 'A customer name is required for the search.');
    END IF;

    IF LENGTH(l_name) > c_max_length THEN
        RAISE_APPLICATION_ERROR(
            -20024,
            'The search text is too long (maximum ' || c_max_length || ' characters).'
        );
    END IF;

    SELECT COUNT(*)
    INTO p_match_count
    FROM customers
    WHERE UPPER(first_name) LIKE '%' || UPPER(l_name) || '%'
       OR UPPER(last_name)  LIKE '%' || UPPER(l_name) || '%';

    OPEN p_result FOR
        SELECT customer_id, first_name, last_name, phone_number
        FROM customers
        WHERE UPPER(first_name) LIKE '%' || UPPER(l_name) || '%'
           OR UPPER(last_name)  LIKE '%' || UPPER(l_name) || '%'
        ORDER BY customer_id
        FETCH FIRST 10 ROWS ONLY;
END prc_search_customers;
/

SHOW ERRORS PROCEDURE prc_search_customers;

-- ============================================================
-- END OF SCRIPT
-- ============================================================
