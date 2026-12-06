-- ============================================================
-- Script   : 01_rank_top_claims_per_type.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Window function RANK: the three largest claims in each incident type
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 200
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- BUSINESS QUESTION: Which claims are the largest within each kind of incident?
-- DECISION: The claims manager reviews the top-ranked claims first, because they carry the most money.
-- HOW TO READ IT: RANK() restarts at 1 for every incident type (PARTITION BY) and gives the same rank to equal amounts.
-- RESULT: Collisions carry the biggest claims (up to about 114,920), while theft and parked-car claims
--         stay below about 11,000, so collision claims deserve the closest review.
SELECT incident_type, rank_in_type, claim_id, policy_number, total_claim
FROM (
  SELECT i.incident_type, c.claim_id, p.policy_number,
         c.injury_claim + c.property_claim + c.vehicle_claim AS total_claim,
         RANK() OVER (PARTITION BY i.incident_type
                      ORDER BY c.injury_claim + c.property_claim + c.vehicle_claim DESC) AS rank_in_type
  FROM claim c
  JOIN incident i ON i.incident_id = c.incident_id
  JOIN policy p   ON p.policy_number = i.policy_number
)
WHERE rank_in_type <= 3
ORDER BY incident_type, rank_in_type, claim_id;
