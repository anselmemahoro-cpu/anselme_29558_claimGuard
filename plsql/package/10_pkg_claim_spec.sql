-- ============================================================
-- Script   : 10_pkg_claim_spec.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Package specification of pkg_claim: constants, exceptions and public subprograms
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================
create or replace PACKAGE pkg_claim AS
  -- ---------- Business values (change them here, never inside the code) ----------
  c_cover_multiplier   CONSTANT NUMBER       := 1000;  -- csl values in the data are in thousands (500 = 500,000)
  c_small_claim_limit  CONSTANT NUMBER       := 5000;  -- claims up to this total are assessed automatically
  c_batch_size         CONSTANT PLS_INTEGER  := 100;   -- rows per BULK COLLECT batch

  -- Claim stages (same values as the CHECK constraint ck_claim_claim_status)
  c_status_registered  CONSTANT claim.claim_status%TYPE := 'REGISTERED';
  c_status_assessed    CONSTANT claim.claim_status%TYPE := 'ASSESSED';
  c_status_approved    CONSTANT claim.claim_status%TYPE := 'APPROVED';
  c_status_rejected    CONSTANT claim.claim_status%TYPE := 'REJECTED';
  c_status_paid        CONSTANT claim.claim_status%TYPE := 'PAID';
  c_status_closed      CONSTANT claim.claim_status%TYPE := 'CLOSED';

  -- ---------- Error codes (-20000 to -20999 are reserved for applications) ----------
  c_err_policy_inactive CONSTANT PLS_INTEGER := -20001;  -- policy not active on the incident date
  c_err_wrong_status    CONSTANT PLS_INTEGER := -20002;  -- the claim is not in the right stage
  c_err_bad_amount      CONSTANT PLS_INTEGER := -20003;  -- amount negative, too large or nothing owed
  c_err_not_found       CONSTANT PLS_INTEGER := -20004;  -- policy or claim does not exist
  c_err_bad_input       CONSTANT PLS_INTEGER := -20005;  -- missing or invalid value
  c_err_duplicate       CONSTANT PLS_INTEGER := -20006;  -- incident already recorded for that policy and date
  c_err_locked          CONSTANT PLS_INTEGER := -20008;  -- another user is changing the same claim

  -- ---------- User-defined exceptions (callers can catch them by name) ----------
  e_policy_inactive EXCEPTION;  PRAGMA EXCEPTION_INIT(e_policy_inactive, -20001);
  e_wrong_status    EXCEPTION;  PRAGMA EXCEPTION_INIT(e_wrong_status,    -20002);
  e_bad_amount      EXCEPTION;  PRAGMA EXCEPTION_INIT(e_bad_amount,      -20003);
  e_not_found       EXCEPTION;  PRAGMA EXCEPTION_INIT(e_not_found,       -20004);
  e_bad_input       EXCEPTION;  PRAGMA EXCEPTION_INIT(e_bad_input,       -20005);
  e_duplicate       EXCEPTION;  PRAGMA EXCEPTION_INIT(e_duplicate,       -20006);
  e_locked          EXCEPTION;  PRAGMA EXCEPTION_INIT(e_locked,          -20008);

  -- ---------- Public subprograms (bodies are in 11_pkg_claim_body.sql) ----------
  -- Assess every REGISTERED claim whose total is at most p_max_total, in batches.
  PROCEDURE auto_assess_small_claims (
    p_max_total      IN  NUMBER DEFAULT c_small_claim_limit,
    p_assessed_count OUT PLS_INTEGER);

  -- Count the claims in one stage.
  FUNCTION f_count_by_status (p_status IN claim.claim_status%TYPE) RETURN PLS_INTEGER;
END pkg_claim;
/
SHOW ERRORS PACKAGE pkg_claim
