-- ============================================================
-- Script   : 02_demo_make_today_a_holiday.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : LIVE-DEMO HELPER. If the demo is on a weekend, the rule allows changes,
--            so the web app would succeed. This adds TODAY as a temporary holiday so the
--            app is DENIED by the Phase VI trigger. On a weekday you do not need it.
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- Undo     : 03_demo_remove_temporary_holiday.sql
-- ============================================================
INSERT INTO holidays (holiday_date, holiday_name)
SELECT TRUNC(SYSDATE), 'DEMO temporary holiday' FROM dual
WHERE NOT EXISTS (SELECT 1 FROM holidays WHERE holiday_date = TRUNC(SYSDATE));
COMMIT;
SELECT holiday_date, holiday_name FROM holidays WHERE holiday_date = TRUNC(SYSDATE);
