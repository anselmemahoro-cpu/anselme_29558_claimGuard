-- ============================================================
-- Script   : 13_subqueries.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test queries with subqueries
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- 1. Scalar subquery: the ten largest claims that are above the average claim
SELECT c.claim_id, c.injury_claim + c.property_claim + c.vehicle_claim AS total_claim
FROM claim c
WHERE c.injury_claim + c.property_claim + c.vehicle_claim >
      (SELECT AVG(injury_claim + property_claim + vehicle_claim) FROM claim)
ORDER BY total_claim DESC
FETCH FIRST 10 ROWS ONLY;

-- 2. Subquery with EXISTS: long-standing customers (above average tenure) with a fraud-flagged claim
SELECT p.policy_number, ins.age, ins.months_as_customer
FROM policy p
JOIN insured ins ON ins.insured_id = p.insured_id
WHERE ins.months_as_customer > (SELECT AVG(months_as_customer) FROM insured)
  AND EXISTS (SELECT 1 FROM incident i JOIN claim c ON c.incident_id = i.incident_id
              WHERE i.policy_number = p.policy_number AND c.fraud_flag = 'Y')
ORDER BY ins.months_as_customer DESC
FETCH FIRST 10 ROWS ONLY;

-- 3. Correlated subquery: the largest claim of each incident type
SELECT i.incident_type, c.claim_id, c.injury_claim + c.property_claim + c.vehicle_claim AS largest_claim
FROM claim c JOIN incident i ON i.incident_id = c.incident_id
WHERE c.injury_claim + c.property_claim + c.vehicle_claim =
      (SELECT MAX(c2.injury_claim + c2.property_claim + c2.vehicle_claim)
       FROM claim c2 JOIN incident i2 ON i2.incident_id = c2.incident_id
       WHERE i2.incident_type = i.incident_type)
ORDER BY i.incident_type;

-- 4. WITH clause and subquery: car makes with more claims than the average make
WITH claims_by_make AS (
  SELECT mk.make_name, COUNT(*) AS claims
  FROM claim c
  JOIN incident i    ON i.incident_id = c.incident_id
  JOIN policy p      ON p.policy_number = i.policy_number
  JOIN vehicle v     ON v.vehicle_id = p.vehicle_id
  JOIN auto_model mo ON mo.model_id = v.model_id
  JOIN auto_make mk  ON mk.make_id = mo.make_id
  GROUP BY mk.make_name
)
SELECT make_name, claims
FROM claims_by_make
WHERE claims > (SELECT AVG(claims) FROM claims_by_make)
ORDER BY claims DESC;
