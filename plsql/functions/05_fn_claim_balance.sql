-- ============================================================
-- Script   : 05_fn_claim_balance.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Function: calculate how much is still owed on a claim (payable amount minus payments already made)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE FUNCTION fn_claim_balance (
  p_claim_id IN claim.claim_id%TYPE
) RETURN NUMBER
IS
  v_payable NUMBER;   -- assessed amount, or the amount claimed if not assessed yet
  v_cover   NUMBER;   -- what the policy pays for one accident
  v_paid    NUMBER;   -- payments already made on this claim
BEGIN
  IF p_claim_id IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The claim number is required.');
  END IF;

  SELECT NVL(c.assessed_amount, c.injury_claim + c.property_claim + c.vehicle_claim),
         p.csl_per_accident * pkg_claim.c_cover_multiplier
  INTO   v_payable, v_cover
  FROM   claim c
  JOIN   incident i ON i.incident_id   = c.incident_id
  JOIN   policy   p ON p.policy_number = i.policy_number
  WHERE  c.claim_id = p_claim_id;

  SELECT NVL(SUM(amount), 0) INTO v_paid
  FROM   claim_payment
  WHERE  claim_id = p_claim_id;

  -- Never more than the cover, and never below zero
  RETURN GREATEST(LEAST(v_payable, v_cover) - v_paid, 0);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Claim ' || p_claim_id || ' does not exist.');
END fn_claim_balance;
/
SHOW ERRORS FUNCTION fn_claim_balance
