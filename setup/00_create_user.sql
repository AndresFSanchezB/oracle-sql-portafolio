-- =====================================================================
-- 00_create_user.sql
-- Creates the least-privilege practice user.
-- Run as SYSTEM connected to the pluggable database, not the root:
--   sqlplus system@localhost:1521/FREEPDB1
-- In the root container (CDB$ROOT) local user names are rejected with
-- ORA-65096; common users there need the C## prefix.
-- The password is asked at run time; it is never stored in this file.
-- =====================================================================
CREATE USER practica IDENTIFIED BY "&clave_practica"
  DEFAULT TABLESPACE users
  QUOTA UNLIMITED ON users;       -- without a quota the first INSERT fails: ORA-01950

GRANT CREATE SESSION,             -- without it the user cannot log in: ORA-01045
      CREATE TABLE,
      CREATE SEQUENCE,            -- seq_ticket
      CREATE VIEW,
      CREATE PROCEDURE            -- cerrar_ticket
TO practica;
-- A missing privilege shows up as ORA-01031: insufficient privileges.
