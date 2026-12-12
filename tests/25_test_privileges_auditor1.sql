-- ============================================================
-- Script   : 25_test_privileges_auditor1.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Show that the auditor can read the audit log but cannot change it (run in the auditor1 connection)
-- Run as   : auditor1, connected to wed_29558_anselme_claim_db
-- ============================================================

SET FEEDBACK ON
PROMPT === Who am I? ===
SELECT USER AS db_user, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;

PROMPT === 1. The auditor can read the audit log (expected: rows) ===
SELECT audit_id, changed_by, table_name, action, result FROM anselme_admin.audit_log
ORDER BY audit_id DESC FETCH FIRST 5 ROWS ONLY;

PROMPT === 2. The auditor cannot delete from it (expected: ORA-01031 insufficient privileges) ===
DELETE FROM anselme_admin.audit_log;

PROMPT === 3. The auditor cannot update it (expected: ORA-01031) ===
UPDATE anselme_admin.audit_log SET result = 'ALLOWED';

PROMPT === 4. The auditor cannot read the claims (expected: ORA-00942) ===
SELECT COUNT(*) FROM anselme_admin.claim;
