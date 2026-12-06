-- ============================================================
-- Script   : 19_test_procedures.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test the five procedures with normal, edge-case and invalid inputs (expected versus actual)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- Every line below is one test: expected result, actual result and PASS or FAIL.
-- The script changes data only inside one transaction and ends with ROLLBACK,
-- so your data is exactly the same after the run.
DECLARE
  v_total  PLS_INTEGER := 0;
  v_passed PLS_INTEGER := 0;
  TYPE t_ids IS TABLE OF claim.claim_id%TYPE;
  v_c      t_ids;
  v_pol    policy.policy_number%TYPE;
  v_inc    incident.incident_id%TYPE;
  v_clm    claim.claim_id%TYPE;
  v_amount claim_payment.amount%TYPE;
  v_pay    claim_payment.payment_id%TYPE;
  v_err    VARCHAR2(30);

  PROCEDURE report (p_subprogram IN VARCHAR2, p_scenario IN VARCHAR2,
                    p_expected IN VARCHAR2, p_actual IN VARCHAR2)
  IS
    v_result VARCHAR2(4);
  BEGIN
    v_total := v_total + 1;
    IF p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN
      v_result := 'PASS';  v_passed := v_passed + 1;
    ELSE
      v_result := 'FAIL';
    END IF;
    DBMS_OUTPUT.PUT_LINE(LPAD(v_total, 2, '0') || ' | ' || RPAD(p_subprogram, 26) || ' | '
      || RPAD(p_scenario, 46) || ' | expected: ' || RPAD(NVL(p_expected, '-'), 11)
      || ' | actual: ' || RPAD(NVL(p_actual, '-'), 11) || ' | ' || v_result);
  END report;

  -- Runs a query that returns one value; an Oracle error comes back as 'ERR <code>'
  FUNCTION val (p_sql IN VARCHAR2) RETURN VARCHAR2
  IS
    v_value VARCHAR2(4000);
  BEGIN
    EXECUTE IMMEDIATE p_sql INTO v_value;
    RETURN v_value;
  EXCEPTION
    WHEN OTHERS THEN
      RETURN 'ERR ' || SQLCODE;
  END val;

  FUNCTION status_of (p_claim IN NUMBER) RETURN VARCHAR2 IS
  BEGIN
    RETURN val('SELECT claim_status FROM claim WHERE claim_id = ' || p_claim);
  END status_of;
BEGIN
  -- Test data: six REGISTERED claims and one active old policy
  SELECT claim_id BULK COLLECT INTO v_c FROM claim WHERE claim_status = 'REGISTERED'
  ORDER BY claim_id FETCH FIRST 6 ROWS ONLY;
  SELECT policy_number INTO v_pol FROM (SELECT policy_number FROM policy
         WHERE bind_date < DATE '2015-01-01' ORDER BY policy_number) WHERE ROWNUM = 1;

  -- ===== pr_register_claim =====
  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-15', 'Single Vehicle Collision', 'Front Collision', 'Minor Damage',
      'Police', 'NY', 'Columbus', '1 Test Street', 14, 1000, 2000, 3000, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'normal: valid incident and claim', 'no error', v_err);
  report('pr_register_claim', 'normal: both OUT IDs are returned', 'Y',
    CASE WHEN v_inc IS NOT NULL AND v_clm IS NOT NULL THEN 'Y' ELSE 'N' END);
  report('pr_register_claim', 'normal: new claim status', 'REGISTERED', status_of(v_clm));

  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-15', 'Single Vehicle Collision', 'Front Collision', 'Minor Damage',
      'Police', 'NY', 'Columbus', '1 Test Street', 14, 1000, 2000, 3000, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: same policy and date twice', 'ERR -20006', v_err);

  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-16', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '2 Test Street', 0, 0, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'edge: amounts 0, hour 0, no collision type', 'no error', v_err);

  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-17', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '3 Test Street', 10, -1, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: negative claim amount', 'ERR -20003', v_err);

  v_err := 'no error';
  BEGIN
    pr_register_claim(794731, DATE '2015-02-02', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '4 Test Street', 10, 0, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: policy not active on that date', 'ERR -20001', v_err);

  v_err := 'no error';
  BEGIN
    pr_register_claim(999999999, DATE '2015-06-18', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '5 Test Street', 10, 0, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: policy does not exist', 'ERR -20004', v_err);

  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-19', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', NULL, '6 Test Street', 10, 0, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: city is NULL', 'ERR -20005', v_err);

  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-20', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '7 Test Street', 25, 0, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: hour 25 (rule 0 to 23)', 'ERR -20005', v_err);
  report('pr_register_claim', 'rollback: nothing saved for that date', '0',
    val(q'[SELECT COUNT(*) FROM incident WHERE incident_date = DATE '2015-06-20']'));

  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-06-21', 'Vehicle Theft', 'Rear Collision', 'Minor Damage',
      'Police', 'NY', 'Columbus', '8 Test Street', 10, 0, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'invalid: theft with a collision type', 'ERR -20005', v_err);

  -- ===== pr_assess_claim =====
  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(1), 500); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'normal: assess 500 on a REGISTERED claim', 'no error', v_err);
  report('pr_assess_claim', 'normal: status becomes ASSESSED', 'ASSESSED', status_of(v_c(1)));
  report('pr_assess_claim', 'normal: assessed amount is stored', '500',
    val('SELECT TO_CHAR(assessed_amount) FROM claim WHERE claim_id = ' || v_c(1)));

  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(1), 500); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'invalid: claim already ASSESSED', 'ERR -20002', v_err);

  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(2), fn_claim_total(v_c(2))); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'edge: exactly the amount claimed', 'no error', v_err);

  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(3), fn_claim_total(v_c(3)) + 1); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'edge: one unit above the amount claimed', 'ERR -20003', v_err);

  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(3), 0); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'edge: assessed amount 0', 'no error', v_err);

  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(4), -1); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'invalid: negative amount', 'ERR -20003', v_err);

  v_err := 'no error';
  BEGIN pr_assess_claim(v_c(4), NULL); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'invalid: amount is NULL', 'ERR -20005', v_err);

  v_err := 'no error';
  BEGIN pr_assess_claim(999999999, 100); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_assess_claim', 'invalid: claim does not exist', 'ERR -20004', v_err);

  -- ===== pr_decide_claim =====
  v_err := 'no error';
  BEGIN pr_decide_claim(v_c(1), 'Y', 'Damage confirmed by the assessor'); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'normal: approve an ASSESSED claim', 'no error', v_err);
  report('pr_decide_claim', 'normal: status becomes APPROVED', 'APPROVED', status_of(v_c(1)));

  v_err := 'no error';
  BEGIN pr_decide_claim(v_c(1), 'Y', 'again'); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'invalid: claim already APPROVED', 'ERR -20002', v_err);

  v_err := 'no error';
  BEGIN pr_decide_claim(v_c(2), 'N', '   '); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'invalid: rejection with a blank reason', 'ERR -20005', v_err);

  v_err := 'no error';
  BEGIN pr_decide_claim(v_c(2), 'X', 'unknown'); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'invalid: decision flag X', 'ERR -20005', v_err);

  v_err := 'no error';
  BEGIN pr_decide_claim(v_c(2), 'n', 'Not covered by the policy'); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'edge: lower-case n rejects with a reason', 'no error', v_err);
  report('pr_decide_claim', 'normal: status becomes REJECTED', 'REJECTED', status_of(v_c(2)));

  v_err := 'no error';
  BEGIN pr_decide_claim(v_c(6), 'Y', 'skip assessment'); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'invalid: claim not assessed yet', 'ERR -20002', v_err);

  v_err := 'no error';
  BEGIN pr_decide_claim(999999999, 'Y', 'x'); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_decide_claim', 'invalid: claim does not exist', 'ERR -20004', v_err);

  -- ===== pr_record_payment (claim v_c(1): APPROVED, payable 500) =====
  v_amount := 200;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(1), 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'normal: partial payment of 200', 'no error', v_err);
  report('pr_record_payment', 'normal: payment ID returned', 'Y', CASE WHEN v_pay IS NOT NULL THEN 'Y' ELSE 'N' END);
  report('pr_record_payment', 'normal: claim stays APPROVED', 'APPROVED', status_of(v_c(1)));
  report('pr_record_payment', 'normal: balance is now 300', '300',
    val('SELECT TO_CHAR(fn_claim_balance(' || v_c(1) || ')) FROM dual'));

  v_amount := 301;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(1), 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'edge: 301 when 300 is owed', 'ERR -20003', v_err);

  v_amount := NULL;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(1), 'MOBILE_MONEY', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'edge: NULL pays the full balance', 'no error', v_err);
  report('pr_record_payment', 'edge: IN OUT amount returns 300', '300', TO_CHAR(v_amount));
  report('pr_record_payment', 'normal: claim becomes PAID', 'PAID', status_of(v_c(1)));

  v_amount := 10;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(1), 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'invalid: claim already PAID', 'ERR -20002', v_err);

  v_amount := 10;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(6), 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'invalid: claim not approved (REGISTERED)', 'ERR -20002', v_err);

  pr_assess_claim(v_c(5), 100);
  pr_decide_claim(v_c(5), 'Y', 'Approved for the payment tests');
  v_amount := 100;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(5), 'BITCOIN', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'invalid: payment method BITCOIN', 'ERR -20005', v_err);
  report('pr_record_payment', 'rollback: no payment row was saved', '0',
    val('SELECT COUNT(*) FROM claim_payment WHERE claim_id = ' || v_c(5)));
  report('pr_record_payment', 'rollback: claim still APPROVED', 'APPROVED', status_of(v_c(5)));

  v_amount := 0;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(5), 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'invalid: amount 0', 'ERR -20003', v_err);

  v_amount := -5;  v_err := 'no error';
  BEGIN pr_record_payment(v_c(5), 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'invalid: negative amount', 'ERR -20003', v_err);

  v_amount := 10;  v_err := 'no error';
  BEGIN pr_record_payment(999999999, 'CASH', v_amount, v_pay); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_record_payment', 'invalid: claim does not exist', 'ERR -20004', v_err);

  -- ===== pr_close_claim =====
  v_err := 'no error';
  BEGIN pr_close_claim(v_c(1)); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_close_claim', 'normal: close a PAID claim', 'no error', v_err);
  report('pr_close_claim', 'normal: status becomes CLOSED', 'CLOSED', status_of(v_c(1)));

  v_err := 'no error';
  BEGIN pr_close_claim(v_c(2)); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_close_claim', 'normal: close a REJECTED claim', 'no error', v_err);

  v_err := 'no error';
  BEGIN pr_close_claim(v_c(1)); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_close_claim', 'invalid: claim already CLOSED', 'ERR -20002', v_err);

  v_err := 'no error';
  BEGIN pr_close_claim(v_c(6)); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_close_claim', 'invalid: claim still REGISTERED', 'ERR -20002', v_err);

  v_err := 'no error';
  BEGIN pr_close_claim(NULL); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_close_claim', 'invalid: claim number is NULL', 'ERR -20005', v_err);

  v_err := 'no error';
  BEGIN pr_close_claim(999999999); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pr_close_claim', 'invalid: claim does not exist', 'ERR -20004', v_err);

  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Tests run: ' || v_total || '   Passed: ' || v_passed || '   Failed: ' || (v_total - v_passed));
  ROLLBACK;
END;
/
