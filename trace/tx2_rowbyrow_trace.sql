-- ============================================================
-- Script   : tx2_rowbyrow_trace.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : SQL Trace of transaction 2: assess the same small claims one by one with pr_assess_claim
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;
EXEC pkg_calendar.set_test_date(DATE '2026-12-12');

ALTER SESSION SET tracefile_identifier = 'TX2_ROWBYROW';
ALTER SESSION SET timed_statistics = TRUE;
ALTER SESSION SET sql_trace = TRUE;

BEGIN
  FOR r IN (SELECT claim_id, injury_claim + property_claim + vehicle_claim AS total_claim
            FROM claim
            WHERE claim_status = 'REGISTERED'
            AND injury_claim + property_claim + vehicle_claim <= 5000
            ORDER BY claim_id) LOOP
    pr_assess_claim(r.claim_id, r.total_claim);        -- one procedure call per claim
  END LOOP;
  ROLLBACK;
END;
/

ALTER SESSION SET sql_trace = FALSE;
EXEC pkg_calendar.clear_test_date;

COLUMN trace_file FORMAT A120
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';
