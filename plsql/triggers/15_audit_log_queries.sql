-- ============================================================
-- Script   : 15_audit_log_queries.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Audit log queries: every attempt, allowed or denied, with the user, the table, the operation and the reason
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

COLUMN changed_by FORMAT A15
COLUMN table_name FORMAT A14
COLUMN reason     FORMAT A90

-- 1. The latest 20 attempts
SELECT audit_id, TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS attempted_at, changed_by,
       table_name, action, result, SUBSTR(reason, 1, 90) AS reason
FROM audit_log
ORDER BY audit_id DESC
FETCH FIRST 20 ROWS ONLY;

-- 2. How many attempts were allowed and denied, per user
SELECT changed_by, result, COUNT(*) AS attempts
FROM audit_log
GROUP BY changed_by, result
ORDER BY changed_by, result;

-- 3. All denied attempts with the full reason
SELECT audit_id, TO_CHAR(changed_at, 'YYYY-MM-DD HH24:MI:SS') AS attempted_at, changed_by, reason
FROM audit_log
WHERE result = 'DENIED'
ORDER BY audit_id;

-- 4. Attempts per table and operation
SELECT table_name, action, result, COUNT(*) AS attempts
FROM audit_log
GROUP BY table_name, action, result
ORDER BY table_name, action, result;

-- 5. Attempts per day
SELECT TRUNC(changed_at) AS day, result, COUNT(*) AS attempts
FROM audit_log
GROUP BY TRUNC(changed_at), result
ORDER BY day, result;
