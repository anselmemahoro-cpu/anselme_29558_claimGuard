-- ============================================================
-- Script   : 03_tablespaces.sql
-- Name     : Anselme
-- Student  : 29558
-- Group    : wed
-- Project  : ClaimGuard (Motor Accident Claims and Fraud-Flag System)
-- Purpose  : Create data, index and temporary tablespaces; set defaults and quotas of the admin user
-- Run as   : anselme_admin, connected to wed_29558_anselme_claim_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;

CREATE TABLESPACE claim_data
  DATAFILE 'C:\APP\ANSELME\PRODUCT\21C\ORADATA\XE\WED_29558_ANSELME_CLAIM_DB\claim_data01.dbf'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE claim_idx
  DATAFILE 'C:\APP\ANSELME\PRODUCT\21C\ORADATA\XE\WED_29558_ANSELME_CLAIM_DB\claim_idx01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE claim_temp
  TEMPFILE 'C:\APP\ANSELME\PRODUCT\21C\ORADATA\XE\WED_29558_ANSELME_CLAIM_DB\claim_temp01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER anselme_admin
  DEFAULT TABLESPACE claim_data
  TEMPORARY TABLESPACE claim_temp
  QUOTA UNLIMITED ON claim_data
  QUOTA UNLIMITED ON claim_idx;

SELECT username, default_tablespace, temporary_tablespace
FROM dba_users WHERE username = 'ANSELME_ADMIN';
