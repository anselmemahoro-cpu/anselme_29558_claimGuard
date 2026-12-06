-- ============================================================
-- Script   : 09_pr_record_payment.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedure: the finance officer pays an APPROVED claim; payment and status change succeed or fail together (no COMMIT)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PROCEDURE pr_record_payment (
  p_claim_id   IN     claim.claim_id%TYPE,
  p_method     IN     claim_payment.payment_method%TYPE,
  p_amount     IN OUT claim_payment.amount%TYPE,      -- NULL in = pay the full balance; amount actually paid out
  p_payment_id OUT    claim_payment.payment_id%TYPE
)
IS
  v_status  claim.claim_status%TYPE;
  v_balance NUMBER;
  e_row_busy       EXCEPTION;  PRAGMA EXCEPTION_INIT(e_row_busy, -54);
  e_check_violated EXCEPTION;  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
BEGIN
  SAVEPOINT sp_record_payment;
  p_payment_id := NULL;

  IF p_claim_id IS NULL OR p_method IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The claim number and the payment method are required.');
  END IF;

  SELECT claim_status INTO v_status
  FROM   claim
  WHERE  claim_id = p_claim_id
  FOR UPDATE NOWAIT;

  IF v_status <> pkg_claim.c_status_approved THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_wrong_status,
      'Only an APPROVED claim can be paid; claim ' || p_claim_id || ' is ' || v_status || '.');
  END IF;

  v_balance := fn_claim_balance(p_claim_id);
  IF v_balance <= 0 THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount, 'Nothing is owed on claim ' || p_claim_id || '.');
  END IF;

  IF p_amount IS NULL THEN
    p_amount := v_balance;                         -- pay everything that is owed
  ELSIF p_amount <= 0 THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount, 'A payment must be more than zero.');
  ELSIF p_amount > v_balance THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount,
      'The payment (' || p_amount || ') is more than the balance owed (' || v_balance || ').');
  END IF;

  -- Step 1: record the payment
  INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method)
  VALUES (p_claim_id, SYSDATE, p_amount, p_method)
  RETURNING payment_id INTO p_payment_id;

  -- Step 2: when nothing is owed any more, the claim becomes PAID
  IF p_amount = v_balance THEN
    UPDATE claim SET claim_status = pkg_claim.c_status_paid WHERE claim_id = p_claim_id;
  END IF;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Claim ' || p_claim_id || ' does not exist.');
  WHEN e_row_busy THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_locked, 'Another user is changing claim ' || p_claim_id || '. Try again in a moment.');
  WHEN e_check_violated THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input,
      'The payment method must be BANK_TRANSFER, MOBILE_MONEY, CASH or CHEQUE.');
  WHEN pkg_claim.e_bad_input OR pkg_claim.e_bad_amount OR pkg_claim.e_wrong_status OR pkg_claim.e_not_found THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE;
  WHEN OTHERS THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE;
END pr_record_payment;
/
SHOW ERRORS PROCEDURE pr_record_payment
