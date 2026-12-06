-- ============================================================
-- Script   : 07_pr_assess_claim.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedure: the assessor sets the assessed amount; the claim moves from REGISTERED to ASSESSED (no COMMIT)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PROCEDURE pr_assess_claim (
  p_claim_id        IN claim.claim_id%TYPE,
  p_assessed_amount IN claim.assessed_amount%TYPE
)
IS
  v_status claim.claim_status%TYPE;
  v_policy incident.policy_number%TYPE;
  v_total  NUMBER;
  v_cover  NUMBER;
  e_row_busy EXCEPTION;  PRAGMA EXCEPTION_INIT(e_row_busy, -54);
BEGIN
  SAVEPOINT sp_assess_claim;

  IF p_claim_id IS NULL OR p_assessed_amount IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The claim number and the assessed amount are required.');
  END IF;
  IF p_assessed_amount < 0 THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount, 'The assessed amount cannot be negative.');
  END IF;

  -- Lock the claim row so nobody else changes it at the same time
  SELECT c.claim_status, i.policy_number
  INTO   v_status, v_policy
  FROM   claim c
  JOIN   incident i ON i.incident_id = c.incident_id
  WHERE  c.claim_id = p_claim_id
  FOR UPDATE OF c.claim_status NOWAIT;

  IF v_status <> pkg_claim.c_status_registered THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_wrong_status,
      'Only a REGISTERED claim can be assessed; claim ' || p_claim_id || ' is ' || v_status || '.');
  END IF;

  v_total := fn_claim_total(p_claim_id);
  v_cover := fn_policy_cover(v_policy);
  IF p_assessed_amount > v_total THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount,
      'The assessed amount (' || p_assessed_amount || ') cannot exceed the amount claimed (' || v_total || ').');
  END IF;
  IF p_assessed_amount > v_cover THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount,
      'The assessed amount (' || p_assessed_amount || ') cannot exceed the policy cover (' || v_cover || ').');
  END IF;

  UPDATE claim
  SET    assessed_amount = p_assessed_amount,
         claim_status    = pkg_claim.c_status_assessed
  WHERE  claim_id = p_claim_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_assess_claim;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Claim ' || p_claim_id || ' does not exist.');
  WHEN e_row_busy THEN
    ROLLBACK TO sp_assess_claim;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_locked, 'Another user is changing claim ' || p_claim_id || '. Try again in a moment.');
  WHEN pkg_claim.e_bad_input OR pkg_claim.e_bad_amount OR pkg_claim.e_wrong_status OR pkg_claim.e_not_found THEN
    ROLLBACK TO sp_assess_claim;
    RAISE;
  WHEN OTHERS THEN
    ROLLBACK TO sp_assess_claim;
    RAISE;
END pr_assess_claim;
/
SHOW ERRORS PROCEDURE pr_assess_claim
