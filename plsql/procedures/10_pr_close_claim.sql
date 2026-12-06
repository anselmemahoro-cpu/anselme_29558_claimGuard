-- ============================================================
-- Script   : 10_pr_close_claim.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedure: close a PAID or REJECTED claim (no COMMIT)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PROCEDURE pr_close_claim (
  p_claim_id IN claim.claim_id%TYPE
)
IS
  v_status claim.claim_status%TYPE;
  e_row_busy EXCEPTION;  PRAGMA EXCEPTION_INIT(e_row_busy, -54);
BEGIN
  SAVEPOINT sp_close_claim;

  IF p_claim_id IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The claim number is required.');
  END IF;

  SELECT claim_status INTO v_status
  FROM   claim
  WHERE  claim_id = p_claim_id
  FOR UPDATE NOWAIT;

  IF v_status NOT IN (pkg_claim.c_status_paid, pkg_claim.c_status_rejected) THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_wrong_status,
      'Only a PAID or REJECTED claim can be closed; claim ' || p_claim_id || ' is ' || v_status || '.');
  END IF;

  UPDATE claim SET claim_status = pkg_claim.c_status_closed WHERE claim_id = p_claim_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_close_claim;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Claim ' || p_claim_id || ' does not exist.');
  WHEN e_row_busy THEN
    ROLLBACK TO sp_close_claim;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_locked, 'Another user is changing claim ' || p_claim_id || '. Try again in a moment.');
  WHEN pkg_claim.e_bad_input OR pkg_claim.e_wrong_status THEN
    ROLLBACK TO sp_close_claim;
    RAISE;
  WHEN OTHERS THEN
    ROLLBACK TO sp_close_claim;
    RAISE;
END pr_close_claim;
/
SHOW ERRORS PROCEDURE pr_close_claim
