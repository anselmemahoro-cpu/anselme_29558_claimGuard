-- ============================================================
-- Script   : 03_indexes.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Create indexes in the claim_idx tablespace: every foreign key, frequently searched columns, one composite and one function-based index
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;

-- FOREIGN KEY INDEXES (Oracle does not create them automatically; without them,
-- joins are slower and deleting a parent row scans and locks the whole child table)
-- fk_auto_model_auto_make (auto_model.make_id) is already covered: make_id is the first
--   column of the unique index uq_auto_model_make_name.
-- fk_incident_policy (incident.policy_number) is already covered: policy_number is the first
--   column of the unique index uq_incident_policy_date.
CREATE INDEX idx_vehicle_model_id         ON vehicle (model_id)             TABLESPACE claim_idx;  -- join vehicle to model
CREATE INDEX idx_insured_occupation_id    ON insured (occupation_id)        TABLESPACE claim_idx;  -- join insured to occupation
CREATE INDEX idx_insured_hobby_id         ON insured (hobby_id)             TABLESPACE claim_idx;  -- join and SET NULL on hobby delete
CREATE INDEX idx_policy_insured_id        ON policy (insured_id)            TABLESPACE claim_idx;  -- policies of an insured person
CREATE INDEX idx_policy_vehicle_id        ON policy (vehicle_id)            TABLESPACE claim_idx;  -- policy of a vehicle
CREATE INDEX idx_claim_incident_id        ON claim (incident_id)            TABLESPACE claim_idx;  -- claims of an incident; speeds the CASCADE delete
CREATE INDEX idx_claim_payment_claim_id   ON claim_payment (claim_id)       TABLESPACE claim_idx;  -- payments of a claim

-- FREQUENTLY SEARCHED COLUMNS
CREATE INDEX idx_claim_claim_status       ON claim (claim_status)           TABLESPACE claim_idx;  -- claim lists are filtered by status
CREATE INDEX idx_incident_incident_date   ON incident (incident_date)       TABLESPACE claim_idx;  -- reports by date range

-- COMPOSITE INDEX: reports group and filter by incident type and severity together
CREATE INDEX idx_incident_type_severity   ON incident (incident_type, severity) TABLESPACE claim_idx;

-- FUNCTION-BASED INDEX: case-insensitive search on the city name (WHERE UPPER(incident_city) = 'SPRINGFIELD')
CREATE INDEX idx_incident_upper_city      ON incident (UPPER(incident_city)) TABLESPACE claim_idx;

-- (Unique indexes already exist behind pk_* and uq_* constraints, created in claim_idx by 02_constraints.sql.)

-- Show every index with its tablespace
COLUMN index_name FORMAT A32
COLUMN table_name FORMAT A16
SELECT index_name, table_name, uniqueness, tablespace_name
FROM user_indexes
WHERE table_name IN ('OCCUPATION','HOBBY','AUTO_MAKE','AUTO_MODEL','VEHICLE','INSURED','POLICY','INCIDENT','CLAIM','CLAIM_PAYMENT','AUDIT_LOG')
ORDER BY table_name, index_name;
