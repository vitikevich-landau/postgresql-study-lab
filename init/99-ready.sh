#!/usr/bin/env bash
(
    set -euo pipefail

    check_database() {
        local database="$1"
        local query="$2"
        local expected="$3"
        local result

        result="$(psql -X --no-password --set ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$database" -Atc "$query")"
        if [[ "$result" != "$expected" ]]; then
            printf 'Initialization check failed for %s: expected %s, got %s\n' "$database" "$expected" "$result" >&2
            exit 1
        fi
        printf 'Verified starter data in %s (%s)\n' "$database" "$result"
    }

    case "$PG_MAJOR" in
        16)
            check_database demo "SELECT current_setting('server_version_num'), count(*) FROM bookings.flights;" '160002|214867'
            ;;
        18)
            check_database demo "SELECT current_setting('server_version_num'), count(*) FROM bookings.flights;" '180003|21758'
            check_database demo_2017 'SELECT count(*) FROM bookings.flights;' '214867'
            check_database flower_delivery 'SELECT (SELECT count(*) FROM orders), (SELECT count(*) FROM clients), (SELECT count(*) FROM employees);' '21|14|10'
            check_database gruber 'SELECT (SELECT count(*) FROM salespeople), (SELECT count(*) FROM customers), count(*), sum(amt) FROM orders;' '5|7|10|26658.40'
            ;;
        *)
            printf 'Unexpected PostgreSQL major: %s\n' "$PG_MAJOR" >&2
            exit 1
            ;;
    esac

    touch "$PGDATA/.study-lab-ready"
)
