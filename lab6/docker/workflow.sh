#!/usr/bin/env bash
set -euo pipefail

psql --set=ON_ERROR_STOP=1 --username postgres --dbname planetarium_lab6 <<'SQL'
DROP TABLE IF EXISTS public.lab6_control;
CREATE TABLE public.lab6_control (
    id integer PRIMARY KEY,
    name text NOT NULL
);
INSERT INTO public.lab6_control VALUES (1, 'Звёздное небо');
SQL

rm -f /backup/lab6.dump
pg_dump \
  --username postgres \
  --dbname planetarium_lab6 \
  --format=custom \
  --table=public.lab6_control \
  --file=/backup/lab6.dump

psql --set=ON_ERROR_STOP=1 --username postgres --dbname planetarium_lab6 <<'SQL'
INSERT INTO public.lab6_control VALUES (2, 'Глубокий космос');
DELETE FROM public.lab6_control WHERE id = 1;
SQL

psql --set=ON_ERROR_STOP=1 --username postgres --dbname postgres <<'SQL'
DROP DATABASE IF EXISTS lab6_restore WITH (FORCE);
CREATE DATABASE lab6_restore OWNER postgres;
SQL

pg_restore \
  --username postgres \
  --dbname lab6_restore \
  --exit-on-error \
  /backup/lab6.dump

psql --set=ON_ERROR_STOP=1 --username postgres --dbname planetarium_lab6 <<'SQL'
INSERT INTO public.lab6_control(id, name)
SELECT id, name
FROM dblink('dbname=lab6_restore',
            'SELECT id, name FROM public.lab6_control WHERE id = 1')
     AS restored(id integer, name text)
ON CONFLICT (id) DO NOTHING;
SQL
