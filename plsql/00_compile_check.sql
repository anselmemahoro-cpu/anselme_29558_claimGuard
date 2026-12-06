-- ============================================================
-- Script   : 00_compile_check.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Prove that every PL/SQL object compiled without errors (run after each group of scripts)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 200
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- Every PL/SQL object and its status (all must be VALID)
COLUMN object_name FORMAT A30
SELECT object_type, object_name, status
FROM user_objects
WHERE object_type IN ('PACKAGE','PACKAGE BODY','PROCEDURE','FUNCTION','TRIGGER')
ORDER BY object_type, object_name;

-- Compilation errors (expected: no rows)
COLUMN text FORMAT A100
SELECT name, type, line, position, text FROM user_errors ORDER BY name, type, sequence;

-- Number of invalid code objects (expected: 0)
SELECT COUNT(*) AS invalid_objects
FROM user_objects
WHERE object_type IN ('PACKAGE','PACKAGE BODY','PROCEDURE','FUNCTION','TRIGGER') AND status <> 'VALID';
