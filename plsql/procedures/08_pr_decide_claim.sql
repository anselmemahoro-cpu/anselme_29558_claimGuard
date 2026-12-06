-- ============================================================
-- Script   : 08_pr_decide_claim.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedure: the manager approves or rejects an ASSESSED claim; a rejection needs a reason (no COMMIT)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PROCEDURE pr_decide_claim (
  p_claim_id IN claim.claim_id%TYPE,
  p_approve  IN VARCHAR2,                       -- Y = approve, N = reject
  p_reason   IN claim.decision_reason%TYPE
)
IS
  v_status     claim.claim_status%TYPE;
  v_new_status claim.claim_status%TYPE;
  e_row_busy EXCEPTION;  PRAGMA EXCEPTION_INIT(e_row_busy, -54);
BEGIN
  SAVEPOINT sp_decide_claim;

  IF p_claim_id IS NULL OR p_approve IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The claim number and the decision (Y or N) are required.');
  END IF;
  IF UPPER(p_approve) NOT IN ('Y', 'N') THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The decision must be Y (approve) or N (reject).');
  END IF;
  IF UPPER(p_approve) = 'N' AND TRIM(p_reason) IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'A rejection must have a reason.');
  END IF;

  SELECT claim_status INTO v_status
  FROM   claim
  WHERE  claim_id = p_claim_id
  FOR UPDATE NOWAIT;

  IF v_status <> pkg_claim.c_status_assessed THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_wrong_status,
      'Only an ASSESSED claim can be decided; claim ' || p_claim_id || ' is ' || v_status || '.');
  END IF;

  IF UPPER(p_approve) = 'Y' THEN
    v_new_status := pkg_claim.c_status_approved;
  ELSE
    v_new_status := pkg_claim.c_status_rejected;
  END IF;

  UPDATE claim
  SET    claim_status    = v_new_status,
         decision_date   = SYSDATE,
         decision_reason = p_reason
  WHERE  claim_id = p_claim_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_decide_claim;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Claim ' || p_claim_id || ' does not exist.');
  WHEN e_row_busy THEN
    ROLLBACK TO sp_decide_claim;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_locked, 'Another user is changing claim ' || p_claim_id || '. Try again in a moment.');
  WHEN pkg_claim.e_bad_input OR pkg_claim.e_wrong_status THEN
    ROLLBACK TO sp_decide_claim;
    RAISE;
  WHEN OTHERS THEN
    ROLLBACK TO sp_decide_claim;
    RAISE;
END pr_decide_claim;
/
SHOW ERRORS PROCEDURE pr_decide_claim
