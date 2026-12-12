-- ============================================================
-- Script   : tx1_bulk_trace.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : SQL Trace of transaction 1: assess all small claims in bulk (BULK COLLECT and FORALL)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;
-- Pretend it is Saturday so the weekday rule lets the transaction run (this session only)
EXEC pkg_calendar.set_test_date(DATE '2026-12-12');

ALTER SESSION SET tracefile_identifier = 'TX1_BULK';   -- the name of the trace file will contain TX1_BULK
ALTER SESSION SET timed_statistics = TRUE;
ALTER SESSION SET sql_trace = TRUE;                    -- start tracing

DECLARE
  v_assessed PLS_INTEGER;
BEGIN
  pkg_claim.auto_assess_small_claims(5000, v_assessed);
  ROLLBACK;                                            -- the data is not kept: the test can be repeated
END;
/

ALTER SESSION SET sql_trace = FALSE;                   -- stop tracing
EXEC pkg_calendar.clear_test_date;

-- Where is the trace file? Copy this path.
COLUMN trace_file FORMAT A120
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
