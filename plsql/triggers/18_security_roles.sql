-- ============================================================
-- Script   : 18_security_roles.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Access control: roles with the minimum privileges, two test users, and a trigger that protects the audit log from changes
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;

-- 1. ROLES: each job gets only what it needs (least privilege).
--    Nobody except the owner gets INSERT, UPDATE or DELETE on a table: people change data only through
--    the procedures, which run with the rights of their owner and contain the business rules.
CREATE ROLE role_claims_officer;
CREATE ROLE role_assessor;
CREATE ROLE role_manager;
CREATE ROLE role_finance;
CREATE ROLE role_auditor;

GRANT EXECUTE ON pr_register_claim   TO role_claims_officer;
GRANT SELECT  ON vw_claim_report     TO role_claims_officer;

GRANT EXECUTE ON pr_assess_claim     TO role_assessor;
GRANT SELECT  ON vw_claim_report     TO role_assessor;

GRANT EXECUTE ON pr_decide_claim     TO role_manager;
GRANT SELECT  ON vw_claim_report     TO role_manager;
GRANT SELECT  ON vw_flagged_claims   TO role_manager;
GRANT SELECT  ON vw_claims_by_incident_type TO role_manager;

GRANT EXECUTE ON pr_record_payment   TO role_finance;
GRANT EXECUTE ON pr_close_claim      TO role_finance;
GRANT SELECT  ON vw_claim_report     TO role_finance;

GRANT SELECT  ON audit_log           TO role_auditor;
GRANT SELECT  ON holidays            TO role_auditor;

-- 2. TWO TEST USERS (lab convention: password = user name; never do this on a real system)
CREATE USER officer1 IDENTIFIED BY officer1
  DEFAULT TABLESPACE claim_data TEMPORARY TABLESPACE claim_temp QUOTA 0 ON claim_data;
CREATE USER auditor1 IDENTIFIED BY auditor1
  DEFAULT TABLESPACE claim_data TEMPORARY TABLESPACE claim_temp QUOTA 0 ON claim_data;
GRANT CREATE SESSION TO officer1;
GRANT CREATE SESSION TO auditor1;
GRANT role_claims_officer TO officer1;
GRANT role_auditor        TO auditor1;

-- 3. THE AUDIT LOG CANNOT BE CHANGED: nobody can UPDATE or DELETE its rows, not even the owner.
--    (A DBA who really must clean it can run: ALTER TRIGGER trg_audit_log_immutable DISABLE;)
CREATE OR REPLACE TRIGGER trg_audit_log_immutable
BEFORE UPDATE OR DELETE ON audit_log
BEGIN
  RAISE_APPLICATION_ERROR(-20103, 'The audit log cannot be changed or deleted.');
END trg_audit_log_immutable;
/
SHOW ERRORS TRIGGER trg_audit_log_immutable

-- 4. Show who has what
COLUMN grantee FORMAT A22
COLUMN table_name FORMAT A28
COLUMN privilege FORMAT A10
SELECT grantee, table_name, privilege FROM user_tab_privs_made
WHERE grantee LIKE 'ROLE\_%' ESCAPE '\' ORDER BY grantee, table_name;
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee IN ('OFFICER1','AUDITOR1') ORDER BY grantee;
