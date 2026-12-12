-- ============================================================
-- Script   : 17_trg_claim_compound.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Compound trigger on CLAIM: blocks forbidden actions and writes ONE audit row per allowed statement with the number of rows and the claim IDs
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE TRIGGER trg_claim_calendar_rule
FOR INSERT OR UPDATE OR DELETE ON claim
COMPOUND TRIGGER

  -- These variables live for the whole statement and are shared by the four sections below.
  TYPE t_ids IS TABLE OF claim.claim_id%TYPE INDEX BY PLS_INTEGER;
  g_ids       t_ids;                -- the first claim IDs touched by the statement
  g_rows      PLS_INTEGER := 0;     -- how many rows the statement touched
  g_operation VARCHAR2(6);

  BEFORE STATEMENT IS
  BEGIN
    IF INSERTING THEN
      g_operation := 'INSERT';
    ELSIF UPDATING THEN
      g_operation := 'UPDATE';
    ELSE
      g_operation := 'DELETE';
    END IF;
    g_rows := 0;
    g_ids.DELETE;
    -- Blocks on weekdays and holidays and logs the DENIED attempt.
    -- The ALLOWED attempt is logged in AFTER STATEMENT, when the row count is known.
    pr_enforce_calendar_rule('CLAIM', g_operation, FALSE);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;
    IF g_rows <= 15 THEN   -- keep only the first 15 IDs so the log text stays short
      IF DELETING THEN
        g_ids(g_rows) := :OLD.claim_id;
      ELSE
        g_ids(g_rows) := :NEW.claim_id;
      END IF;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
    v_list VARCHAR2(400);
  BEGIN
    FOR i IN 1 .. g_ids.COUNT LOOP
      IF i > 1 THEN
        v_list := v_list || ',';
      END IF;
      v_list := v_list || g_ids(i);
    END LOOP;
    pr_log_attempt('CLAIM', g_operation, 'ALLOWED',
                   g_rows || ' row(s) changed. Claim IDs: ' || v_list
                   || CASE WHEN g_rows > 15 THEN ',...' END);
  END AFTER STATEMENT;

END trg_claim_calendar_rule;
/
SHOW ERRORS TRIGGER trg_claim_calendar_rule
