#!/usr/bin/env bash
set -euo pipefail

echo "Initializing shard ${NODE_NAME} with modulo ${SHARD_MOD}"

psql --set=ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --set=shard_mod="$SHARD_MOD" \
  --set=node_name="$NODE_NAME" \
  --file=/lab4-sql/01_shard_schema.sql

psql --set=ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --set=shard_mod="$SHARD_MOD" \
  --set=node_name="$NODE_NAME" \
  --file=/lab4-sql/02_shard_seed.sql

if [[ "$NODE_NAME" == "A" ]]; then
  psql --set=ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
CREATE ROLE physical_replicator WITH LOGIN REPLICATION PASSWORD 'physical_repl_pass';
SELECT pg_create_physical_replication_slot('a_replica_slot')
WHERE NOT EXISTS (
    SELECT 1 FROM pg_replication_slots WHERE slot_name = 'a_replica_slot'
);
SQL
fi

if [[ "$NODE_NAME" == "B" ]]; then
  psql --set=ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres <<'SQL'
SELECT 'CREATE DATABASE planetarium_lookup'
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'planetarium_lookup')\gexec
SQL
  psql --set=ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname planetarium_lookup <<'SQL'
CREATE SCHEMA IF NOT EXISTS planetarium;
CREATE TABLE IF NOT EXISTS planetarium.presenter (
    person_id INTEGER PRIMARY KEY,
    topic VARCHAR(100) NOT NULL
);
SQL
fi

touch "$PGDATA/LAB4_READY"
