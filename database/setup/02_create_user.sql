-- ============================================================
-- Script   : 02_create_user.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Create the PDB admin user and grant the DBA role
-- Run as   : SYS AS SYSDBA
-- ============================================================

ALTER SESSION SET CONTAINER = wed_29558_anselme_claim_db;
SHOW CON_NAME;

-- Lab-only convention: password = first name (never do this on a real system)
CREATE USER anselme_admin IDENTIFIED BY anselme;

GRANT DBA TO anselme_admin;

SELECT username, account_status, created
FROM dba_users WHERE username = 'ANSELME_ADMIN';

SELECT grantee, granted_role
FROM dba_role_privs WHERE grantee = 'ANSELME_ADMIN';