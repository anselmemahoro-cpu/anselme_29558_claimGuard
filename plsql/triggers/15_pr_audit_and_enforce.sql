-- ============================================================
-- Script   : 15_pr_audit_and_enforce.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedures: pr_log_attempt writes the audit row in its own transaction, pr_enforce_calendar_rule applies the rule and blocks forbidden actions
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

-- pr_log_attempt: writes one row in AUDIT_LOG. AUTONOMOUS_TRANSACTION means it commits on its own,
-- so the row is kept even when the statement that caused it is cancelled and rolled back.
CREATE OR REPLACE PROCEDURE pr_log_attempt (
  p_table     IN audit_log.table_name%TYPE,
  p_operation IN audit_log.action%TYPE,
  p_result    IN audit_log.result%TYPE,
  p_reason    IN audit_log.reason%TYPE,
  p_record_id IN audit_log.record_id%TYPE DEFAULT 'STATEMENT'
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO audit_log (table_name, record_id, action, changed_by, changed_at, result, reason)
  VALUES (p_table, p_record_id, p_operation, SYS_CONTEXT('USERENV', 'SESSION_USER'),
          SYSTIMESTAMP, p_result, SUBSTR(p_reason, 1, 200));
  COMMIT;
END pr_log_attempt;
/
SHOW ERRORS PROCEDURE pr_log_attempt

-- pr_enforce_calendar_rule: called by the triggers before every INSERT, UPDATE and DELETE
--   p_log_allowed: TRUE = log an ALLOWED attempt here; FALSE = the caller logs it later (compound trigger)
CREATE OR REPLACE PROCEDURE pr_enforce_calendar_rule (
  p_table       IN VARCHAR2,
  p_operation   IN VARCHAR2,
  p_log_allowed IN BOOLEAN DEFAULT TRUE
)
IS
  v_day    DATE := pkg_calendar.effective_date;
  v_status VARCHAR2(10);
  v_name   holidays.holiday_name%TYPE;
  v_msg    VARCHAR2(300);
BEGIN
  v_status := fn_day_status(v_day, v_day);

  IF v_status = 'OPEN' THEN
    IF p_log_allowed THEN
      pr_log_attempt(p_table, p_operation, 'ALLOWED', 'Weekend that is not a public holiday');
    END IF;
    RETURN;
  END IF;

  IF v_status = 'HOLIDAY' THEN
    v_name := fn_holiday_name(v_day, v_day);
    v_msg  := p_operation || ' on ' || p_table || ' is DENIED: ' || TO_CHAR(v_day, 'YYYY-MM-DD')
              || ' is a public holiday (' || v_name || ').';
  ELSE
    v_msg  := p_operation || ' on ' || p_table || ' is DENIED: ' || TO_CHAR(v_day, 'YYYY-MM-DD')
              || ' is a weekday (' || TO_CHAR(v_day, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH')
              || '). Changes are allowed only on weekends that are not public holidays.';
  END IF;

  pr_log_attempt(p_table, p_operation, 'DENIED', v_msg);   -- saved in its own transaction
  RAISE_APPLICATION_ERROR(-20101, v_msg);                  -- cancels the statement
END pr_enforce_calendar_rule;
/
SHOW ERRORS PROCEDURE pr_enforce_calendar_rule
