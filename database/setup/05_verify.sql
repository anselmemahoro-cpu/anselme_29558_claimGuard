-- ============================================================
-- Script   : 05_verify.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Verify the PDB, the admin user, the tablespaces and the archive log mode
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 200
SET SQLFORMAT ansiconsole
COLUMN file_name FORMAT A85
COLUMN tablespace_name FORMAT A15

-- Evidence: date, time, user and PDB
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_at,
       USER AS db_user,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name
FROM dual;

-- 1. The PDB exists and is open
SELECT name, open_mode FROM v$pdbs;

-- 2. Default and temporary tablespace of the admin user
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users WHERE username = 'ANSELME_ADMIN';

-- 3. Each tablespace: size, autoextend, increment and maximum size
SELECT f.tablespace_name, f.file_name,
       ROUND(f.bytes / 1024 / 1024)    AS size_mb,
       f.autoextensible                AS autoextend,
       ROUND(f.increment_by * t.block_size / 1024 / 1024) AS next_mb,
       ROUND(f.maxbytes / 1024 / 1024) AS max_mb
FROM dba_data_files f
JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE f.tablespace_name IN ('CLAIM_DATA', 'CLAIM_IDX')
UNION ALL
SELECT f.tablespace_name, f.file_name,
       ROUND(f.bytes / 1024 / 1024),
       f.autoextensible,
       ROUND(f.increment_by * t.block_size / 1024 / 1024),
       ROUND(f.maxbytes / 1024 / 1024)
FROM dba_temp_files f
JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE f.tablespace_name = 'CLAIM_TEMP';

-- 4. Archive log mode of the database
SELECT name, log_mode FROM v$database;
