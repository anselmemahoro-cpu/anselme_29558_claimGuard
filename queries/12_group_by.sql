-- ============================================================
-- Script   : 12_group_by.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test queries with GROUP BY
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- 1. Claims and amounts per incident type
SELECT i.incident_type, COUNT(*) AS claims,
       SUM(c.injury_claim + c.property_claim + c.vehicle_claim) AS total_claimed,
       ROUND(AVG(c.injury_claim + c.property_claim + c.vehicle_claim)) AS average_claim
FROM claim c JOIN incident i ON i.incident_id = c.incident_id
GROUP BY i.incident_type
ORDER BY total_claimed DESC;

-- 2. Share of claims flagged as fraud, per severity of the damage
SELECT i.severity, COUNT(*) AS claims,
       SUM(CASE WHEN c.fraud_flag = 'Y' THEN 1 ELSE 0 END) AS flagged,
       ROUND(100 * AVG(CASE WHEN c.fraud_flag = 'Y' THEN 1 ELSE 0 END), 1) AS flagged_percent
FROM claim c JOIN incident i ON i.incident_id = c.incident_id
GROUP BY i.severity
ORDER BY flagged_percent DESC;

-- 3. Policies and average premium per state (HAVING keeps states with at least 10 policies)
SELECT p.policy_state, COUNT(*) AS policies, ROUND(AVG(p.annual_premium), 2) AS average_premium
FROM policy p
GROUP BY p.policy_state
HAVING COUNT(*) >= 10
ORDER BY policies DESC;

-- 4. Incidents per month
SELECT TO_CHAR(i.incident_date, 'YYYY-MM') AS month, COUNT(*) AS incidents
FROM incident i
GROUP BY TO_CHAR(i.incident_date, 'YYYY-MM')
ORDER BY month;
