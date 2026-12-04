SELECT format('CREATE DATABASE %I OWNER %I', 'appdb', 'dbadmin')
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'appdb')
\gexec

ALTER DATABASE appdb OWNER TO dbadmin;

SELECT format('CREATE DATABASE %I OWNER %I', 'grafana_db', 'grafana_app')
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'grafana_db')
\gexec

ALTER DATABASE grafana_db OWNER TO grafana_app;
