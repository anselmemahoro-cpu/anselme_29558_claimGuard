-- ============================================================
-- Script   : 06_clean.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Clean the staging data, convert text to dates and numbers,
--            and record how many rows each cleaning step changed
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- Note     : stg_clean_log and stg_clean are working tables; they are not
--            part of the ClaimGuard model and are not drawn in the ERD.
-- ============================================================

SHOW USER;
SHOW CON_NAME;

-- Log table: one row per cleaning step with the number of rows it touched
CREATE TABLE stg_clean_log (
  step_no          NUMBER,
  step_description VARCHAR2(200),
  rows_changed     NUMBER,
  logged_at        TIMESTAMP DEFAULT SYSTIMESTAMP
) TABLESPACE claim_data;

DECLARE
  v_step NUMBER := 0;
  v_n    NUMBER;
  PROCEDURE log_step(p_desc VARCHAR2, p_rows NUMBER) IS
  BEGIN
    v_step := v_step + 1;
    INSERT INTO stg_clean_log (step_no, step_description, rows_changed)
    VALUES (v_step, p_desc, p_rows);
  END;
BEGIN
  -- 1. Trim leading and trailing spaces in every text column
  UPDATE stg_insurance_claims SET
      months_as_customer = TRIM(months_as_customer),
      age = TRIM(age),
      policy_number = TRIM(policy_number),
      policy_bind_date = TRIM(policy_bind_date),
      policy_state = TRIM(policy_state),
      policy_csl = TRIM(policy_csl),
      policy_deductable = TRIM(policy_deductable),
      policy_annual_premium = TRIM(policy_annual_premium),
      umbrella_limit = TRIM(umbrella_limit),
      insured_zip = TRIM(insured_zip),
      insured_sex = TRIM(insured_sex),
      insured_education_level = TRIM(insured_education_level),
      insured_occupation = TRIM(insured_occupation),
      insured_hobbies = TRIM(insured_hobbies),
      insured_relationship = TRIM(insured_relationship),
      capital_gains = TRIM(capital_gains),
      capital_loss = TRIM(capital_loss),
      incident_date = TRIM(incident_date),
      incident_type = TRIM(incident_type),
      collision_type = TRIM(collision_type),
      incident_severity = TRIM(incident_severity),
      authorities_contacted = TRIM(authorities_contacted),
      incident_state = TRIM(incident_state),
      incident_city = TRIM(incident_city),
      incident_location = TRIM(incident_location),
      incident_hour_of_the_day = TRIM(incident_hour_of_the_day),
      number_of_vehicles_involved = TRIM(number_of_vehicles_involved),
      property_damage = TRIM(property_damage),
      bodily_injuries = TRIM(bodily_injuries),
      witnesses = TRIM(witnesses),
      police_report_available = TRIM(police_report_available),
      total_claim_amount = TRIM(total_claim_amount),
      injury_claim = TRIM(injury_claim),
      property_claim = TRIM(property_claim),
      vehicle_claim = TRIM(vehicle_claim),
      auto_make = TRIM(auto_make),
      auto_model = TRIM(auto_model),
      auto_year = TRIM(auto_year),
      fraud_reported = TRIM(fraud_reported),
      c39_empty = TRIM(c39_empty)
  WHERE months_as_customer <> TRIM(months_as_customer)
      OR age <> TRIM(age)
      OR policy_number <> TRIM(policy_number)
      OR policy_bind_date <> TRIM(policy_bind_date)
      OR policy_state <> TRIM(policy_state)
      OR policy_csl <> TRIM(policy_csl)
      OR policy_deductable <> TRIM(policy_deductable)
      OR policy_annual_premium <> TRIM(policy_annual_premium)
      OR umbrella_limit <> TRIM(umbrella_limit)
      OR insured_zip <> TRIM(insured_zip)
      OR insured_sex <> TRIM(insured_sex)
      OR insured_education_level <> TRIM(insured_education_level)
      OR insured_occupation <> TRIM(insured_occupation)
      OR insured_hobbies <> TRIM(insured_hobbies)
      OR insured_relationship <> TRIM(insured_relationship)
      OR capital_gains <> TRIM(capital_gains)
      OR capital_loss <> TRIM(capital_loss)
      OR incident_date <> TRIM(incident_date)
      OR incident_type <> TRIM(incident_type)
      OR collision_type <> TRIM(collision_type)
      OR incident_severity <> TRIM(incident_severity)
      OR authorities_contacted <> TRIM(authorities_contacted)
      OR incident_state <> TRIM(incident_state)
      OR incident_city <> TRIM(incident_city)
      OR incident_location <> TRIM(incident_location)
      OR incident_hour_of_the_day <> TRIM(incident_hour_of_the_day)
      OR number_of_vehicles_involved <> TRIM(number_of_vehicles_involved)
      OR property_damage <> TRIM(property_damage)
      OR bodily_injuries <> TRIM(bodily_injuries)
      OR witnesses <> TRIM(witnesses)
      OR police_report_available <> TRIM(police_report_available)
      OR total_claim_amount <> TRIM(total_claim_amount)
      OR injury_claim <> TRIM(injury_claim)
      OR property_claim <> TRIM(property_claim)
      OR vehicle_claim <> TRIM(vehicle_claim)
      OR auto_make <> TRIM(auto_make)
      OR auto_model <> TRIM(auto_model)
      OR auto_year <> TRIM(auto_year)
      OR fraud_reported <> TRIM(fraud_reported)
      OR c39_empty <> TRIM(c39_empty);
  log_step('Trim spaces in text columns (rows changed)', SQL%ROWCOUNT);

  -- 2-4. The raw file writes ? where a value is unknown or not applicable: store NULL
  UPDATE stg_insurance_claims SET collision_type = NULL WHERE collision_type = '?';
  log_step('collision_type: ? replaced with NULL', SQL%ROWCOUNT);
  UPDATE stg_insurance_claims SET property_damage = NULL WHERE property_damage = '?';
  log_step('property_damage: ? replaced with NULL', SQL%ROWCOUNT);
  UPDATE stg_insurance_claims SET police_report_available = NULL WHERE police_report_available = '?';
  log_step('police_report_available: ? replaced with NULL', SQL%ROWCOUNT);

  -- 5-6. Merge spelling variants of car brands
  UPDATE stg_insurance_claims SET auto_make = 'Acura' WHERE auto_make = 'Accura';
  log_step('auto_make: Accura corrected to Acura', SQL%ROWCOUNT);
  UPDATE stg_insurance_claims SET auto_make = 'Subaru' WHERE auto_make = 'Suburu';
  log_step('auto_make: Suburu corrected to Subaru', SQL%ROWCOUNT);

  -- 7. Make coded values upper case so they match the CHECK constraints
  UPDATE stg_insurance_claims SET
      insured_sex = UPPER(insured_sex),
      property_damage = UPPER(property_damage),
      police_report_available = UPPER(police_report_available),
      fraud_reported = UPPER(fraud_reported)
  WHERE insured_sex <> UPPER(insured_sex)
     OR property_damage <> UPPER(property_damage)
     OR police_report_available <> UPPER(police_report_available)
     OR fraud_reported <> UPPER(fraud_reported);
  log_step('Coded values converted to upper case (rows changed)', SQL%ROWCOUNT);

  -- 8. Remove duplicate policies (keep the first row of each policy_number)
  DELETE FROM stg_insurance_claims
  WHERE stg_row_id NOT IN (SELECT MIN(stg_row_id) FROM stg_insurance_claims GROUP BY policy_number);
  log_step('Duplicate policy rows removed', SQL%ROWCOUNT);

  -- 9. A negative umbrella limit is impossible; assumed to be a sign error
  UPDATE stg_insurance_claims SET umbrella_limit = TO_CHAR(ABS(TO_NUMBER(umbrella_limit)))
  WHERE TO_NUMBER(umbrella_limit) < 0;
  log_step('Negative umbrella_limit changed to its absolute value', SQL%ROWCOUNT);

  -- 10. Rows that cannot be converted to DATE or NUMBER (must be 0)
  SELECT COUNT(*) INTO v_n FROM stg_insurance_claims
  WHERE VALIDATE_CONVERSION(policy_bind_date AS DATE, 'YYYY-MM-DD') = 0
      OR VALIDATE_CONVERSION(incident_date AS DATE, 'YYYY-MM-DD') = 0
      OR VALIDATE_CONVERSION(months_as_customer AS NUMBER) = 0
      OR VALIDATE_CONVERSION(age AS NUMBER) = 0
      OR VALIDATE_CONVERSION(policy_number AS NUMBER) = 0
      OR VALIDATE_CONVERSION(policy_deductable AS NUMBER) = 0
      OR VALIDATE_CONVERSION(policy_annual_premium AS NUMBER) = 0
      OR VALIDATE_CONVERSION(umbrella_limit AS NUMBER) = 0
      OR VALIDATE_CONVERSION(insured_zip AS NUMBER) = 0
      OR VALIDATE_CONVERSION(capital_gains AS NUMBER) = 0
      OR VALIDATE_CONVERSION(capital_loss AS NUMBER) = 0
      OR VALIDATE_CONVERSION(incident_hour_of_the_day AS NUMBER) = 0
      OR VALIDATE_CONVERSION(number_of_vehicles_involved AS NUMBER) = 0
      OR VALIDATE_CONVERSION(bodily_injuries AS NUMBER) = 0
      OR VALIDATE_CONVERSION(witnesses AS NUMBER) = 0
      OR VALIDATE_CONVERSION(total_claim_amount AS NUMBER) = 0
      OR VALIDATE_CONVERSION(injury_claim AS NUMBER) = 0
      OR VALIDATE_CONVERSION(property_claim AS NUMBER) = 0
      OR VALIDATE_CONVERSION(vehicle_claim AS NUMBER) = 0
      OR VALIDATE_CONVERSION(auto_year AS NUMBER) = 0;
  log_step('Rows that fail date or number conversion (must be 0)', v_n);

  COMMIT;
END;
/

-- 11. Convert text to DATE and NUMBER and split policy_csl; total_claim_amount
--     is left out because it can be calculated from the three claim amounts
CREATE TABLE stg_clean TABLESPACE claim_data AS
SELECT stg_row_id,
       TO_NUMBER(months_as_customer)          AS months_as_customer,
       TO_NUMBER(age)                         AS age,
       TO_NUMBER(policy_number)               AS policy_number,
       TO_DATE(policy_bind_date, 'YYYY-MM-DD') AS bind_date,
       policy_state,
       TO_NUMBER(SUBSTR(policy_csl, 1, INSTR(policy_csl, '/') - 1)) AS csl_per_person,
       TO_NUMBER(SUBSTR(policy_csl, INSTR(policy_csl, '/') + 1))    AS csl_per_accident,
       TO_NUMBER(policy_deductable)           AS deductible,
       TO_NUMBER(policy_annual_premium)       AS annual_premium,
       TO_NUMBER(umbrella_limit)              AS umbrella_limit,
       insured_zip                            AS zip_code,
       insured_sex                            AS sex,
       insured_education_level                AS education_level,
       insured_occupation                     AS occupation_name,
       insured_hobbies                        AS hobby_name,
       insured_relationship                   AS relationship,
       TO_NUMBER(capital_gains)               AS capital_gains,
       TO_NUMBER(capital_loss)                AS capital_loss,
       TO_DATE(incident_date, 'YYYY-MM-DD')   AS incident_date,
       incident_type,
       collision_type,
       incident_severity                      AS severity,
       authorities_contacted,
       incident_state,
       incident_city,
       incident_location,
       TO_NUMBER(incident_hour_of_the_day)    AS incident_hour,
       TO_NUMBER(number_of_vehicles_involved) AS vehicles_involved,
       property_damage,
       TO_NUMBER(bodily_injuries)             AS bodily_injuries,
       TO_NUMBER(witnesses)                   AS witnesses,
       police_report_available,
       TO_NUMBER(injury_claim)                AS injury_claim,
       TO_NUMBER(property_claim)              AS property_claim,
       TO_NUMBER(vehicle_claim)               AS vehicle_claim,
       auto_make                              AS make_name,
       auto_model                             AS model_name,
       TO_NUMBER(auto_year)                   AS manufacture_year,
       fraud_reported                         AS fraud_flag
FROM stg_insurance_claims;

INSERT INTO stg_clean_log (step_no, step_description, rows_changed)
SELECT 11, 'Rows converted to DATE and NUMBER in stg_clean', COUNT(*) FROM stg_clean;

-- 12. Check that the dropped total_claim_amount really was derived (must be 0 differences)
INSERT INTO stg_clean_log (step_no, step_description, rows_changed)
SELECT 12, 'Rows where total_claim_amount differs from the sum of the three claims (must be 0)', COUNT(*)
FROM stg_insurance_claims
WHERE TO_NUMBER(total_claim_amount) <> TO_NUMBER(injury_claim) + TO_NUMBER(property_claim) + TO_NUMBER(vehicle_claim);

-- 13. Policies bound after the incident date: reported, not changed
INSERT INTO stg_clean_log (step_no, step_description, rows_changed)
SELECT 13, 'Policies bound after the incident date (reported, left unchanged)', COUNT(*)
FROM stg_clean WHERE bind_date > incident_date;

COMMIT;

-- RESULT: rows changed by each step
SET LINESIZE 200
COLUMN step_description FORMAT A80
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb, TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;
SELECT step_no, step_description, rows_changed FROM stg_clean_log ORDER BY step_no;
SELECT COUNT(*) AS rows_in_stg_clean FROM stg_clean;
