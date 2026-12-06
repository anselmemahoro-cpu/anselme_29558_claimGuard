-- ============================================================
-- Script   : 04_fn_policy_cover.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Function: look up the maximum amount a policy pays for one accident
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE FUNCTION fn_policy_cover (
  p_policy_number IN policy.policy_number%TYPE
) RETURN NUMBER
IS
  v_cover NUMBER;
BEGIN
  IF p_policy_number IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The policy number is required.');
  END IF;

  -- csl_per_accident is stored in thousands; the multiplier is a package constant
  SELECT csl_per_accident * pkg_claim.c_cover_multiplier
  INTO   v_cover
  FROM   policy
  WHERE  policy_number = p_policy_number;

  RETURN v_cover;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Policy ' || p_policy_number || ' does not exist.');
END fn_policy_cover;
/
SHOW ERRORS FUNCTION fn_policy_cover
