
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- ============================================================
-- Run PDB checks inside the SolarPay PDB as an administrator.
-- Run archive log checks separately from CDB$ROOT as SYSDBA.

SHOW CON_NAME;
SHOW USER;

-- Verify PDB
SELECT name, open_mode
FROM v$pdbs
WHERE name = 'B_20251SEN076_DAVY_SP_DB';

-- Verify administrator and default tablespaces
SELECT username,
       account_status,
       default_tablespace,
       temporary_tablespace
FROM dba_users
WHERE username = 'DAVY_ADMIN';

-- Verify tablespaces
SELECT tablespace_name, contents, status
FROM dba_tablespaces
WHERE tablespace_name IN ('SP_DATA', 'SP_IDX', 'SP_TEMP')
ORDER BY tablespace_name;

-- Verify datafile and tempfile sizes and autoextension
SELECT tablespace_name,
       file_name,
       autoextensible,
       ROUND(bytes / 1024 / 1024, 2) AS current_mb,
       ROUND(maxbytes / 1024 / 1024, 2) AS maximum_mb
FROM dba_data_files
WHERE tablespace_name IN ('SP_DATA', 'SP_IDX')

UNION ALL

SELECT tablespace_name,
       file_name,
       autoextensible,
       ROUND(bytes / 1024 / 1024, 2) AS current_mb,
       ROUND(maxbytes / 1024 / 1024, 2) AS maximum_mb
FROM dba_temp_files
WHERE tablespace_name = 'SP_TEMP';

-- Verify quotas
SELECT tablespace_name, max_bytes
FROM dba_ts_quotas
WHERE username = 'DAVY_ADMIN'
ORDER BY tablespace_name;

-- Run separately from CDB$ROOT as SYSDBA:
-- ARCHIVE LOG LIST;
-- SELECT log_mode FROM v$database;
