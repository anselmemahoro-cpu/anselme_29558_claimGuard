-- ============================================================
-- Script   : 22_test_calendar_rule.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Test the weekday and holiday rule, the functions, the triggers and the audit log (expected versus actual)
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
  c_script CONSTANT VARCHAR2(40) := '22_test_calendar_rule.sql';
  v_total  PLS_INTEGER := 0;
  v_passed PLS_INTEGER := 0;
  v_start TIMESTAMP := SYSTIMESTAMP;
  v_since VARCHAR2(100);
  v_claim claim.claim_id%TYPE;
  v_msg   VARCHAR2(500);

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

  SELECT MIN(claim_id) INTO v_claim FROM claim WHERE claim_status = 'REGISTERED';
  pkg_calendar.clear_test_date;

  -- ===== PART A: the functions (no data is changed) =====
  report('fn_day_status', 'weekday: Wednesday 2026-12-09', 'WEEKDAY',
    val(q'[SELECT fn_day_status(DATE '2026-12-09', DATE '2026-12-09') FROM dual]'));
  report('fn_day_status', 'edge: Friday 2026-12-11 is the last weekday', 'WEEKDAY',
    val(q'[SELECT fn_day_status(DATE '2026-12-11', DATE '2026-12-11') FROM dual]'));
  report('fn_day_status', 'edge: Saturday 2026-12-12 is open', 'OPEN',
    val(q'[SELECT fn_day_status(DATE '2026-12-12', DATE '2026-12-12') FROM dual]'));
  report('fn_day_status', 'weekend: Sunday 2026-12-13 is open', 'OPEN',
    val(q'[SELECT fn_day_status(DATE '2026-12-13', DATE '2026-12-13') FROM dual]'));
  report('fn_day_status', 'edge: Monday 2026-12-14 is a weekday again', 'WEEKDAY',
    val(q'[SELECT fn_day_status(DATE '2026-12-14', DATE '2026-12-14') FROM dual]'));
  report('fn_day_status', 'holiday on a weekend: Boxing Day 2026-12-26', 'HOLIDAY',
    val(q'[SELECT fn_day_status(DATE '2026-12-26', DATE '2026-12-26') FROM dual]'));
  report('fn_day_status', 'edge: Christmas is both Friday and holiday', 'HOLIDAY',
    val(q'[SELECT fn_day_status(DATE '2026-12-25', DATE '2026-12-25') FROM dual]'));
  report('fn_day_status', 'edge: last day of the year, a Thursday', 'WEEKDAY',
    val(q'[SELECT fn_day_status(DATE '2026-12-31', DATE '2026-12-31') FROM dual]'));
  report('fn_day_status', 'year end: 2027-01-02 seen from 2026-12-12', 'HOLIDAY',
    val(q'[SELECT fn_day_status(DATE '2027-01-02', DATE '2026-12-12') FROM dual]'));
  report('fn_day_status', 'edge: 2027-05-01 is too far ahead (not yet)', 'OPEN',
    val(q'[SELECT fn_day_status(DATE '2027-05-01', DATE '2026-12-12') FROM dual]'));
  report('fn_day_status', '2027-05-01 seen from 2027-04-20 (in window)', 'HOLIDAY',
    val(q'[SELECT fn_day_status(DATE '2027-05-01', DATE '2027-04-20') FROM dual]'));
  report('fn_holiday_name', 'name of the holiday on 2026-12-26', 'Boxing Day',
    val(q'[SELECT fn_holiday_name(DATE '2026-12-26', DATE '2026-12-26') FROM dual]'));
  report('fn_holiday_name', 'no holiday on 2026-12-12', NULL,
    val(q'[SELECT fn_holiday_name(DATE '2026-12-12', DATE '2026-12-12') FROM dual]'));
  pkg_calendar.set_test_date(DATE '2026-12-12');
  report('vw_upcoming_holidays', 'holidays of the next month (January 2027)', '2',
    val('SELECT TO_CHAR(COUNT(*)) FROM vw_upcoming_holidays'));

  -- ===== PART B: WEEKDAY (Wednesday 2026-12-09): everything is denied =====
  pkg_calendar.set_test_date(DATE '2026-12-09');
  report('INSERT on weekday', 'claim_payment: insert is denied', 'ERR -20101',
    dml('INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method) VALUES (' || v_claim || ', SYSDATE, 100, ''CASH'')'));
  report('UPDATE on weekday', 'claim: update is denied (compound trigger)', 'ERR -20101',
    dml('UPDATE claim SET decision_reason = ''x'' WHERE claim_id = ' || v_claim));
  report('DELETE on weekday', 'claim: delete is denied (compound trigger)', 'ERR -20101',
    dml('DELETE FROM claim WHERE claim_id = ' || v_claim));
  FOR t IN (SELECT 'incident' tn, 'incident_id' cn FROM dual UNION ALL
            SELECT 'policy', 'policy_number' FROM dual UNION ALL
            SELECT 'insured', 'insured_id' FROM dual UNION ALL
            SELECT 'vehicle', 'vehicle_id' FROM dual UNION ALL
            SELECT 'claim_payment', 'payment_id' FROM dual UNION ALL
            SELECT 'claim', 'claim_id' FROM dual) LOOP
    report('UPDATE on weekday', t.tn || ': update is denied (rule on every table)', 'ERR -20101',
      dml('UPDATE ' || t.tn || ' SET ' || t.cn || ' = ' || t.cn || ' WHERE 1 = 0'));
  END LOOP;
  BEGIN
    INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method)
    VALUES (v_claim, SYSDATE, 100, 'CASH');
  EXCEPTION
    WHEN OTHERS THEN v_msg := SQLERRM;
  END;
  report('Error message', 'the message says DENIED, weekday and the date', 'Y',
    CASE WHEN v_msg LIKE '%DENIED%' AND v_msg LIKE '%weekday%' AND v_msg LIKE '%2026-12-09%' THEN 'Y' ELSE 'N' END);
  report('Denied = cancelled', 'no payment was saved for the claim', '0',
    val('SELECT TO_CHAR(COUNT(*)) FROM claim_payment WHERE claim_id = ' || v_claim));

  -- ===== PART C: WEEKEND (Saturday 2026-12-12): allowed =====
  pkg_calendar.set_test_date(DATE '2026-12-12');
  report('INSERT on weekend', 'claim_payment: insert is allowed', 'ok',
    dml('INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method) VALUES (' || v_claim || ', SYSDATE, 100, ''CASH'')'));
  report('UPDATE on weekend', 'claim: update is allowed (compound trigger)', 'ok',
    dml('UPDATE claim SET decision_reason = ''weekend test'' WHERE claim_id = ' || v_claim));
  report('DELETE on weekend', 'claim_payment: delete is allowed', 'ok',
    dml('DELETE FROM claim_payment WHERE claim_id = ' || v_claim));

  -- ===== PART D: HOLIDAY (Boxing Day, a Saturday, 2026-12-26): denied =====
  pkg_calendar.set_test_date(DATE '2026-12-26');
  report('INSERT on holiday', 'claim_payment: insert is denied', 'ERR -20101',
    dml('INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method) VALUES (' || v_claim || ', SYSDATE, 100, ''CASH'')'));
  report('UPDATE on holiday', 'claim: update is denied', 'ERR -20101',
    dml('UPDATE claim SET decision_reason = ''x'' WHERE claim_id = ' || v_claim));
  pkg_calendar.clear_test_date;

  -- ===== PART E: the audit log (every attempt, with the user's name) =====
  v_since := 'TIMESTAMP ''' || TO_CHAR(v_start, 'YYYY-MM-DD HH24:MI:SS.FF6') || '''';
  report('audit_log', 'DENIED attempts recorded (10 + 2)', '12',
    val('SELECT TO_CHAR(COUNT(*)) FROM audit_log WHERE result = ''DENIED'' AND changed_at >= ' || v_since));
  report('audit_log', 'ALLOWED attempts recorded', '3',
    val('SELECT TO_CHAR(COUNT(*)) FROM audit_log WHERE result = ''ALLOWED'' AND changed_at >= ' || v_since));
  report('audit_log', 'every attempt carries the user name', '15',
    val('SELECT TO_CHAR(COUNT(*)) FROM audit_log WHERE changed_by = ''ANSELME_ADMIN'' AND changed_at >= ' || v_since));
  report('audit_log', 'every attempt has a reason', '0',
    val('SELECT TO_CHAR(COUNT(*)) FROM audit_log WHERE reason IS NULL AND changed_at >= ' || v_since));
  report('audit_log', 'compound trigger logged 1 row for the update', '1',
    val('SELECT TO_CHAR(COUNT(*)) FROM audit_log WHERE table_name = ''CLAIM'' AND result = ''ALLOWED'' '
        || 'AND reason LIKE ''1 row(s) changed%'' AND changed_at >= ' || v_since));
  report('audit_log', 'the log cannot be changed (trigger)', 'ERR -20103',
    dml('DELETE FROM audit_log'));

  ROLLBACK;
END;
/

-- RESULTS (expected versus actual)
COLUMN subprogram FORMAT A26
COLUMN scenario   FORMAT A56
COLUMN expected   FORMAT A12
COLUMN actual     FORMAT A12
SELECT test_no, subprogram, scenario, expected, actual, result
FROM plsql_test_log WHERE script_name = '22_test_calendar_rule.sql' ORDER BY test_no;

SELECT result, COUNT(*) AS tests
FROM plsql_test_log WHERE script_name = '22_test_calendar_rule.sql' GROUP BY result ORDER BY result;
