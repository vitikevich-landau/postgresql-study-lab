#!/usr/bin/env bash
(
    set -euo pipefail

    restore_aviation() {
        local archive="$1"
        local database="$2"

        printf 'Loading %s from %s\n' "$database" "$archive"

        # Keep COPY payloads intact. Skip upstream DROP and the obsolete PostgreSQL 9.6 setting.
        gzip -dc "/book-data/aviation/$archive" \
            | sed -E \
                -e '/^COPY .+ FROM stdin;[[:space:]]*$/,/^\\\.[[:space:]]*$/b' \
                -e '/^DROP DATABASE (IF EXISTS )?demo;[[:space:]]*$/d' \
                -e '/^SET default_with_oids = false;[[:space:]]*$/d' \
                -e "s/^(CREATE DATABASE|ALTER DATABASE|COMMENT ON DATABASE|SECURITY LABEL ON DATABASE) demo([;[:space:]])/\1 $database\2/" \
                -e "s/^(\\\\connect) demo([[:space:]]|$)/\1 $database\2/" \
            | psql -X --no-password --set ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres
    }

    case "$PG_MAJOR" in
        16)
            restore_aviation demo-big-20170815.sql.gz demo
            ;;
        18)
            restore_aviation demo-20250901-3m.sql.gz demo
            restore_aviation demo-big-20170815.sql.gz demo_2017
            ;;
        *)
            printf 'Unsupported PostgreSQL major for the aviation dataset: %s\n' "$PG_MAJOR" >&2
            exit 1
            ;;
    esac
)
