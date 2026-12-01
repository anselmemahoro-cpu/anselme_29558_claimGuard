-- ============================================================
-- Script   : 04_archive_log.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Check the archive log mode and enable ARCHIVELOG on the local installation
-- Run as   : Part A: any DBA user. Part B: SQL*Plus as SYSDBA on my own laptop only
-- ============================================================

-- ---------- Part A: check the current archive log mode ----------
SELECT name, log_mode, open_mode FROM v$database;
SELECT instance_name, archiver FROM v$instance;

-- Why archive logging cannot be enabled for a single PDB:
-- All PDBs in a container share ONE set of redo log files and ONE control
-- file, which belong to the CDB. Archiving copies those shared redo logs,
-- so ARCHIVELOG mode is a property of the whole CDB: it is set from
-- CDB$ROOT as SYSDBA and needs a restart of the entire CDB. A PDB simply
-- inherits the CDB's mode.

-- ---------- Part B: enable ARCHIVELOG (LOCAL installation only) ----------
-- Do NOT run this on the shared lab server. Run it in SQL*Plus
-- (command prompt: set ORACLE_SID=XE, then sqlplus / as sysdba),
-- because SQL Developer loses its connection during the restart.
SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

-- ---------- Part C: confirm ----------
SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST
SELECT name, open_mode FROM v$pdbs;
