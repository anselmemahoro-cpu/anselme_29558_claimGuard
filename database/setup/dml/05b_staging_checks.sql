-- ============================================================
-- Script   : 05b_staging_checks.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Check that the staging table holds the whole raw file
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 200
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- Expected: 1000 rows, first row 1, last row 1000
SELECT COUNT(*) AS total_rows, MIN(stg_row_id) AS first_row, MAX(stg_row_id) AS last_row
FROM stg_insurance_claims;

-- Expected: 1000 distinct policy numbers (no duplicates in the raw file)
SELECT COUNT(DISTINCT policy_number) AS distinct_policies FROM stg_insurance_claims;

-- The first three records (compare with the CSV: 521585, 342868, 687698)
SELECT stg_row_id, policy_number, policy_bind_date, policy_csl, incident_date, auto_make, auto_model
FROM stg_insurance_claims WHERE stg_row_id <= 3 ORDER BY stg_row_id;

-- The empty last column must be empty in every row (expected 0)
SELECT COUNT(c39_empty) AS non_empty_c39 FROM stg_insurance_claims;
