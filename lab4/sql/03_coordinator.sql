\set ON_ERROR_STOP on

CREATE EXTENSION IF NOT EXISTS postgres_fdw;
DROP SCHEMA IF EXISTS planetarium CASCADE;
DROP SCHEMA IF EXISTS shard_a CASCADE;
DROP SCHEMA IF EXISTS shard_b CASCADE;
CREATE SCHEMA planetarium;
CREATE SCHEMA shard_a;
CREATE SCHEMA shard_b;
SET search_path TO planetarium, public;

CREATE TYPE status AS ENUM (
    'В ОБРАБОТКЕ', 'УСПЕШНО', 'ОТМЕНЕНО', 'ОТКЛОНЕНО', 'ОШИБКА'
);

CREATE SERVER shard_a_server FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (host 'shard-a', port '5432', dbname 'planetarium_shard');
CREATE SERVER shard_b_server FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (host 'shard-b', port '5432', dbname 'planetarium_shard');
CREATE USER MAPPING FOR postgres SERVER shard_a_server
OPTIONS (user 'postgres', password 'postgres');
CREATE USER MAPPING FOR postgres SERVER shard_b_server
OPTIONS (user 'postgres', password 'postgres');

CREATE FOREIGN TABLE shard_a.planetarium_session (
    id INTEGER NOT NULL,
    presenter_id INTEGER NOT NULL,
    title VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    starts_at TIMESTAMP NOT NULL,
    ends_at TIMESTAMP NOT NULL,
    capacity SMALLINT NOT NULL,
    CONSTRAINT ck_session_a CHECK (mod(id, 2) = 0)
) SERVER shard_a_server OPTIONS (schema_name 'planetarium', table_name 'planetarium_session');

CREATE FOREIGN TABLE shard_b.planetarium_session (
    id INTEGER NOT NULL,
    presenter_id INTEGER NOT NULL,
    title VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    starts_at TIMESTAMP NOT NULL,
    ends_at TIMESTAMP NOT NULL,
    capacity SMALLINT NOT NULL,
    CONSTRAINT ck_session_b CHECK (mod(id, 2) = 1)
) SERVER shard_b_server OPTIONS (schema_name 'planetarium', table_name 'planetarium_session');

CREATE TABLE planetarium_session (
    id INTEGER NOT NULL,
    presenter_id INTEGER NOT NULL,
    title VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    starts_at TIMESTAMP NOT NULL,
    ends_at TIMESTAMP NOT NULL,
    capacity SMALLINT NOT NULL
) PARTITION BY LIST ((mod(id, 2)));
ALTER TABLE planetarium_session ATTACH PARTITION shard_a.planetarium_session FOR VALUES IN (0);
ALTER TABLE planetarium_session ATTACH PARTITION shard_b.planetarium_session FOR VALUES IN (1);

CREATE FOREIGN TABLE shard_a.booking (
    id INTEGER NOT NULL,
    visitor_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    booked_at TIMESTAMP NOT NULL,
    status status NOT NULL,
    cancelled_at TIMESTAMP,
    cancellation_reason VARCHAR(200),
    CONSTRAINT ck_booking_a CHECK (mod(session_id, 2) = 0)
) SERVER shard_a_server OPTIONS (schema_name 'planetarium', table_name 'booking');

CREATE FOREIGN TABLE shard_b.booking (
    id INTEGER NOT NULL,
    visitor_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    booked_at TIMESTAMP NOT NULL,
    status status NOT NULL,
    cancelled_at TIMESTAMP,
    cancellation_reason VARCHAR(200),
    CONSTRAINT ck_booking_b CHECK (mod(session_id, 2) = 1)
) SERVER shard_b_server OPTIONS (schema_name 'planetarium', table_name 'booking');

CREATE TABLE booking (
    id INTEGER NOT NULL,
    visitor_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    booked_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status status NOT NULL,
    cancelled_at TIMESTAMP,
    cancellation_reason VARCHAR(200)
) PARTITION BY LIST ((mod(session_id, 2)));
ALTER TABLE booking ATTACH PARTITION shard_a.booking FOR VALUES IN (0);
ALTER TABLE booking ATTACH PARTITION shard_b.booking FOR VALUES IN (1);

CREATE FOREIGN TABLE shard_a.booking_status_history (
    id BIGINT NOT NULL,
    booking_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    status status NOT NULL,
    changed_at TIMESTAMP NOT NULL,
    CONSTRAINT ck_history_a CHECK (mod(session_id, 2) = 0)
) SERVER shard_a_server OPTIONS (schema_name 'planetarium', table_name 'booking_status_history');

CREATE FOREIGN TABLE shard_b.booking_status_history (
    id BIGINT NOT NULL,
    booking_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    status status NOT NULL,
    changed_at TIMESTAMP NOT NULL,
    CONSTRAINT ck_history_b CHECK (mod(session_id, 2) = 1)
) SERVER shard_b_server OPTIONS (schema_name 'planetarium', table_name 'booking_status_history');

CREATE TABLE booking_status_history (
    id BIGINT NOT NULL,
    booking_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    status status NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) PARTITION BY LIST ((mod(session_id, 2)));
ALTER TABLE booking_status_history ATTACH PARTITION shard_a.booking_status_history FOR VALUES IN (0);
ALTER TABLE booking_status_history ATTACH PARTITION shard_b.booking_status_history FOR VALUES IN (1);

CREATE TABLE presenter (
    person_id INTEGER PRIMARY KEY,
    topic VARCHAR(100) NOT NULL
);
INSERT INTO presenter(person_id, topic)
SELECT 200000 + n,
       (ARRAY['Астрономия', 'Космонавтика', 'Астрофизика',
              'История освоения космоса', 'Наблюдательная астрономия'])
       [1 + ((n - 1) % 5)]
FROM generate_series(1, 200) AS g(n);

CREATE ROLE logical_replicator WITH LOGIN REPLICATION PASSWORD 'logical_repl_pass';
GRANT CONNECT ON DATABASE planetarium_coord TO logical_replicator;
GRANT USAGE ON SCHEMA planetarium TO logical_replicator;
GRANT SELECT ON planetarium.presenter TO logical_replicator;
CREATE PUBLICATION presenter_publication FOR TABLE planetarium.presenter;

ANALYZE planetarium.presenter;
