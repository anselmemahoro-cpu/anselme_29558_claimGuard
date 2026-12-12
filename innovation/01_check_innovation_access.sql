-- ============================================================
-- Script   : 01_check_innovation_access.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Before the live demo: show that the two database users the web app
--            uses exist and have ONLY the privileges they need (least privilege).
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================
SET LINESIZE 200
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb, SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 1. The users and their roles (expected: OFFICER1 ROLE_CLAIMS_OFFICER, AUDITOR1 ROLE_AUDITOR)
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee IN ('OFFICER1','AUDITOR1') ORDER BY grantee;

-- 2. What each role may touch (expected: EXECUTE on PR_REGISTER_CLAIM and SELECT on VW_CLAIM_REPORT for the officer;
--    SELECT on AUDIT_LOG and HOLIDAYS for the auditor). Nobody gets INSERT, UPDATE or DELETE on a table.
COLUMN grantee FORMAT A22
COLUMN table_name FORMAT A22
SELECT grantee, table_name, privilege FROM user_tab_privs_made
WHERE grantee IN ('ROLE_CLAIMS_OFFICER','ROLE_AUDITOR') ORDER BY grantee, table_name;

-- 3. Today as the rule sees it (OPEN = changes allowed, CLOSED = denied)
SELECT TO_CHAR(SYSDATE,'YYYY-MM-DD DY') AS today, fn_day_status(TRUNC(SYSDATE), TRUNC(SYSDATE)) AS rule_status FROM dual;
