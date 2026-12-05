-- ============================================================
-- Script   : 04_views.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Create four views: reporting, summary (GROUP BY), read-only and check-option
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;

-- 1. REPORTING VIEW: joins 8 tables into one readable row per claim
--    (for claims officers and managers who should not write joins by hand)
CREATE OR REPLACE VIEW vw_claim_report AS
SELECT c.claim_id, p.policy_number, ins.age, ins.sex, o.occupation_name,
       mk.make_name, mo.model_name, v.manufacture_year,
       i.incident_date, i.incident_type, i.severity, i.incident_city,
       c.injury_claim + c.property_claim + c.vehicle_claim AS total_claim,
       c.fraud_flag, c.claim_status
FROM claim c
JOIN incident i    ON i.incident_id = c.incident_id
JOIN policy p      ON p.policy_number = i.policy_number
JOIN insured ins   ON ins.insured_id = p.insured_id
JOIN occupation o  ON o.occupation_id = ins.occupation_id
JOIN vehicle v     ON v.vehicle_id = p.vehicle_id
JOIN auto_model mo ON mo.model_id = v.model_id
JOIN auto_make mk  ON mk.make_id = mo.make_id;

-- 2. SUMMARY VIEW (GROUP BY): totals per incident type, for management dashboards
CREATE OR REPLACE VIEW vw_claims_by_incident_type AS
SELECT i.incident_type,
       COUNT(*) AS claims,
       SUM(c.injury_claim + c.property_claim + c.vehicle_claim) AS total_claimed,
       ROUND(AVG(c.injury_claim + c.property_claim + c.vehicle_claim), 2) AS average_claim,
       SUM(CASE WHEN c.fraud_flag = 'Y' THEN 1 ELSE 0 END) AS flagged_claims
FROM claim c
JOIN incident i ON i.incident_id = c.incident_id
GROUP BY i.incident_type;

-- 3. PROTECTED VIEW with WITH READ ONLY: fraud-flagged claims for investigators.
--    READ ONLY was chosen because investigators must only look at this evidence;
--    nobody should be able to change or delete claims through it.
CREATE OR REPLACE VIEW vw_flagged_claims AS
SELECT claim_id, policy_number, incident_date, incident_type, severity, total_claim, claim_status
FROM vw_claim_report
WHERE fraud_flag = 'Y'
WITH READ ONLY CONSTRAINT ro_vw_flagged_claims;

-- 4. PROTECTED VIEW with WITH CHECK OPTION: claims that are still REGISTERED.
--    CHECK OPTION was chosen because officers may correct amounts here, but the
--    view must not let them move a claim to another status (only the PL/SQL
--    procedures of Phase V may do that).
CREATE OR REPLACE VIEW vw_registered_claims AS
SELECT claim_id, incident_id, injury_claim, property_claim, vehicle_claim, fraud_flag, claim_status
FROM claim
WHERE claim_status = 'REGISTERED'
WITH CHECK OPTION CONSTRAINT ck_vw_registered_claims;

SELECT view_name FROM user_views ORDER BY view_name;
