-- ============================================================
-- Script   : 03_demo_remove_temporary_holiday.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Remove the temporary demo holiday, so the weekend rule works normally again.
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================
DELETE FROM holidays WHERE holiday_name = 'DEMO temporary holiday';
COMMIT;
SELECT COUNT(*) AS demo_holidays_left FROM holidays WHERE holiday_name = 'DEMO temporary holiday';  -- expected 0
