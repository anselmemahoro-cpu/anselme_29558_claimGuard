-- ============================================================
-- Script   : 13_pkg_calendar.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Package pkg_calendar: the date the rule uses, with a TEST override so weekend and holiday behaviour can be tested on a normal weekday
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PACKAGE pkg_calendar AS
  -- TESTING ONLY: pretend that today is p_date. It lasts for the current session only.
  PROCEDURE set_test_date (p_date IN DATE);
  -- Go back to the real date.
  PROCEDURE clear_test_date;
  -- The date used by the rule: the test date if one is set, otherwise today.
  FUNCTION effective_date RETURN DATE;
END pkg_calendar;
/
SHOW ERRORS PACKAGE pkg_calendar

CREATE OR REPLACE PACKAGE BODY pkg_calendar AS
  g_test_date DATE := NULL;   -- package variable: each session has its own copy

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    IF p_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20105, 'The test date cannot be NULL. Use clear_test_date to go back to the real date.');
    END IF;
    g_test_date := TRUNC(p_date);
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
  END clear_test_date;

  FUNCTION effective_date RETURN DATE IS
  BEGIN
    RETURN NVL(g_test_date, TRUNC(SYSDATE));
  END effective_date;
END pkg_calendar;
/
SHOW ERRORS PACKAGE BODY pkg_calendar
