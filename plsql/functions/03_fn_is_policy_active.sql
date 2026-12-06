-- ============================================================
-- Script   : 03_fn_is_policy_active.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Function: validate that a policy was active on a given date (Y or N)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE FUNCTION fn_is_policy_active (
  p_policy_number IN policy.policy_number%TYPE,
  p_on_date       IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2
IS
  v_bind_date   policy.bind_date%TYPE;
  v_expiry_date policy.expiry_date%TYPE;
BEGIN
  IF p_policy_number IS NULL OR p_on_date IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The policy number and the date are required.');
  END IF;

  SELECT bind_date, expiry_date
  INTO   v_bind_date, v_expiry_date
  FROM   policy
  WHERE  policy_number = p_policy_number;

  -- Active from the bind date; an empty expiry date means the policy has no end date yet
  IF TRUNC(p_on_date) >= TRUNC(v_bind_date)
     AND (v_expiry_date IS NULL OR TRUNC(p_on_date) <= TRUNC(v_expiry_date)) THEN
    RETURN 'Y';
  END IF;
  RETURN 'N';
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Policy ' || p_policy_number || ' does not exist.');
END fn_is_policy_active;
/
SHOW ERRORS FUNCTION fn_is_policy_active
