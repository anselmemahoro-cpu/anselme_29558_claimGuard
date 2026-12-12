-- ============================================================
-- Script   : 24_test_privileges_officer1.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Show that a user without the required privileges is blocked (run in the officer1 connection, one statement at a time or with F5)
-- Run as   : officer1, connected to wed_29558_anselme_claim_db
-- ============================================================

SET FEEDBACK ON
PROMPT === Who am I? ===
SELECT USER AS db_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;

PROMPT === 1. No direct access to the tables (expected: ORA-00942) ===
SELECT COUNT(*) FROM anselme_admin.claim;
DELETE FROM anselme_admin.claim_payment;
SELECT COUNT(*) FROM anselme_admin.audit_log;

PROMPT === 2. The role gives access to one report (expected: 1000) ===
SELECT COUNT(*) AS claims_visible FROM anselme_admin.vw_claim_report;

PROMPT === 3. A procedure that was not granted (expected: PLS-00201 identifier must be declared) ===
BEGIN
  anselme_admin.pr_decide_claim(1001, 'Y', 'not my job');
END;
/

PROMPT === 4. Changing the rule's test date is not allowed (expected: PLS-00201) ===
BEGIN
  anselme_admin.pkg_calendar.set_test_date(DATE '2026-12-12');
END;
/

PROMPT === 5. A granted procedure is still stopped by the weekday rule (expected on a weekday: ORA-20101 DENIED) ===
DECLARE
  v_incident NUMBER;
  v_claim    NUMBER;
BEGIN
  anselme_admin.pr_register_claim(521585, DATE '2015-08-01', 'Parked Car', NULL, 'Trivial Damage',
    'None', 'OH', 'Arlington', '1 Officer Street', 10, 0, 0, 0, v_incident, v_claim);
END;
/
ROLLBACK;
