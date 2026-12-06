-- ============================================================
-- Script   : 06_pr_register_claim.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Procedure: register an incident and its claim as one unit of work, if the policy was active (no COMMIT: the caller decides)
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

CREATE OR REPLACE PROCEDURE pr_register_claim (
  p_policy_number  IN  policy.policy_number%TYPE,
  p_incident_date  IN  incident.incident_date%TYPE,
  p_incident_type  IN  incident.incident_type%TYPE,
  p_collision_type IN  incident.collision_type%TYPE,       -- may be NULL (theft, parked car)
  p_severity       IN  incident.severity%TYPE,
  p_authorities    IN  incident.authorities_contacted%TYPE,
  p_state          IN  incident.incident_state%TYPE,
  p_city           IN  incident.incident_city%TYPE,
  p_location       IN  incident.incident_location%TYPE,
  p_hour           IN  incident.incident_hour%TYPE,
  p_injury_claim   IN  claim.injury_claim%TYPE,
  p_property_claim IN  claim.property_claim%TYPE,
  p_vehicle_claim  IN  claim.vehicle_claim%TYPE,
  p_incident_id    OUT incident.incident_id%TYPE,
  p_claim_id       OUT claim.claim_id%TYPE
)
IS
  -- Oracle errors that get a friendlier message
  e_check_violated EXCEPTION;  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
  e_parent_missing EXCEPTION;  PRAGMA EXCEPTION_INIT(e_parent_missing, -2291);
BEGIN
  SAVEPOINT sp_register_claim;
  p_incident_id := NULL;
  p_claim_id    := NULL;

  -- 1. Validate the input
  IF p_policy_number IS NULL OR p_incident_date IS NULL OR p_incident_type IS NULL
     OR p_severity IS NULL OR p_authorities IS NULL OR p_state IS NULL OR p_city IS NULL
     OR p_location IS NULL OR p_hour IS NULL OR p_injury_claim IS NULL
     OR p_property_claim IS NULL OR p_vehicle_claim IS NULL THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input, 'All values are required except the collision type.');
  END IF;
  IF p_injury_claim < 0 OR p_property_claim < 0 OR p_vehicle_claim < 0 THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_amount, 'Claim amounts cannot be negative.');
  END IF;

  -- 2. The policy must have been active on the incident date
  IF fn_is_policy_active(p_policy_number, p_incident_date) = 'N' THEN
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_policy_inactive,
      'Policy ' || p_policy_number || ' was not active on ' || TO_CHAR(p_incident_date, 'YYYY-MM-DD')
      || '. The claim is refused.');
  END IF;

  -- 3. Record the incident and its claim (both or neither)
  INSERT INTO incident (policy_number, incident_date, incident_type, collision_type, severity,
                        authorities_contacted, incident_state, incident_city, incident_location, incident_hour)
  VALUES (p_policy_number, p_incident_date, p_incident_type, p_collision_type, p_severity,
          p_authorities, p_state, p_city, p_location, p_hour)
  RETURNING incident_id INTO p_incident_id;

  INSERT INTO claim (incident_id, injury_claim, property_claim, vehicle_claim)
  VALUES (p_incident_id, p_injury_claim, p_property_claim, p_vehicle_claim)
  RETURNING claim_id INTO p_claim_id;
EXCEPTION
  WHEN pkg_claim.e_policy_inactive OR pkg_claim.e_bad_input OR pkg_claim.e_bad_amount OR pkg_claim.e_not_found THEN
    ROLLBACK TO sp_register_claim;
    p_incident_id := NULL;  p_claim_id := NULL;
    RAISE;
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_register_claim;
    p_incident_id := NULL;  p_claim_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_duplicate,
      'An incident for policy ' || p_policy_number || ' on ' || TO_CHAR(p_incident_date, 'YYYY-MM-DD') || ' already exists.');
  WHEN e_check_violated THEN
    ROLLBACK TO sp_register_claim;
    p_incident_id := NULL;  p_claim_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_bad_input,
      'A value breaks a rule of the database (for example the collision type does not match the incident type, or the hour is not between 0 and 23).');
  WHEN e_parent_missing THEN
    ROLLBACK TO sp_register_claim;
    p_incident_id := NULL;  p_claim_id := NULL;
    RAISE_APPLICATION_ERROR(pkg_claim.c_err_not_found, 'Policy ' || p_policy_number || ' does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_register_claim;
    p_incident_id := NULL;  p_claim_id := NULL;
    RAISE;
END pr_register_claim;
/
SHOW ERRORS PROCEDURE pr_register_claim
