#!/usr/bin/env bash
set -u

export PGHOST=localhost
export PGPORT=5432
export PGDATABASE=planetarium_lab5
export PGSSLMODE=verify-full
export PGSSLROOTCERT=/certs/ca.crt

echo '=== ANALYST POSITIVE AND TLS ==='
PGUSER=analyst PGPASSWORD=analyst_pass psql -v ON_ERROR_STOP=1 -Atc \
  "SELECT session_user,current_user,count(*) FROM planetarium.booking;
   SELECT ssl,version,cipher FROM pg_stat_ssl WHERE pid=pg_backend_pid();"

echo '=== OPERATOR A VISIBLE ROWS ==='
PGUSER=operator_a PGPASSWORD=operator_a_pass psql -v ON_ERROR_STOP=1 -Atc \
  "SELECT area_code,id FROM planetarium.booking ORDER BY id;"

echo '=== OPERATOR B VISIBLE ROWS ==='
PGUSER=operator_b PGPASSWORD=operator_b_pass psql -v ON_ERROR_STOP=1 -Atc \
  "SELECT area_code,id FROM planetarium.booking ORDER BY id;"

set +e

echo '=== ANALYST HIDDEN COLUMN EXPECT 42501 ==='
PGUSER=analyst PGPASSWORD=analyst_pass psql -v ON_ERROR_STOP=1 -c \
  "SELECT service_note FROM planetarium.booking;"
echo "exit=$?"

echo '=== OPERATOR DELETE EXPECT 42501 ==='
PGUSER=operator_a PGPASSWORD=operator_a_pass psql -v ON_ERROR_STOP=1 -c \
  "DELETE FROM planetarium.booking WHERE id=1001 AND area_code='A';"
echo "exit=$?"

echo '=== OPERATOR FOREIGN INSERT EXPECT RLS ERROR ==='
PGUSER=operator_a PGPASSWORD=operator_a_pass psql -v ON_ERROR_STOP=1 -c \
  "INSERT INTO planetarium.booking(visitor_name,session_title,area_code,status)
   VALUES ('Нарушение','Учебный сеанс','B','НОВОЕ');"
echo "exit=$?"

echo '=== DIRECT PARTITION EXPECT 42501 ==='
PGUSER=operator_a PGPASSWORD=operator_a_pass psql -v ON_ERROR_STOP=1 -c \
  "SELECT * FROM planetarium.booking_area_a;"
echo "exit=$?"

echo '=== ANALYST SSL DISABLE EXPECT HBA REJECT ==='
PGUSER=analyst PGPASSWORD=analyst_pass PGSSLMODE=disable psql -v ON_ERROR_STOP=1 -c \
  "SELECT 1;"
echo "exit=$?"
