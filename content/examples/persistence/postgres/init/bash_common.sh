#!/usr/bin/env bash

set -Eeuo pipefail

getPGBinDir() {
    local psql_path
    psql_path="$(command -v psql)" || return 1
    dirname "$psql_path"
}

GetCfginiByTag() {
    local section="$1"
    local key="$2"

    awk -F= -v wanted_section="$section" -v wanted_key="$key" '
        function trim(value) {
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
            return value
        }
        /^\[/ {
            current_section = $0
            gsub(/^\[/, "", current_section)
            gsub(/\]$/, "", current_section)
            next
        }
        /^[[:space:]]*[#;]/ || !index($0, "=") { next }
        current_section == wanted_section && trim($1) == wanted_key {
            value = substr($0, index($0, "=") + 1)
            value = trim(value)
            gsub(/^["\047]|["\047]$/, "", value)
            print value
            exit
        }
    ' "$PG_CONFIG_FILE"
}

execSQL() {
    local pg_bin_dir
    local psql_path
    local listener_port
    local -a query_runner

    pg_bin_dir="$(getPGBinDir)" || return 1
    psql_path="$pg_bin_dir/psql"
    listener_port="${PGPORT:-$(GetCfginiByTag DEFAULT PG_DB_LISTENER_PORT)}"

    if [[ -z "$listener_port" ]]; then
        listener_port="$(GetCfginiByTag DEFAULT PG_DB_LISTENER_PORT)"
    fi

    if [[ ! "$listener_port" =~ ^[0-9]+$ ]]; then
        printf 'Invalid PostgreSQL listener port: %s\n' "$listener_port" >&2
        return 1
    fi

    query_runner=(
        "$psql_path"
        --set=ON_ERROR_STOP=1
        --no-password
        --no-psqlrc
        --port="$listener_port"
        --username="${POSTGRES_USER:-postgres}"
    )

    if [[ -n "${PGHOST-}" ]]; then
        query_runner+=(--host "$PGHOST")
    fi

    if [[ -n "${POSTGRES_DB-}" ]]; then
        query_runner+=(--dbname "$POSTGRES_DB")
    fi

    "${query_runner[@]}" "$@"
}
