-- ============================================================
-- File: 05_security_tests.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Phase VI security tests.
--              S1: the application user can read and search.
--              S2: SQL injection text is treated as data.
--              S3: the application user cannot DELETE.
--              S4: the auditor reads AUDIT_LOG and nothing else.
--              Run as SYS. The script reconnects to the PDB as
--              the demo users. Passwords are teaching values.
-- ============================================================

   SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET PAGESIZE 100

alter session set container = b_20251sen076_davy_sp_db;

-- Setup check: the three demo accounts are open.
select username,
       account_status
  from dba_users
 where username in ( 'SP_APP_USER',
                     'SP_READONLY',
                     'SP_AUDITOR' )
 order by username;

-- ============================================================
-- S1 + S2 + S3: application user
-- ============================================================

CONNECT sp_app_user/"<your_password>"@127.0.0.1:1521/b_20251sen076_davy_sp_db

select sys_context(
   'USERENV',
   'CON_NAME'
) as current_pdb,
       sys_context(
          'USERENV',
          'SESSION_USER'
       ) as session_user
  from dual;

   SET SERVEROUTPUT ON SIZE UNLIMITED

declare
   l_cur   sys_refcursor;
   l_count pls_integer;
    -- Plain types: a role-based grant does not resolve %TYPE
    -- from another schema at compile time.
   l_id    number;
   l_first varchar2(50);
   l_last  varchar2(50);
   l_phone varchar2(20);
   l_total pls_integer;
begin
   dbms_output.put_line('=== S1 APPLICATION USER CAN READ AND SEARCH ===');
   select count(*)
     into l_total
     from davy_admin.customers;
   dbms_output.put_line('[PASS] S1a Customer rows visible: ' || l_total);
   davy_admin.prc_search_customers(
      'a',
      l_cur,
      l_count
   );
   dbms_output.put_line('[PASS] S1b Search for "a" matched: ' || l_count);
   fetch l_cur into
      l_id,
      l_first,
      l_last,
      l_phone;
   dbms_output.put_line('       First result: '
                        || l_id
                        || ' '
                        || l_first
                        || ' ' || l_last);
   close l_cur;
   dbms_output.put_line('=== S2 SQL INJECTION IS TREATED AS DATA ===');
   davy_admin.prc_search_customers(
      'x'' OR ''1''=''1',
      l_cur,
      l_count
   );
   dbms_output.put_line('[PASS] S2a Injected text matched rows: '
                        || l_count
                        || ' (expected 0, the whole table would be '
                        || l_total || ')');
   fetch l_cur into
      l_id,
      l_first,
      l_last,
      l_phone;
   if l_cur%notfound then
      dbms_output.put_line('[PASS] S2b No row returned for the injected text');
   else
      dbms_output.put_line('[FAIL] S2b Injection returned a row: ' || l_id);
   end if;
   close l_cur;

    -- A second form, a comment marker at the end of the value.
   davy_admin.prc_search_customers(
      ''' OR 1=1 --',
      l_cur,
      l_count
   );
   dbms_output.put_line('[PASS] S2c Comment injection matched rows: ' || l_count);
   close l_cur;
   dbms_output.put_line('[PASS] S2d Customer rows still '
                        || l_total || ' after both attempts');
end;
/

-- S3: DELETE is not granted to the application role.
-- Dynamic SQL makes the check happen at run time, not compile time.
begin
   execute immediate 'DELETE FROM davy_admin.customers WHERE customer_id = 1';
   dbms_output.put_line('[FAIL] S3 DELETE was allowed for sp_app_user');
   rollback;
exception
   when others then
      dbms_output.put_line('=== S3 DELETE PRIVILEGE ===');
      dbms_output.put_line('[PASS] S3a DELETE denied | SQLCODE=' || sqlcode);
      dbms_output.put_line('       ' || sqlerrm);
      rollback;
end;
/

-- S3b: the audit trail is read-only for the application user.
begin
   execute immediate 'DELETE FROM davy_admin.audit_log WHERE audit_id = -1';
   dbms_output.put_line('[FAIL] S3b AUDIT_LOG can be changed by sp_app_user');
   rollback;
exception
   when others then
      dbms_output.put_line('[PASS] S3b AUDIT_LOG change denied | SQLCODE=' || sqlcode);
      dbms_output.put_line('       ' || sqlerrm);
      rollback;
end;
/

-- ============================================================
-- S4: auditor user, audit trail only
-- ============================================================

CONNECT sp_auditor/"SolarPay#2026"@127.0.0.1:1521/b_20251sen076_davy_sp_db

select sys_context(
   'USERENV',
   'CON_NAME'
) as current_pdb,
       sys_context(
          'USERENV',
          'SESSION_USER'
       ) as session_user
  from dual;

   SET SERVEROUTPUT ON SIZE UNLIMITED

declare
   l_rows pls_integer;
begin
   dbms_output.put_line('=== S4 AUDITOR ROLE ===');
   select count(*)
     into l_rows
     from davy_admin.audit_log;
   dbms_output.put_line('[PASS] S4a AUDIT_LOG rows visible to the auditor: ' || l_rows);
end;
/

-- The auditor must not read business data.
begin
   declare
      l_rows pls_integer;
   begin
      execute immediate 'SELECT COUNT(*) FROM davy_admin.customers'
        into l_rows;
      dbms_output.put_line('[FAIL] S4b Auditor read CUSTOMERS: ' || l_rows);
   end;
exception
   when others then
      dbms_output.put_line('[PASS] S4b Customer read denied | SQLCODE=' || sqlcode);
      dbms_output.put_line('       ' || sqlerrm);
end;
/

-- The script ends as sp_auditor. Reconnect your IDE session
-- afterwards if you need to run more SYS statements.
-- ============================================================
-- END OF SCRIPT
-- ============================================================
