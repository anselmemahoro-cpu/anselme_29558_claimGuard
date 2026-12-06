-- ============================================================
-- Script   : 11_pkg_claim_body.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Package body: the bulk procedure (explicit cursor, BULK COLLECT, FORALL), the public count function and the private status check (run LAST)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PACKAGE BODY pkg_claim AS

  -- ---------- PRIVATE: not in the specification, so no other user can call it ----------
  FUNCTION is_valid_status (p_status IN claim.claim_status%TYPE) RETURN BOOLEAN
  IS
  BEGIN
    IF p_status IN (c_status_registered, c_status_assessed, c_status_approved,
                    c_status_rejected, c_status_paid, c_status_closed) THEN
      RETURN TRUE;
    END IF;
    RETURN FALSE;
  END is_valid_status;

  -- ---------- PUBLIC: assess all small REGISTERED claims in batches ----------
  PROCEDURE auto_assess_small_claims (
    p_max_total      IN  NUMBER DEFAULT c_small_claim_limit,
    p_assessed_count OUT PLS_INTEGER
  )
  IS
    -- Explicit cursor: the REGISTERED claims whose total is at most the limit
    CURSOR cur_small_claims (p_limit IN NUMBER) IS
      SELECT claim_id, injury_claim + property_claim + vehicle_claim AS total_claim
      FROM   claim
      WHERE  claim_status = c_status_registered
      AND    injury_claim + property_claim + vehicle_claim <= p_limit
      ORDER  BY claim_id;

    TYPE t_claim_ids IS TABLE OF claim.claim_id%TYPE;
    TYPE t_totals    IS TABLE OF NUMBER;
    v_ids    t_claim_ids;
    v_totals t_totals;
  BEGIN
    SAVEPOINT sp_auto_assess;
    p_assessed_count := 0;

    IF p_max_total IS NULL OR p_max_total < 0 THEN
      RAISE_APPLICATION_ERROR(c_err_bad_amount, 'The limit must be zero or more.');
    END IF;

    OPEN cur_small_claims(p_max_total);
    LOOP
      -- BULK COLLECT: read up to c_batch_size rows with one trip to the SQL engine
      FETCH cur_small_claims BULK COLLECT INTO v_ids, v_totals LIMIT c_batch_size;
      EXIT WHEN v_ids.COUNT = 0;

      -- FORALL: update the whole batch with one trip instead of one UPDATE per row
      FORALL i IN 1 .. v_ids.COUNT
        UPDATE claim
        SET    assessed_amount = v_totals(i),
               claim_status    = c_status_assessed
        WHERE  claim_id = v_ids(i);

      p_assessed_count := p_assessed_count + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_small_claims;
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_small_claims%ISOPEN THEN
        CLOSE cur_small_claims;
      END IF;
      ROLLBACK TO sp_auto_assess;
      p_assessed_count := 0;
      RAISE;
  END auto_assess_small_claims;

  -- ---------- PUBLIC: number of claims in one stage ----------
  FUNCTION f_count_by_status (p_status IN claim.claim_status%TYPE) RETURN PLS_INTEGER
  IS
    v_count PLS_INTEGER;
  BEGIN
    IF NOT is_valid_status(p_status) THEN
      RAISE_APPLICATION_ERROR(c_err_wrong_status, 'Unknown claim stage: ' || NVL(p_status, '(empty)') || '.');
    END IF;

    SELECT COUNT(*) INTO v_count FROM claim WHERE claim_status = p_status;
    RETURN v_count;
  END f_count_by_status;

END pkg_claim;
/
SHOW ERRORS PACKAGE BODY pkg_claim
