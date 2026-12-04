\getenv postgres_password POSTGRES_ADMIN_PASSWORD

SELECT format(
    'CREATE ROLE postgres WITH LOGIN SUPERUSER PASSWORD %L',
    :'postgres_password'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles WHERE rolname = 'postgres'
)
\gexec

ALTER ROLE postgres WITH LOGIN SUPERUSER PASSWORD :'postgres_password';
