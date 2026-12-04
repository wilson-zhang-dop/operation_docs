\getenv dbadmin_password DBA_PASSWORD

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE oid = 10 AND rolname = 'dbadmin')
       AND EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bootstrap_dbadmin') THEN
        RAISE EXCEPTION 'bootstrap_dbadmin already exists; inspect the bootstrap role before continuing';
    END IF;
END
$$;

SELECT format('ALTER ROLE %I RENAME TO bootstrap_dbadmin', rolname)
FROM pg_roles
WHERE oid = 10 AND rolname = 'dbadmin'
\gexec

SELECT format('ALTER ROLE %I NOLOGIN PASSWORD NULL', rolname)
FROM pg_roles
WHERE rolname = 'bootstrap_dbadmin' AND oid = 10
\gexec

SELECT format(
    'CREATE ROLE dbadmin WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L',
    :'dbadmin_password'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles WHERE rolname = 'dbadmin'
)
\gexec

ALTER ROLE dbadmin
  WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS
  PASSWORD :'dbadmin_password';
