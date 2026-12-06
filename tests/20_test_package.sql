-- ============================================================
-- Script   : 20_test_package.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test the package pkg_claim: bulk procedure, count function and the private function (expected versus actual)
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
  v_count PLS_INTEGER;
  v_err   VARCHAR2(30);
  v_expected VARCHAR2(30);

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
  -- ===== f_count_by_status =====
  report('pkg_claim.f_count', 'normal: number of REGISTERED claims',
    val(q'[SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = 'REGISTERED']'),
    val(q'[SELECT TO_CHAR(pkg_claim.f_count_by_status('REGISTERED')) FROM dual]'));
  report('pkg_claim.f_count', 'edge: a stage with no claims (CLOSED)',
    val(q'[SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = 'CLOSED']'),
    val(q'[SELECT TO_CHAR(pkg_claim.f_count_by_status('CLOSED')) FROM dual]'));
  report('pkg_claim.f_count', 'invalid: unknown stage FINISHED', 'ERR -20002',
    val(q'[SELECT pkg_claim.f_count_by_status('FINISHED') FROM dual]'));
  report('pkg_claim.f_count', 'invalid: stage is NULL', 'ERR -20002',
    val('SELECT pkg_claim.f_count_by_status(NULL) FROM dual'));

  -- ===== auto_assess_small_claims =====
  v_expected := val('SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = ''REGISTERED'' '
                    || 'AND injury_claim + property_claim + vehicle_claim <= 5000');
  v_err := 'no error';
  BEGIN pkg_claim.auto_assess_small_claims(5000, v_count); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pkg_claim.auto_assess', 'normal: runs without error', 'no error', v_err);
  report('pkg_claim.auto_assess', 'normal: claims assessed (limit 5000)', v_expected, TO_CHAR(v_count));
  report('pkg_claim.auto_assess', 'normal: none of them is still REGISTERED', '0',
    val('SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = ''REGISTERED'' '
        || 'AND injury_claim + property_claim + vehicle_claim <= 5000'));

  BEGIN pkg_claim.auto_assess_small_claims(5000, v_count); EXCEPTION WHEN OTHERS THEN v_count := -1; END;
  report('pkg_claim.auto_assess', 'edge: second run finds nothing left', '0', TO_CHAR(v_count));

  BEGIN pkg_claim.auto_assess_small_claims(0, v_count); EXCEPTION WHEN OTHERS THEN v_count := -1; END;
  report('pkg_claim.auto_assess', 'edge: limit 0 (smallest claim is 100)', '0', TO_CHAR(v_count));

  v_err := 'no error';
  BEGIN pkg_claim.auto_assess_small_claims(-1, v_count); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pkg_claim.auto_assess', 'invalid: negative limit', 'ERR -20003', v_err);

  v_err := 'no error';
  BEGIN pkg_claim.auto_assess_small_claims(NULL, v_count); EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE; END;
  report('pkg_claim.auto_assess', 'invalid: limit is NULL', 'ERR -20003', v_err);

  -- ===== private function: cannot be called from outside the package =====
  v_err := 'no error';
  BEGIN
    EXECUTE IMMEDIATE q'[BEGIN IF pkg_claim.is_valid_status('PAID') THEN NULL; END IF; END;]';
  EXCEPTION WHEN OTHERS THEN v_err := 'ERR ' || SQLCODE;
  END;
  report('pkg_claim.is_valid_status', 'private: not callable from outside', 'ERR -6550', v_err);

  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Tests run: ' || v_total || '   Passed: ' || v_passed || '   Failed: ' || (v_total - v_passed));
  ROLLBACK;
END;
/
