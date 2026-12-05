-- ============================================================
-- Script   : 08_constraint_tests.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Prove that each constraint type rejects bad data (the Oracle error message is the evidence)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SET LINESIZE 220
COLUMN pdb FORMAT A28
COLUMN db_user FORMAT A15
SELECT SUBSTR(SYS_CONTEXT('USERENV','CON_NAME'),1,28) AS pdb,
       SUBSTR(USER,1,15) AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at
FROM dual;

-- Each statement below MUST fail. Nothing is saved: failed statements change no data,
-- and the script ends with ROLLBACK.

-- NOTE: IDs of insured people, vehicles, incidents and claims are the staging row numbers,
-- so they do not start at 1. The tests below therefore pick IDs with MIN() instead of fixed numbers.

-- 1. PRIMARY KEY: occupation_id 1 already exists
-- Expected: ORA-00001: unique constraint (...PK_OCCUPATION) violated
INSERT INTO occupation (occupation_id, occupation_name) VALUES (1, 'test occupation');

-- 2. FOREIGN KEY: the policy points to an insured person (999999) that does not exist
-- Expected: ORA-02291: integrity constraint (...FK_POLICY_INSURED) violated - parent key not found
INSERT INTO policy (policy_number, bind_date, policy_state, csl_per_person, csl_per_accident,
                    deductible, annual_premium, umbrella_limit, insured_id, vehicle_id)
SELECT 900001, DATE '2014-01-01', 'OH', 250, 500, 1000, 1200.50, 0, 999999, MIN(vehicle_id)
FROM vehicle;

-- 3. NOT NULL: an occupation without a name
-- Expected: ORA-01400: cannot insert NULL into ("ANSELME_ADMIN"."OCCUPATION"."OCCUPATION_NAME")
INSERT INTO occupation (occupation_name) VALUES (NULL);

-- 4. UNIQUE: a hobby name that already exists
-- Expected: ORA-00001: unique constraint (...UQ_HOBBY_HOBBY_NAME) violated
INSERT INTO hobby (hobby_name) SELECT hobby_name FROM hobby FETCH FIRST 1 ROW ONLY;

-- 5. CHECK (three tests)
-- 5a. Expected: ORA-02290: check constraint (...CK_POLICY_ANNUAL_PREMIUM) violated
UPDATE policy SET annual_premium = -5 WHERE policy_number = (SELECT MIN(policy_number) FROM policy);

-- 5b. Expected: ORA-02290: check constraint (...CK_INSURED_SEX) violated
UPDATE insured SET sex = 'X' WHERE insured_id = (SELECT MIN(insured_id) FROM insured);

-- 5c. Project rule: a Vehicle Theft cannot have a collision type
-- Expected: ORA-02290: check constraint (...CK_INCIDENT_COLLISION_TYPE) violated
UPDATE incident SET collision_type = 'Rear Collision'
WHERE incident_id = (SELECT MIN(incident_id) FROM incident WHERE incident_type = 'Vehicle Theft');

-- 6. DEFAULT: this insert gives no status and no fraud flag; Oracle fills in the defaults
INSERT INTO claim (incident_id, injury_claim, property_claim, vehicle_claim)
SELECT MIN(incident_id), 0, 0, 0 FROM incident;
-- Expected: fraud_flag = N and claim_status = REGISTERED
SELECT claim_id, fraud_flag, claim_status FROM claim WHERE claim_id = (SELECT MAX(claim_id) FROM claim);

ROLLBACK;
