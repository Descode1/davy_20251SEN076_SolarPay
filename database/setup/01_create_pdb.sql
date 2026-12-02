
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- ============================================================
-- Run from CDB$ROOT as SYSDBA.

SHOW CON_NAME;

CREATE PLUGGABLE DATABASE b_20251sen076_davy_sp_db
    ADMIN USER davy_admin IDENTIFIED BY davy
    ROLES = (DBA)
    FILE_NAME_CONVERT = (
        'C:\ORACLE21\ORADATA\ORCL\PDBSEED\',
        'C:\ORACLE21\ORADATA\ORCL\SOLARPAY\'
    );

ALTER PLUGGABLE DATABASE b_20251sen076_davy_sp_db OPEN;

ALTER PLUGGABLE DATABASE b_20251sen076_davy_sp_db
    SAVE STATE;

SHOW PDBS;
