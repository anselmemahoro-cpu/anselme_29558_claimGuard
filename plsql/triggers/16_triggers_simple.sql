-- ============================================================
-- Script   : 16_triggers_simple.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Simple triggers: one BEFORE statement trigger on each protected table blocks INSERT, UPDATE and DELETE on weekdays and holidays and logs every attempt
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

-- RUN THIS SCRIPT ONLY AFTER YOU HAVE FINISHED ALL THE PHASE V TESTS AND SCREENSHOTS.
-- From now on, changes to these tables are refused on weekdays. To test on a weekday, first run:
--   EXEC pkg_calendar.set_test_date(DATE '2026-12-12');   (a Saturday)
--   and at the end:  EXEC pkg_calendar.clear_test_date;

CREATE OR REPLACE TRIGGER trg_incident_calendar_rule
BEFORE INSERT OR UPDATE OR DELETE ON incident
DECLARE
  v_operation VARCHAR2(6);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  pr_enforce_calendar_rule('INCIDENT', v_operation);
END trg_incident_calendar_rule;
/
SHOW ERRORS TRIGGER trg_incident_calendar_rule

CREATE OR REPLACE TRIGGER trg_policy_calendar_rule
BEFORE INSERT OR UPDATE OR DELETE ON policy
DECLARE
  v_operation VARCHAR2(6);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  pr_enforce_calendar_rule('POLICY', v_operation);
END trg_policy_calendar_rule;
/
SHOW ERRORS TRIGGER trg_policy_calendar_rule

CREATE OR REPLACE TRIGGER trg_insured_calendar_rule
BEFORE INSERT OR UPDATE OR DELETE ON insured
DECLARE
  v_operation VARCHAR2(6);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  pr_enforce_calendar_rule('INSURED', v_operation);
END trg_insured_calendar_rule;
/
SHOW ERRORS TRIGGER trg_insured_calendar_rule

CREATE OR REPLACE TRIGGER trg_vehicle_calendar_rule
BEFORE INSERT OR UPDATE OR DELETE ON vehicle
DECLARE
  v_operation VARCHAR2(6);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  pr_enforce_calendar_rule('VEHICLE', v_operation);
END trg_vehicle_calendar_rule;
/
SHOW ERRORS TRIGGER trg_vehicle_calendar_rule

CREATE OR REPLACE TRIGGER trg_claim_payment_calendar_rule
BEFORE INSERT OR UPDATE OR DELETE ON claim_payment
DECLARE
  v_operation VARCHAR2(6);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  pr_enforce_calendar_rule('CLAIM_PAYMENT', v_operation);
END trg_claim_payment_calendar_rule;
/
SHOW ERRORS TRIGGER trg_claim_payment_calendar_rule
