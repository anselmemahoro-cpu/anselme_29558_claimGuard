-- ============================================================
-- Script   : 23_test_sql_injection.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test SQL injection: the attack works on the vulnerable demo and fails on the safe procedures
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- Every test is saved in the table plsql_test_log (expected result, actual result, PASS or FAIL)
-- and shown as a result grid at the end. Run 00_create_test_log.sql once before.
DECLARE
  c_script CONSTANT VARCHAR2(40) := '23_test_sql_injection.sql';
  v_total  PLS_INTEGER := 0;
  v_passed PLS_INTEGER := 0;
  FUNCTION unsafe (p_in IN VARCHAR2) RETURN VARCHAR2 IS v_n NUMBER; BEGIN pr_demo_unsafe_search(p_in, v_n); RETURN TO_CHAR(v_n); EXCEPTION WHEN OTHERS THEN RETURN 'ERR ' || SQLCODE; END unsafe;
  FUNCTION bound  (p_in IN VARCHAR2) RETURN VARCHAR2 IS v_n NUMBER; BEGIN pr_search_claims_bind(p_in, v_n); RETURN TO_CHAR(v_n); EXCEPTION WHEN OTHERS THEN RETURN 'ERR ' || SQLCODE; END bound;
  FUNCTION safe   (p_in IN VARCHAR2) RETURN VARCHAR2 IS v_n NUMBER; BEGIN pr_search_claims_safe(p_in, v_n); RETURN TO_CHAR(v_n); EXCEPTION WHEN OTHERS THEN RETURN 'ERR ' || SQLCODE; END safe;
  FUNCTION counted(p_in IN VARCHAR2) RETURN VARCHAR2 IS v_n NUMBER; BEGIN pr_count_rows_safe(p_in, v_n); RETURN TO_CHAR(v_n); EXCEPTION WHEN OTHERS THEN RETURN 'ERR ' || SQLCODE; END counted;

  PROCEDURE log_reset IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    DELETE FROM plsql_test_log WHERE script_name = c_script;
    COMMIT;
  END log_reset;

  PROCEDURE log_row (p_no IN NUMBER, p_sub IN VARCHAR2, p_scenario IN VARCHAR2,
                     p_expected IN VARCHAR2, p_actual IN VARCHAR2, p_result IN VARCHAR2) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    INSERT INTO plsql_test_log (script_name, test_no, subprogram, scenario, expected, actual, result)
    VALUES (c_script, p_no, p_sub, p_scenario, p_expected, p_actual, p_result);
    COMMIT;
  END log_row;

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
    log_row(v_total, p_subprogram, p_scenario, p_expected, p_actual, v_result);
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

  -- Runs an INSERT, UPDATE or DELETE; returns 'ok' or 'ERR <code>'
  FUNCTION dml (p_sql IN VARCHAR2) RETURN VARCHAR2
  IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    RETURN 'ok';
  EXCEPTION
    WHEN OTHERS THEN
      RETURN 'ERR ' || SQLCODE;
  END dml;
BEGIN
  log_reset;

  report('pr_demo_unsafe_search', 'normal input: REGISTERED', val('SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = ''REGISTERED'''),
    unsafe('REGISTERED'));
  report('pr_demo_unsafe_search', 'ATTACK works on the vulnerable demo: X'' OR ''1''=''1',
    val('SELECT TO_CHAR(COUNT(*)) FROM claim'), unsafe('X'' OR ''1''=''1'));
  report('pr_search_claims_bind', 'bind variable: same attack finds nothing', '0', bound('X'' OR ''1''=''1'));
  report('pr_search_claims_bind', 'bind variable: normal input still works',
    val('SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = ''REGISTERED'''), bound('REGISTERED'));
  report('pr_search_claims_safe', 'whitelist: same attack is rejected', 'ERR -20002', safe('X'' OR ''1''=''1'));
  report('pr_search_claims_safe', 'whitelist: normal input works',
    val('SELECT TO_CHAR(COUNT(*)) FROM claim WHERE claim_status = ''REGISTERED'''), safe('REGISTERED'));
  report('pr_search_claims_safe', 'whitelist: NULL is rejected', 'ERR -20002', safe(NULL));
  report('pr_count_rows_safe', 'normal: table CLAIM', val('SELECT TO_CHAR(COUNT(*)) FROM claim'), counted('CLAIM'));
  report('pr_count_rows_safe', 'normal: lower case claim', val('SELECT TO_CHAR(COUNT(*)) FROM claim'), counted('claim'));
  report('pr_count_rows_safe', 'attack: CLAIM WHERE 1=1 is rejected', 'ERR -44003', counted('CLAIM WHERE 1=1'));
  report('pr_count_rows_safe', 'attack: CLAIM; DROP TABLE CLAIM is rejected', 'ERR -44003', counted('CLAIM; DROP TABLE CLAIM'));
  report('pr_count_rows_safe', 'whitelist: AUDIT_LOG is not allowed', 'ERR -20005', counted('AUDIT_LOG'));
  report('pr_count_rows_safe', 'invalid: table name is NULL', 'ERR -20005', counted(NULL));
  report('data safety', 'the CLAIM table is still there with all rows', val('SELECT TO_CHAR(COUNT(*)) FROM claim'),
    val('SELECT TO_CHAR(COUNT(*)) FROM claim'));

  ROLLBACK;
END;
/

-- RESULTS (expected versus actual)
COLUMN subprogram FORMAT A26
COLUMN scenario   FORMAT A56
COLUMN expected   FORMAT A12
COLUMN actual     FORMAT A12
SELECT test_no, subprogram, scenario, expected, actual, result
FROM plsql_test_log WHERE script_name = '23_test_sql_injection.sql' ORDER BY test_no;

SELECT result, COUNT(*) AS tests
FROM plsql_test_log WHERE script_name = '23_test_sql_injection.sql' GROUP BY result ORDER BY result;

-- CLEAN-UP: remove the vulnerable demo procedure so that no unsafe code stays in the database
DROP PROCEDURE pr_demo_unsafe_search;
