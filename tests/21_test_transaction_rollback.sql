-- ============================================================
-- Script   : 21_test_transaction_rollback.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Prove that a transaction that fails part-way leaves the data unchanged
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
  v_pol    policy.policy_number%TYPE;
  v_inc    incident.incident_id%TYPE;
  v_clm    claim.claim_id%TYPE;
  v_err    VARCHAR2(30);
  v_inc0   VARCHAR2(30);
  v_clm0   VARCHAR2(30);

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
  SELECT policy_number INTO v_pol FROM (SELECT policy_number FROM policy
         WHERE bind_date < DATE '2015-01-01' ORDER BY policy_number) WHERE ROWNUM = 1;
  v_inc0 := val('SELECT TO_CHAR(COUNT(*)) FROM incident');
  v_clm0 := val('SELECT TO_CHAR(COUNT(*)) FROM claim');

  -- PROOF 1: failure part-way INSIDE a procedure.
  -- pr_register_claim inserts the incident first and the claim second. The claim amount below
  -- is too large for the column (ORA-01438), so the second insert fails AFTER the first succeeded.
  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-07-01', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '1 Rollback Street', 10, 99999999999, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'part-way failure: claim insert is too large', 'ERR -1438', v_err);
  report('pr_register_claim', 'part-way failure: incident count unchanged', v_inc0,
    val('SELECT TO_CHAR(COUNT(*)) FROM incident'));
  report('pr_register_claim', 'part-way failure: claim count unchanged', v_clm0,
    val('SELECT TO_CHAR(COUNT(*)) FROM claim'));
  report('pr_register_claim', 'part-way failure: OUT IDs are NULL', 'Y',
    CASE WHEN v_inc IS NULL AND v_clm IS NULL THEN 'Y' ELSE 'N' END);

  -- PROOF 2: a successful procedure, then the CALLER decides to roll back.
  v_err := 'no error';
  BEGIN
    pr_register_claim(v_pol, DATE '2015-07-02', 'Parked Car', NULL, 'Trivial Damage',
      'None', 'OH', 'Arlington', '2 Rollback Street', 10, 100, 0, 0, v_inc, v_clm);
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pr_register_claim', 'success: procedure completes', 'no error', v_err);
  report('pr_register_claim', 'success: incident count is one more', TO_CHAR(TO_NUMBER(v_inc0) + 1),
    val('SELECT TO_CHAR(COUNT(*)) FROM incident'));
  ROLLBACK;
  report('pr_register_claim', 'caller ROLLBACK: incident count restored', v_inc0,
    val('SELECT TO_CHAR(COUNT(*)) FROM incident'));
  report('pr_register_claim', 'caller ROLLBACK: claim count restored', v_clm0,
    val('SELECT TO_CHAR(COUNT(*)) FROM claim'));

  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Tests run: ' || v_total || '   Passed: ' || v_passed || '   Failed: ' || (v_total - v_passed));
  ROLLBACK;
END;
/
