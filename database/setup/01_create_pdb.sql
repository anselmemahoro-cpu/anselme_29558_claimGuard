-- ============================================================
-- Script   : 01_create_pdb.sql
-- Name     : NIYIMBONERA Mahoro Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Create the PDB, open it and save its state
-- Run as   : SYS AS SYSDBA, connected to CDB$ROOT
-- ============================================================

SHOW CON_NAME;

CREATE PLUGGABLE DATABASE wed_29558_anselme_claim_db
  ADMIN USER pdb_boot IDENTIFIED BY <your_password>
  FILE_NAME_CONVERT = ('C:\APP\ANSELME\PRODUCT\21C\ORADATA\XE\PDBSEED\',
                       'C:\APP\ANSELME\PRODUCT\21C\ORADATA\XE\WED_29558_ANSELME_CLAIM_DB\');

ALTER PLUGGABLE DATABASE wed_29558_anselme_claim_db OPEN;

ALTER PLUGGABLE DATABASE wed_29558_anselme_claim_db SAVE STATE;

SELECT name, open_mode FROM v$pdbs;
SELECT con_name, state FROM dba_pdb_saved_states;