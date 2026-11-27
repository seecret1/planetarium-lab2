#!/usr/bin/env bash
set -euo pipefail

until pg_isready -h coordinator-c -U postgres -d planetarium_coord; do sleep 2; done
until psql -h shard-b -U postgres -d postgres -Atc \
  "SELECT 1 FROM pg_database WHERE datname = 'planetarium_lookup'" | grep -qx 1; do
  sleep 2
done

subscription_exists="$(psql -h shard-b -U postgres -d planetarium_lookup -Atc \
  "SELECT 1 FROM pg_subscription WHERE subname = 'presenter_from_c'" || true)"

if [[ "$subscription_exists" != "1" ]]; then
  psql -h shard-b -U postgres -d planetarium_lookup --set=ON_ERROR_STOP=1 -c \
    "CREATE SUBSCRIPTION presenter_from_c CONNECTION 'host=coordinator-c port=5432 dbname=planetarium_coord user=logical_replicator password=logical_repl_pass' PUBLICATION presenter_publication WITH (copy_data = true, create_slot = true, enabled = true)"
fi

psql -h shard-b -U postgres -d planetarium_lookup --set=ON_ERROR_STOP=1 -c \
  "SELECT subname, pid, received_lsn, latest_end_lsn FROM pg_stat_subscription"
