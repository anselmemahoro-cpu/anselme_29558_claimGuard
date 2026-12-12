-- ============================================================
-- Script   : 04_cleanup_demo_claims.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Remove the claims registered through the web app with the DEMO values
--            (location '1 Demo Street'). Deleting the incident also deletes its claim
--            (ON DELETE CASCADE). Allowed only on a weekend that is not a holiday: the
--            Phase VI trigger applies to this script too. Run it after the demo.
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================
SELECT COUNT(*) AS demo_incidents_before FROM incident WHERE incident_location = '1 Demo Street';
DELETE FROM incident WHERE incident_location = '1 Demo Street';
COMMIT;
SELECT (SELECT COUNT(*) FROM incident) AS incidents, (SELECT COUNT(*) FROM claim) AS claims FROM dual;  -- expected 1000 and 1000
