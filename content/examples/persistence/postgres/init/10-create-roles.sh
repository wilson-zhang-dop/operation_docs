#!/usr/bin/env bash

set -Eeuo pipefail

source /opt/pg/bash_common.sh

read_secret() {
    local secret_path="$1"
    if [[ ! -r "$secret_path" || ! -s "$secret_path" ]]; then
        printf 'Secret file is missing, unreadable, or empty: %s\n' "$secret_path" >&2
        return 1
    fi
    tr -d '\r\n' < "$secret_path"
}

export POSTGRES_ADMIN_PASSWORD="$(read_secret /run/secrets/postgres_password)"
export DBA_PASSWORD="$(read_secret /run/secrets/dba_password)"
export GRAFANA_APP_PASSWORD="$(read_secret /run/secrets/grafana_app_password)"
export PROMETHEUS_EXPORTER_PASSWORD="$(read_secret /run/secrets/prometheus_exporter_password)"

is_superuser() {
    local username="$1"
    local password="$2"
    local result

    result="$(POSTGRES_USER="$username" PGPASSWORD="$password" execSQL --tuples-only --no-align --command='SELECT rolsuper FROM pg_roles WHERE rolname = current_user;' 2>/dev/null)" || return 1
    [[ "$result" == "t" ]]
}

ADMIN_USER=""
ADMIN_PASSWORD=""

for attempt in $(seq 1 30); do
    if is_superuser dbadmin "$DBA_PASSWORD"; then
        ADMIN_USER="dbadmin"
        ADMIN_PASSWORD="$DBA_PASSWORD"
        break
    fi

    if is_superuser postgres "$POSTGRES_ADMIN_PASSWORD"; then
        ADMIN_USER="postgres"
        ADMIN_PASSWORD="$POSTGRES_ADMIN_PASSWORD"
        break
    fi

    sleep 2
done

if [[ -z "$ADMIN_USER" ]]; then
    printf 'Could not connect with configured PostgreSQL superuser credentials.\n' >&2
    exit 1
fi

export POSTGRES_USER="$ADMIN_USER"
export PGPASSWORD="$ADMIN_PASSWORD"
execSQL --file /opt/pg/init/roles/10-postgres.sql

export POSTGRES_USER=postgres
export PGPASSWORD="$POSTGRES_ADMIN_PASSWORD"

for script in /opt/pg/init/roles/2*.sql /opt/pg/init/tasks/2*.sql; do
    [[ -f "$script" ]] || continue
    printf 'Applying %s\n' "$(basename "$script")"
    execSQL --file "$script"
done

unset PGPASSWORD POSTGRES_ADMIN_PASSWORD DBA_PASSWORD
unset GRAFANA_APP_PASSWORD PROMETHEUS_EXPORTER_PASSWORD
