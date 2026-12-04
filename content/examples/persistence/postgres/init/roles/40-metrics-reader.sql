\getenv exporter_password PROMETHEUS_EXPORTER_PASSWORD

SELECT format(
    'CREATE ROLE metrics_reader WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L',
    :'exporter_password'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles WHERE rolname = 'metrics_reader'
)
\gexec

ALTER ROLE metrics_reader
  WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS
  PASSWORD :'exporter_password';

GRANT pg_monitor TO metrics_reader;
