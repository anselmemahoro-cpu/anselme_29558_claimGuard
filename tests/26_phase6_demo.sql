-- ============================================================
-- Script   : 26_phase6_demo.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Demonstration of the rule on a weekday, a weekend and a holiday, with the real Oracle error messages (screenshot evidence)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET FEEDBACK ON
PROMPT === 0. Who and where ===
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

PROMPT === 1. WEEKDAY (Wednesday 2026-12-09): INSERT, UPDATE and DELETE are denied ===
EXEC pkg_calendar.set_test_date(DATE '2026-12-09');
INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method)
SELECT MIN(claim_id), SYSDATE, 100, 'CASH' FROM claim;
UPDATE claim SET decision_reason = 'demo' WHERE claim_id = (SELECT MIN(claim_id) FROM claim);
DELETE FROM claim WHERE claim_id = (SELECT MIN(claim_id) FROM claim);

PROMPT === 2. WEEKEND (Saturday 2026-12-12): INSERT is allowed ===
EXEC pkg_calendar.set_test_date(DATE '2026-12-12');
INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method)
SELECT MIN(claim_id), SYSDATE, 100, 'CASH' FROM claim;
ROLLBACK;

PROMPT === 3. HOLIDAY (Boxing Day, Saturday 2026-12-26): INSERT is denied ===
EXEC pkg_calendar.set_test_date(DATE '2026-12-26');
INSERT INTO claim_payment (claim_id, payment_date, amount, payment_method)
SELECT MIN(claim_id), SYSDATE, 100, 'CASH' FROM claim;
EXEC pkg_calendar.clear_test_date;

PROMPT === 4. The audit log keeps every attempt, with the user name ===
COLUMN changed_by FORMAT A15
COLUMN table_name FORMAT A14
COLUMN reason FORMAT A90
SELECT audit_id, TO_CHAR(changed_at,'YYYY-MM-DD HH24:MI:SS') AS at, changed_by, table_name, action, result, SUBSTR(reason,1,90) AS reason
FROM audit_log ORDER BY audit_id DESC FETCH FIRST 8 ROWS ONLY;
