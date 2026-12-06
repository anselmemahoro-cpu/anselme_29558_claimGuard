-- ============================================================
-- Script   : 18_test_functions.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test the four functions with normal, edge-case and invalid inputs (expected versus actual)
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
  v_claim  claim.claim_id%TYPE;
  v_small  claim.claim_id%TYPE;
  v_policy policy.policy_number%TYPE;
  v_bind   policy.bind_date%TYPE;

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

BEGIN
  -- Test data: an unpaid REGISTERED claim and an old policy
  SELECT MIN(claim_id) INTO v_claim FROM claim WHERE claim_status = 'REGISTERED';
  SELECT claim_id INTO v_small FROM (SELECT claim_id FROM claim
         ORDER BY injury_claim + property_claim + vehicle_claim, claim_id) WHERE ROWNUM = 1;
  SELECT policy_number, bind_date INTO v_policy, v_bind FROM (SELECT policy_number, bind_date FROM policy
         WHERE bind_date < DATE '2015-01-01' ORDER BY policy_number) WHERE ROWNUM = 1;

  -- ===== fn_claim_total =====
  report('fn_claim_total', 'normal: total of one claim',
    val('SELECT TO_CHAR(injury_claim + property_claim + vehicle_claim) FROM claim WHERE claim_id = ' || v_claim),
    val('SELECT TO_CHAR(fn_claim_total(' || v_claim || ')) FROM dual'));
  report('fn_claim_total', 'edge: the smallest claim in the table',
    val('SELECT TO_CHAR(MIN(injury_claim + property_claim + vehicle_claim)) FROM claim'),
    val('SELECT TO_CHAR(fn_claim_total(' || v_small || ')) FROM dual'));
  report('fn_claim_total', 'invalid: claim number is NULL', 'ERR -20005',
    val('SELECT fn_claim_total(NULL) FROM dual'));
  report('fn_claim_total', 'invalid: claim does not exist', 'ERR -20004',
    val('SELECT fn_claim_total(999999999) FROM dual'));

  -- ===== fn_is_policy_active =====
  report('fn_is_policy_active', 'normal: old policy on 2015-01-15', 'Y',
    val(q'[SELECT fn_is_policy_active(]' || v_policy || q'[, DATE '2015-01-15') FROM dual]'));
  report('fn_is_policy_active', 'edge: on the bind date itself', 'Y',
    val(q'[SELECT fn_is_policy_active(]' || v_policy || q'[, DATE ']' || TO_CHAR(v_bind, 'YYYY-MM-DD') || q'[') FROM dual]'));
  report('fn_is_policy_active', 'edge: the day before the bind date', 'N',
    val(q'[SELECT fn_is_policy_active(]' || v_policy || q'[, DATE ']' || TO_CHAR(v_bind - 1, 'YYYY-MM-DD') || q'[') FROM dual]'));
  report('fn_is_policy_active', 'real data: policy 794731 on 2015-02-02', 'N',
    val(q'[SELECT fn_is_policy_active(794731, DATE '2015-02-02') FROM dual]'));
  UPDATE policy SET expiry_date = bind_date + 365 WHERE policy_number = v_policy;
  report('fn_is_policy_active', 'edge: on the expiry date itself', 'Y',
    val(q'[SELECT fn_is_policy_active(]' || v_policy || q'[, DATE ']' || TO_CHAR(v_bind + 365, 'YYYY-MM-DD') || q'[') FROM dual]'));
  report('fn_is_policy_active', 'edge: the day after the expiry date', 'N',
    val(q'[SELECT fn_is_policy_active(]' || v_policy || q'[, DATE ']' || TO_CHAR(v_bind + 366, 'YYYY-MM-DD') || q'[') FROM dual]'));
  report('fn_is_policy_active', 'invalid: policy number is NULL', 'ERR -20005',
    val('SELECT fn_is_policy_active(NULL, SYSDATE) FROM dual'));
  report('fn_is_policy_active', 'invalid: policy does not exist', 'ERR -20004',
    val('SELECT fn_is_policy_active(999999999, SYSDATE) FROM dual'));

  -- ===== fn_policy_cover =====
  report('fn_policy_cover', 'normal: cover of one policy',
    val('SELECT TO_CHAR(csl_per_accident * 1000) FROM policy WHERE policy_number = ' || v_policy),
    val('SELECT TO_CHAR(fn_policy_cover(' || v_policy || ')) FROM dual'));
  report('fn_policy_cover', 'edge: the policy with the smallest cover',
    val('SELECT TO_CHAR(MIN(csl_per_accident) * 1000) FROM policy'),
    val('SELECT TO_CHAR(fn_policy_cover(policy_number)) FROM policy WHERE csl_per_accident = (SELECT MIN(csl_per_accident) FROM policy) FETCH FIRST 1 ROW ONLY'));
  report('fn_policy_cover', 'invalid: policy number is NULL', 'ERR -20005',
    val('SELECT fn_policy_cover(NULL) FROM dual'));
  report('fn_policy_cover', 'invalid: policy does not exist', 'ERR -20004',
    val('SELECT fn_policy_cover(999999999) FROM dual'));

  -- ===== fn_claim_balance =====
  report('fn_claim_balance', 'normal: unassessed claim, nothing paid',
    val('SELECT TO_CHAR(LEAST(c.injury_claim + c.property_claim + c.vehicle_claim, p.csl_per_accident * 1000)) '
        || 'FROM claim c JOIN incident i ON i.incident_id = c.incident_id '
        || 'JOIN policy p ON p.policy_number = i.policy_number WHERE c.claim_id = ' || v_claim),
    val('SELECT TO_CHAR(fn_claim_balance(' || v_claim || ')) FROM dual'));
  UPDATE claim SET assessed_amount = 1000 WHERE claim_id = v_claim;
  report('fn_claim_balance', 'edge: assessed amount 1000, nothing paid', '1000',
    val('SELECT TO_CHAR(fn_claim_balance(' || v_claim || ')) FROM dual'));
  INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method) VALUES (v_claim, SYSDATE, 400, 'CASH');
  report('fn_claim_balance', 'normal: after a payment of 400', '600',
    val('SELECT TO_CHAR(fn_claim_balance(' || v_claim || ')) FROM dual'));
  INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method) VALUES (v_claim, SYSDATE, 600, 'CASH');
  report('fn_claim_balance', 'edge: fully paid (balance exactly 0)', '0',
    val('SELECT TO_CHAR(fn_claim_balance(' || v_claim || ')) FROM dual'));
  INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method) VALUES (v_claim, SYSDATE, 50, 'CASH');
  report('fn_claim_balance', 'edge: overpaid, balance never below 0', '0',
    val('SELECT TO_CHAR(fn_claim_balance(' || v_claim || ')) FROM dual'));
  report('fn_claim_balance', 'invalid: claim number is NULL', 'ERR -20005',
    val('SELECT fn_claim_balance(NULL) FROM dual'));
  report('fn_claim_balance', 'invalid: claim does not exist', 'ERR -20004',
    val('SELECT fn_claim_balance(999999999) FROM dual'));

  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Tests run: ' || v_total || '   Passed: ' || v_passed || '   Failed: ' || (v_total - v_passed));
  ROLLBACK;
END;
/
