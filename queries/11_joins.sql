-- ============================================================
-- Script   : 11_joins.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test queries with joins
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- 1. Reporting join over 8 tables: the ten largest claims with insured, vehicle and incident
SELECT c.claim_id, p.policy_number, ins.age, o.occupation_name,
       mk.make_name || ' ' || mo.model_name AS vehicle,
       i.incident_date, i.incident_type, i.severity,
       c.injury_claim + c.property_claim + c.vehicle_claim AS total_claim,
       c.fraud_flag, c.claim_status
FROM claim c
JOIN incident i    ON i.incident_id = c.incident_id
JOIN policy p      ON p.policy_number = i.policy_number
JOIN insured ins   ON ins.insured_id = p.insured_id
JOIN occupation o  ON o.occupation_id = ins.occupation_id
JOIN vehicle v     ON v.vehicle_id = p.vehicle_id
JOIN auto_model mo ON mo.model_id = v.model_id
JOIN auto_make mk  ON mk.make_id = mo.make_id
ORDER BY total_claim DESC
FETCH FIRST 10 ROWS ONLY;

-- 2. LEFT JOIN: claims that have no payment yet (all of them until payments are recorded)
SELECT COUNT(*) AS claims_without_payment
FROM claim c
LEFT JOIN claim_payment pay ON pay.claim_id = c.claim_id
WHERE pay.payment_id IS NULL;

-- 3. LEFT JOIN: insured people without a hobby (0 now; used later to show the SET NULL rule)
SELECT ins.insured_id, ins.age
FROM insured ins
LEFT JOIN hobby h ON h.hobby_id = ins.hobby_id
WHERE h.hobby_id IS NULL;
