#!/usr/bin/env bash
set -euo pipefail

psql --set=ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  --file=/lab4-sql/03_coordinator.sql

touch "$PGDATA/LAB4_READY"
