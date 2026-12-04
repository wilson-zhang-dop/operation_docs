\connect grafana_db

CREATE SCHEMA IF NOT EXISTS grafana_app AUTHORIZATION grafana_app;
ALTER SCHEMA grafana_app OWNER TO grafana_app;

ALTER ROLE grafana_app IN DATABASE grafana_db
  SET search_path TO grafana_app, public, pg_catalog;
