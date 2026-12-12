-- ============================================================
-- Script   : 14_fn_day_status.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Functions that decide whether a day is a WEEKDAY, a HOLIDAY or OPEN, and a view of the holidays of the upcoming month
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

-- fn_day_status: HOLIDAY, WEEKDAY or OPEN (the only kind of day on which changes are allowed)
--   p_date      the day to check (default: today, or the test date)
--   p_reference "today" for the upcoming-month window (default: today, or the test date)
-- A holiday counts only if it lies between the first day of the reference month and the last day
-- of the month after it. ADD_MONTHS moves December to January of the next year by itself.
CREATE OR REPLACE FUNCTION fn_day_status (
  p_date      IN DATE DEFAULT NULL,
  p_reference IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_day    DATE := TRUNC(NVL(p_date,      pkg_calendar.effective_date));
  v_ref    DATE := TRUNC(NVL(p_reference, pkg_calendar.effective_date));
  v_from   DATE;
  v_to     DATE;
  v_count  PLS_INTEGER;
BEGIN
  v_from := TRUNC(v_ref, 'MM');                    -- first day of the current month
  v_to   := LAST_DAY(ADD_MONTHS(v_ref, 1));        -- last day of the upcoming month

  SELECT COUNT(*) INTO v_count
  FROM   holidays
  WHERE  holiday_date = v_day
  AND    holiday_date BETWEEN v_from AND v_to;

  IF v_count > 0 THEN
    RETURN 'HOLIDAY';
  END IF;

  -- TRUNC(date, 'IW') is the Monday of the week, so 0 = Monday ... 4 = Friday, 5 = Saturday, 6 = Sunday.
  -- It gives the same answer in every language and territory setting.
  IF v_day - TRUNC(v_day, 'IW') < 5 THEN
    RETURN 'WEEKDAY';
  END IF;

  RETURN 'OPEN';
END fn_day_status;
/
SHOW ERRORS FUNCTION fn_day_status

-- fn_holiday_name: the name of the holiday on a day, or NULL
CREATE OR REPLACE FUNCTION fn_holiday_name (
  p_date      IN DATE DEFAULT NULL,
  p_reference IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
  v_day  DATE := TRUNC(NVL(p_date,      pkg_calendar.effective_date));
  v_ref  DATE := TRUNC(NVL(p_reference, pkg_calendar.effective_date));
  v_name holidays.holiday_name%TYPE;
BEGIN
  SELECT holiday_name INTO v_name
  FROM   holidays
  WHERE  holiday_date = v_day
  AND    holiday_date BETWEEN TRUNC(v_ref, 'MM') AND LAST_DAY(ADD_MONTHS(v_ref, 1));
  RETURN v_name;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN NULL;
END fn_holiday_name;
/
SHOW ERRORS FUNCTION fn_holiday_name

-- The holidays of the upcoming (next calendar) month, for screens and reports
CREATE OR REPLACE VIEW vw_upcoming_holidays AS
SELECT holiday_date,
       TO_CHAR(holiday_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_of_week,
       holiday_name
FROM   holidays
WHERE  holiday_date BETWEEN TRUNC(ADD_MONTHS(pkg_calendar.effective_date, 1), 'MM')
                        AND LAST_DAY(ADD_MONTHS(pkg_calendar.effective_date, 1));
