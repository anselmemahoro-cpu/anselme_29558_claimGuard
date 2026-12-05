-- ============================================================
-- Script   : 14_views.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Query each view and show that the protected views reject changes
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- 1. Reporting view (first 10 claims)
SELECT * FROM vw_claim_report ORDER BY claim_id FETCH FIRST 10 ROWS ONLY;

-- 2. Summary view
SELECT * FROM vw_claims_by_incident_type ORDER BY total_claimed DESC;

-- 3. Read-only view (the ten largest flagged claims)
SELECT * FROM vw_flagged_claims ORDER BY total_claim DESC FETCH FIRST 10 ROWS ONLY;

-- 4. Check-option view (first 10 registered claims)
SELECT * FROM vw_registered_claims ORDER BY claim_id FETCH FIRST 10 ROWS ONLY;

-- PROTECTION TESTS: both statements must be rejected
-- Expected: ORA-42399: cannot perform a DML operation on a read-only view
UPDATE vw_flagged_claims SET claim_status = 'PAID' WHERE claim_id = (SELECT MIN(claim_id) FROM vw_flagged_claims);

-- Expected: ORA-01402: view WITH CHECK OPTION where-clause violation
UPDATE vw_registered_claims SET claim_status = 'PAID' WHERE claim_id = 1;

ROLLBACK;
