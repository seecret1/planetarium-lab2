#!/usr/bin/env bash
set -euo pipefail

if [[ ! -s "$PGDATA/PG_VERSION" ]]; then
  if [[ "$PGDATA" != "/var/lib/postgresql/18/docker" ]]; then
    echo "Refusing to initialize unexpected PGDATA: $PGDATA" >&2
    exit 1
  fi
  mkdir -p "$PGDATA"
  rm -rf "${PGDATA:?}"/*
  chown postgres:postgres "$PGDATA"
  until pg_isready -h shard-a -p 5432 -U postgres -d planetarium_shard; do
    sleep 2
  done
  gosu postgres pg_basebackup \
    --host=shard-a \
    --port=5432 \
    --username=physical_replicator \
    --pgdata="$PGDATA" \
    --write-recovery-conf \
    --slot=a_replica_slot \
    --wal-method=stream \
    --checkpoint=fast \
    --progress
  chmod 0700 "$PGDATA"
fi

chown -R postgres:postgres "$PGDATA"
chmod 0700 "$PGDATA"
exec gosu postgres postgres -c hot_standby=on -c listen_addresses='*' \
  -c hba_file=/etc/postgresql/lab4-pg_hba.conf
