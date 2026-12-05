-- ============================================================
-- Script   : 10_validation.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Validate the loaded data: row counts, orphan rows and constraint status
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- 1. Row counts: what the cleaned staging data holds versus what the tables hold
--    OCCUPATION, HOBBY, AUTO_MAKE and AUTO_MODEL hold each DISTINCT value once,
--    so they have fewer rows than staging. The other tables hold one row per record.
COLUMN item FORMAT A15
SELECT 'STAGING RAW' AS item, (SELECT COUNT(*) FROM stg_insurance_claims) AS from_staging,
       (SELECT COUNT(*) FROM stg_clean) AS loaded, 0 AS difference FROM dual
UNION ALL SELECT 'OCCUPATION', s, t, s - t FROM (SELECT (SELECT COUNT(DISTINCT occupation_name) FROM stg_clean) AS s, (SELECT COUNT(*) FROM occupation) AS t FROM dual)
UNION ALL SELECT 'HOBBY', s, t, s - t FROM (SELECT (SELECT COUNT(DISTINCT hobby_name) FROM stg_clean) AS s, (SELECT COUNT(*) FROM hobby) AS t FROM dual)
UNION ALL SELECT 'AUTO_MAKE', s, t, s - t FROM (SELECT (SELECT COUNT(DISTINCT make_name) FROM stg_clean) AS s, (SELECT COUNT(*) FROM auto_make) AS t FROM dual)
UNION ALL SELECT 'AUTO_MODEL', s, t, s - t FROM (SELECT (SELECT COUNT(*) FROM (SELECT DISTINCT make_name, model_name FROM stg_clean)) AS s, (SELECT COUNT(*) FROM auto_model) AS t FROM dual)
UNION ALL SELECT 'VEHICLE', s, t, s - t FROM (SELECT (SELECT COUNT(*) FROM stg_clean) AS s, (SELECT COUNT(*) FROM vehicle) AS t FROM dual)
UNION ALL SELECT 'INSURED', s, t, s - t FROM (SELECT (SELECT COUNT(*) FROM stg_clean) AS s, (SELECT COUNT(*) FROM insured) AS t FROM dual)
UNION ALL SELECT 'POLICY', s, t, s - t FROM (SELECT (SELECT COUNT(*) FROM stg_clean) AS s, (SELECT COUNT(*) FROM policy) AS t FROM dual)
UNION ALL SELECT 'INCIDENT', s, t, s - t FROM (SELECT (SELECT COUNT(*) FROM stg_clean) AS s, (SELECT COUNT(*) FROM incident) AS t FROM dual)
UNION ALL SELECT 'CLAIM', s, t, s - t FROM (SELECT (SELECT COUNT(*) FROM stg_clean) AS s, (SELECT COUNT(*) FROM claim) AS t FROM dual);

-- 2. No child row is missing its parent (every count must be 0)
COLUMN foreign_key FORMAT A30
SELECT 'fk_auto_model_auto_make' AS foreign_key, COUNT(*) AS orphan_rows FROM auto_model c WHERE NOT EXISTS (SELECT 1 FROM auto_make p WHERE p.make_id = c.make_id)
UNION ALL SELECT 'fk_vehicle_auto_model', COUNT(*) FROM vehicle c WHERE NOT EXISTS (SELECT 1 FROM auto_model p WHERE p.model_id = c.model_id)
UNION ALL SELECT 'fk_insured_occupation', COUNT(*) FROM insured c WHERE NOT EXISTS (SELECT 1 FROM occupation p WHERE p.occupation_id = c.occupation_id)
UNION ALL SELECT 'fk_insured_hobby', COUNT(*) FROM insured c WHERE c.hobby_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM hobby p WHERE p.hobby_id = c.hobby_id)
UNION ALL SELECT 'fk_policy_insured', COUNT(*) FROM policy c WHERE NOT EXISTS (SELECT 1 FROM insured p WHERE p.insured_id = c.insured_id)
UNION ALL SELECT 'fk_policy_vehicle', COUNT(*) FROM policy c WHERE NOT EXISTS (SELECT 1 FROM vehicle p WHERE p.vehicle_id = c.vehicle_id)
UNION ALL SELECT 'fk_incident_policy', COUNT(*) FROM incident c WHERE NOT EXISTS (SELECT 1 FROM policy p WHERE p.policy_number = c.policy_number)
UNION ALL SELECT 'fk_claim_incident', COUNT(*) FROM claim c WHERE NOT EXISTS (SELECT 1 FROM incident p WHERE p.incident_id = c.incident_id)
UNION ALL SELECT 'fk_claim_payment_claim', COUNT(*) FROM claim_payment c WHERE NOT EXISTS (SELECT 1 FROM claim p WHERE p.claim_id = c.claim_id);

-- 3. All constraints are still ENABLED and VALIDATED (expected: one row, 118 constraints)
SELECT status, validated, COUNT(*) AS constraints FROM user_constraints GROUP BY status, validated;

-- 4. Constraints that are NOT enabled or NOT validated (expected: no rows)
SELECT constraint_name, table_name, status, validated
FROM user_constraints WHERE status <> 'ENABLED' OR validated <> 'VALIDATED';
