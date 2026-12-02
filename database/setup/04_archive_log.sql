
-- ============================================================
-- Project: SolarPay
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311
-- ============================================================
-- Run from CDB$ROOT as SYSDBA.
-- Do not change the mode on the shared lab server.

-- ARCHIVELOG mode is configured at the Container Database (CDB) level.
-- All Pluggable Databases (PDBs) share the redo logging infrastructure
-- managed by their parent CDB. Therefore, ARCHIVELOG mode cannot be
-- independently enabled for an individual PDB.

-- Check current archive log configuration
ARCHIVE LOG LIST;

SELECT log_mode
FROM v$database;

-- Observed mode: NOARCHIVELOG.
-- Local installation only, and only when authorized:
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
