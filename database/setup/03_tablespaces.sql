
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- ============================================================
-- Run inside the SolarPay PDB as an authorized administrator.
-- Tablespaces have already been created during the guided setup.
-- Do not rerun CREATE statements if they already exist.

SHOW CON_NAME;

-- Data tablespace
CREATE TABLESPACE sp_data
    DATAFILE 'C:\ORACLE21\ORADATA\ORCL\SOLARPAY\sp_data01.dbf'
    SIZE 100M
    AUTOEXTEND ON NEXT 10M
    MAXSIZE 1G;

-- Index tablespace
CREATE TABLESPACE sp_idx
    DATAFILE 'C:\ORACLE21\ORADATA\ORCL\SOLARPAY\sp_idx01.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 10M
    MAXSIZE 500M;

-- Temporary tablespace
CREATE TEMPORARY TABLESPACE sp_temp
    TEMPFILE 'C:\ORACLE21\ORADATA\ORCL\SOLARPAY\sp_temp01.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 10M
    MAXSIZE 500M;

-- Configure administrator defaults
ALTER USER davy_admin
    DEFAULT TABLESPACE sp_data
    TEMPORARY TABLESPACE sp_temp;

-- Grant unlimited quotas
ALTER USER davy_admin QUOTA UNLIMITED ON sp_data;

ALTER USER davy_admin QUOTA UNLIMITED ON sp_idx;

-- Verify configuration
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'DAVY_ADMIN';

SELECT tablespace_name, max_bytes
FROM dba_ts_quotas
WHERE username = 'DAVY_ADMIN'
ORDER BY tablespace_name;
