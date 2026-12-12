-- ============================================================
-- Script   : 19_sql_injection_objects.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedures for the SQL injection test: one VULNERABLE demo, and safe versions that use a whitelist, bind variables and DBMS_ASSERT
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

-- 1. VULNERABLE DEMO (for the test only; the test script drops it afterwards).
--    The input is glued into the SQL text, so the input can change the meaning of the query.
CREATE OR REPLACE PROCEDURE pr_demo_unsafe_search (
  p_status IN  VARCHAR2,
  p_count  OUT NUMBER
)
IS
BEGIN
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM claim WHERE claim_status = ''' || p_status || ''''
  INTO p_count;
END pr_demo_unsafe_search;
/
SHOW ERRORS PROCEDURE pr_demo_unsafe_search

-- 2. SAFE: BIND VARIABLE only. The input is passed as a value (:s), never as SQL text,
--    so it can never change the query, whatever characters it contains.
CREATE OR REPLACE PROCEDURE pr_search_claims_bind (
  p_status IN  VARCHAR2,
  p_count  OUT NUMBER
)
IS
BEGIN
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM claim WHERE claim_status = :s'
  INTO p_count USING p_status;
END pr_search_claims_bind;
/
SHOW ERRORS PROCEDURE pr_search_claims_bind

-- 3. SAFE: WHITELIST + BIND VARIABLE. Only the six real claim stages are accepted, and the value is bound.
CREATE OR REPLACE PROCEDURE pr_search_claims_safe (
  p_status IN  VARCHAR2,
  p_count  OUT NUMBER
)
IS
BEGIN
  IF p_status IS NULL OR p_status NOT IN (pkg_claim.c_status_registered, pkg_claim.c_status_assessed,
       pkg_claim.c_status_approved, pkg_claim.c_status_rejected, pkg_claim.c_status_paid,
       pkg_claim.c_status_closed) THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_wrong_status, 'Unknown claim stage.');
  END IF;
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM claim WHERE claim_status = :s'
  INTO p_count USING p_status;
END pr_search_claims_safe;
/
SHOW ERRORS PROCEDURE pr_search_claims_safe

-- 4. SAFE: A TABLE NAME CANNOT BE A BIND VARIABLE, so it is checked with DBMS_ASSERT and a whitelist.
CREATE OR REPLACE PROCEDURE pr_count_rows_safe (
  p_table_name IN  VARCHAR2,
  p_count      OUT NUMBER
)
IS
  v_table VARCHAR2(128);
BEGIN
  IF p_table_name IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'The table name is required.');
  END IF;
  v_table := DBMS_ASSERT.SIMPLE_SQL_NAME(p_table_name);   -- rejects spaces, quotes and semicolons (ORA-44003)
  IF UPPER(v_table) NOT IN ('OCCUPATION','HOBBY','AUTO_MAKE','AUTO_MODEL','VEHICLE',
                            'INSURED','POLICY','INCIDENT','CLAIM','CLAIM_PAYMENT') THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input,
      'Table ' || v_table || ' is not on the list of tables that may be counted.');
  END IF;
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || v_table INTO p_count;
END pr_count_rows_safe;
/
SHOW ERRORS PROCEDURE pr_count_rows_safe
