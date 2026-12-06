-- ============================================================
-- Script   : 02_fn_claim_total.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Function: calculate the total amount claimed (injury + property + vehicle)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE FUNCTION fn_claim_total (
  p_claim_id IN claim.claim_id%TYPE
) RETURN NUMBER
IS
  v_total NUMBER;
BEGIN
  IF p_claim_id IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The claim number is required.');
  END IF;

  SELECT injury_claim + property_claim + vehicle_claim
  INTO   v_total
  FROM   claim
  WHERE  claim_id = p_claim_id;

  RETURN v_total;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Claim ' || p_claim_id || ' does not exist.');
END fn_claim_total;
/
SHOW ERRORS FUNCTION fn_claim_total
