-- ============================================================
-- Script   : 02_constraints.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Add named PRIMARY KEY, UNIQUE, FOREIGN KEY and CHECK constraints; all ENABLED and VALIDATED. Index-backed constraints store their indexes in claim_idx
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;

-- PRIMARY KEYS
ALTER TABLE occupation ADD CONSTRAINT pk_occupation PRIMARY KEY (occupation_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE hobby ADD CONSTRAINT pk_hobby PRIMARY KEY (hobby_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE auto_make ADD CONSTRAINT pk_auto_make PRIMARY KEY (make_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE auto_model ADD CONSTRAINT pk_auto_model PRIMARY KEY (model_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE vehicle ADD CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE insured ADD CONSTRAINT pk_insured PRIMARY KEY (insured_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE policy ADD CONSTRAINT pk_policy PRIMARY KEY (policy_number)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE incident ADD CONSTRAINT pk_incident PRIMARY KEY (incident_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE claim ADD CONSTRAINT pk_claim PRIMARY KEY (claim_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE claim_payment ADD CONSTRAINT pk_claim_payment PRIMARY KEY (payment_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log PRIMARY KEY (audit_id)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;

-- UNIQUE CONSTRAINTS
ALTER TABLE occupation ADD CONSTRAINT uq_occupation_occupation_name UNIQUE (occupation_name)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE hobby ADD CONSTRAINT uq_hobby_hobby_name UNIQUE (hobby_name)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE auto_make ADD CONSTRAINT uq_auto_make_make_name UNIQUE (make_name)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE auto_model ADD CONSTRAINT uq_auto_model_make_name UNIQUE (make_id, model_name)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;
ALTER TABLE incident ADD CONSTRAINT uq_incident_policy_date UNIQUE (policy_number, incident_date)
  USING INDEX TABLESPACE claim_idx ENABLE VALIDATE;

-- FOREIGN KEYS (delete rule in the last clause; NO ACTION is Oracle's default)
ALTER TABLE auto_model ADD CONSTRAINT fk_auto_model_auto_make FOREIGN KEY (make_id)
  REFERENCES auto_make (make_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE vehicle ADD CONSTRAINT fk_vehicle_auto_model FOREIGN KEY (model_id)
  REFERENCES auto_model (model_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE insured ADD CONSTRAINT fk_insured_occupation FOREIGN KEY (occupation_id)
  REFERENCES occupation (occupation_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE insured ADD CONSTRAINT fk_insured_hobby FOREIGN KEY (hobby_id)
  REFERENCES hobby (hobby_id) ON DELETE SET NULL ENABLE VALIDATE;  -- SET NULL
ALTER TABLE policy ADD CONSTRAINT fk_policy_insured FOREIGN KEY (insured_id)
  REFERENCES insured (insured_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE policy ADD CONSTRAINT fk_policy_vehicle FOREIGN KEY (vehicle_id)
  REFERENCES vehicle (vehicle_id) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE incident ADD CONSTRAINT fk_incident_policy FOREIGN KEY (policy_number)
  REFERENCES policy (policy_number) ENABLE VALIDATE;  -- NO ACTION
ALTER TABLE claim ADD CONSTRAINT fk_claim_incident FOREIGN KEY (incident_id)
  REFERENCES incident (incident_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE
ALTER TABLE claim_payment ADD CONSTRAINT fk_claim_payment_claim FOREIGN KEY (claim_id)
  REFERENCES claim (claim_id) ENABLE VALIDATE;  -- NO ACTION

-- CHECK CONSTRAINTS
ALTER TABLE vehicle ADD CONSTRAINT ck_vehicle_manufacture_year
  CHECK (manufacture_year BETWEEN 1950 AND 2100) ENABLE VALIDATE;  -- Cars in the data are from 1995 to 2015; blocks impossible years
ALTER TABLE insured ADD CONSTRAINT ck_insured_age
  CHECK (age BETWEEN 16 AND 120) ENABLE VALIDATE;  -- A driver must be at least 16
ALTER TABLE insured ADD CONSTRAINT ck_insured_sex
  CHECK (sex IN ('MALE','FEMALE')) ENABLE VALIDATE;  -- Only the two values used in the data
ALTER TABLE insured ADD CONSTRAINT ck_insured_months_as_customer
  CHECK (months_as_customer >= 0) ENABLE VALIDATE;  -- Time as a customer cannot be negative
ALTER TABLE insured ADD CONSTRAINT ck_insured_capital_gains
  CHECK (capital_gains >= 0) ENABLE VALIDATE;  -- A gain is never negative
ALTER TABLE insured ADD CONSTRAINT ck_insured_capital_loss
  CHECK (capital_loss <= 0) ENABLE VALIDATE;  -- Losses are stored as negative numbers, as in the data
ALTER TABLE policy ADD CONSTRAINT ck_policy_expiry_date
  CHECK (expiry_date IS NULL OR expiry_date > bind_date) ENABLE VALIDATE;  -- A policy must end after it starts
ALTER TABLE policy ADD CONSTRAINT ck_policy_csl_per_person
  CHECK (csl_per_person > 0) ENABLE VALIDATE;  -- Cover per person must be positive
ALTER TABLE policy ADD CONSTRAINT ck_policy_csl_per_accident
  CHECK (csl_per_accident >= csl_per_person) ENABLE VALIDATE;  -- Cover per accident cannot be below cover per person
ALTER TABLE policy ADD CONSTRAINT ck_policy_deductible
  CHECK (deductible >= 0) ENABLE VALIDATE;  -- A deductible cannot be negative
ALTER TABLE policy ADD CONSTRAINT ck_policy_annual_premium
  CHECK (annual_premium > 0) ENABLE VALIDATE;  -- A premium must be positive
ALTER TABLE policy ADD CONSTRAINT ck_policy_umbrella_limit
  CHECK (umbrella_limit >= 0) ENABLE VALIDATE;  -- Extra cover cannot be negative
ALTER TABLE incident ADD CONSTRAINT ck_incident_incident_type
  CHECK (incident_type IN ('Single Vehicle Collision','Multi-vehicle Collision','Vehicle Theft','Parked Car')) ENABLE VALIDATE;  -- Only the four incident types in the data
ALTER TABLE incident ADD CONSTRAINT ck_incident_collision_type
  CHECK ((incident_type IN ('Vehicle Theft','Parked Car') AND collision_type IS NULL) OR (incident_type IN ('Single Vehicle Collision','Multi-vehicle Collision') AND collision_type IN ('Front Collision','Rear Collision','Side Collision'))) ENABLE VALIDATE;  -- A theft or parked car has no collision type; a collision must have one
ALTER TABLE incident ADD CONSTRAINT ck_incident_severity
  CHECK (severity IN ('Trivial Damage','Minor Damage','Major Damage','Total Loss')) ENABLE VALIDATE;  -- Only the four severity levels in the data
ALTER TABLE incident ADD CONSTRAINT ck_incident_incident_hour
  CHECK (incident_hour BETWEEN 0 AND 23) ENABLE VALIDATE;  -- An hour of the day
ALTER TABLE incident ADD CONSTRAINT ck_incident_vehicles_involved
  CHECK (vehicles_involved >= 1) ENABLE VALIDATE;  -- At least one vehicle is involved
ALTER TABLE incident ADD CONSTRAINT ck_incident_property_damage
  CHECK (property_damage IN ('YES','NO')) ENABLE VALIDATE;  -- Yes or no; empty when unknown
ALTER TABLE incident ADD CONSTRAINT ck_incident_bodily_injuries
  CHECK (bodily_injuries >= 0) ENABLE VALIDATE;  -- A count cannot be negative
ALTER TABLE incident ADD CONSTRAINT ck_incident_witnesses
  CHECK (witnesses >= 0) ENABLE VALIDATE;  -- A count cannot be negative
ALTER TABLE incident ADD CONSTRAINT ck_incident_police_report_available
  CHECK (police_report_available IN ('YES','NO')) ENABLE VALIDATE;  -- Yes or no; empty when unknown
ALTER TABLE claim ADD CONSTRAINT ck_claim_injury_claim
  CHECK (injury_claim >= 0) ENABLE VALIDATE;  -- Claim amounts cannot be negative
ALTER TABLE claim ADD CONSTRAINT ck_claim_property_claim
  CHECK (property_claim >= 0) ENABLE VALIDATE;  -- Claim amounts cannot be negative
ALTER TABLE claim ADD CONSTRAINT ck_claim_vehicle_claim
  CHECK (vehicle_claim >= 0) ENABLE VALIDATE;  -- Claim amounts cannot be negative
ALTER TABLE claim ADD CONSTRAINT ck_claim_fraud_flag
  CHECK (fraud_flag IN ('Y','N')) ENABLE VALIDATE;  -- Flag is Y or N
ALTER TABLE claim ADD CONSTRAINT ck_claim_claim_status
  CHECK (claim_status IN ('REGISTERED','ASSESSED','APPROVED','REJECTED','PAID','CLOSED')) ENABLE VALIDATE;  -- Follows the stages of the Phase I process
ALTER TABLE claim ADD CONSTRAINT ck_claim_assessed_amount
  CHECK (assessed_amount >= 0) ENABLE VALIDATE;  -- The assessed amount cannot be negative
ALTER TABLE claim_payment ADD CONSTRAINT ck_claim_payment_amount
  CHECK (amount > 0) ENABLE VALIDATE;  -- A payment must be positive
ALTER TABLE claim_payment ADD CONSTRAINT ck_claim_payment_payment_method
  CHECK (payment_method IN ('BANK_TRANSFER','MOBILE_MONEY','CASH','CHEQUE')) ENABLE VALIDATE;  -- Allowed ways to pay
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_action
  CHECK (action IN ('INSERT','UPDATE','DELETE')) ENABLE VALIDATE;  -- Only the three kinds of change

-- STATUS OF ALL CONSTRAINTS (name, type, table, status, validated)
COLUMN constraint_name FORMAT A38
COLUMN table_name FORMAT A16
SET LINESIZE 200
SELECT constraint_name,
       DECODE(constraint_type,'P','PRIMARY KEY','R','FOREIGN KEY','U','UNIQUE','C','CHECK/NOT NULL') AS type,
       table_name, status, validated
FROM user_constraints
ORDER BY table_name, constraint_type, constraint_name;
