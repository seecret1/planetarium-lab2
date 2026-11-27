\set ON_ERROR_STOP on

DROP SCHEMA IF EXISTS planetarium CASCADE;
CREATE SCHEMA planetarium;
SET search_path TO planetarium, public;

CREATE TYPE status AS ENUM (
    'В ОБРАБОТКЕ',
    'УСПЕШНО',
    'ОТМЕНЕНО',
    'ОТКЛОНЕНО',
    'ОШИБКА'
);

CREATE TABLE shard_metadata (
    node_name TEXT PRIMARY KEY,
    shard_mod SMALLINT NOT NULL CHECK (shard_mod IN (0, 1)),
    initialized_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
INSERT INTO shard_metadata(node_name, shard_mod) VALUES (:'node_name', :shard_mod);

CREATE TABLE person (
    id INTEGER PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50)
);

CREATE TABLE presenter (
    person_id INTEGER PRIMARY KEY REFERENCES person(id),
    topic VARCHAR(100) NOT NULL
);

CREATE TABLE visitor (
    person_id INTEGER PRIMARY KEY REFERENCES person(id),
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE planetarium_session (
    id INTEGER PRIMARY KEY,
    presenter_id INTEGER NOT NULL REFERENCES presenter(person_id),
    title VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    starts_at TIMESTAMP NOT NULL,
    ends_at TIMESTAMP NOT NULL,
    capacity SMALLINT NOT NULL CHECK (capacity > 0),
    CONSTRAINT ck_session_shard
        CHECK (mod(id, 2) = :shard_mod)
);

CREATE TABLE booking (
    id INTEGER NOT NULL,
    visitor_id INTEGER NOT NULL REFERENCES visitor(person_id),
    session_id INTEGER NOT NULL REFERENCES planetarium_session(id),
    booked_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status status NOT NULL,
    cancelled_at TIMESTAMP,
    cancellation_reason VARCHAR(200),
    CONSTRAINT pk_booking PRIMARY KEY (id),
    CONSTRAINT uq_booking_id_session UNIQUE (id, session_id),
    CONSTRAINT ck_booking_shard CHECK (mod(session_id, 2) = :shard_mod),
    CONSTRAINT ck_booking_cancelled_fields CHECK (
        (status = 'ОТМЕНЕНО' AND cancelled_at IS NOT NULL)
        OR (status <> 'ОТМЕНЕНО' AND cancelled_at IS NULL)
    )
) PARTITION BY RANGE (id);

CREATE TABLE booking_p01 PARTITION OF booking FOR VALUES FROM (1000001) TO (1333335);
CREATE TABLE booking_p02 PARTITION OF booking FOR VALUES FROM (1333335) TO (1666669);
CREATE TABLE booking_p03 PARTITION OF booking FOR VALUES FROM (1666669) TO (2000003);
CREATE TABLE booking_p04 PARTITION OF booking FOR VALUES FROM (2000003) TO (2333337);
CREATE TABLE booking_p05 PARTITION OF booking FOR VALUES FROM (2333337) TO (2666671);
CREATE TABLE booking_p06 PARTITION OF booking FOR VALUES FROM (2666671) TO (3000001);
CREATE TABLE booking_p_default PARTITION OF booking DEFAULT;

CREATE INDEX idx_booking_session_id ON booking(session_id);
CREATE INDEX idx_booking_visitor_id ON booking(visitor_id);
CREATE INDEX idx_booking_status ON booking(status);
CREATE INDEX idx_booking_session_status ON booking(session_id, status)
    WHERE cancelled_at IS NULL;

CREATE TABLE booking_status_history (
    id BIGINT NOT NULL,
    booking_id INTEGER NOT NULL,
    session_id INTEGER NOT NULL,
    status status NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_booking_status_history PRIMARY KEY (id, booking_id),
    CONSTRAINT fk_history_booking
        FOREIGN KEY (booking_id, session_id)
        REFERENCES booking(id, session_id) ON DELETE CASCADE,
    CONSTRAINT ck_history_shard CHECK (mod(session_id, 2) = :shard_mod)
) PARTITION BY RANGE (booking_id);

CREATE TABLE booking_status_history_p01 PARTITION OF booking_status_history FOR VALUES FROM (1000001) TO (1333335);
CREATE TABLE booking_status_history_p02 PARTITION OF booking_status_history FOR VALUES FROM (1333335) TO (1666669);
CREATE TABLE booking_status_history_p03 PARTITION OF booking_status_history FOR VALUES FROM (1666669) TO (2000003);
CREATE TABLE booking_status_history_p04 PARTITION OF booking_status_history FOR VALUES FROM (2000003) TO (2333337);
CREATE TABLE booking_status_history_p05 PARTITION OF booking_status_history FOR VALUES FROM (2333337) TO (2666671);
CREATE TABLE booking_status_history_p06 PARTITION OF booking_status_history FOR VALUES FROM (2666671) TO (3000001);
CREATE TABLE booking_status_history_p_default PARTITION OF booking_status_history DEFAULT;

CREATE INDEX idx_history_booking_id ON booking_status_history(booking_id);
CREATE INDEX idx_history_changed_at ON booking_status_history(changed_at);

CREATE OR REPLACE FUNCTION enforce_session_capacity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    allowed_capacity INTEGER;
    occupied_places INTEGER;
BEGIN
    IF NEW.cancelled_at IS NULL
       AND NEW.status IN (
           'В ОБРАБОТКЕ'::planetarium.status,
           'УСПЕШНО'::planetarium.status
       ) THEN
        PERFORM pg_advisory_xact_lock(7919, NEW.session_id);

        SELECT capacity INTO allowed_capacity
        FROM planetarium.planetarium_session
        WHERE id = NEW.session_id
        FOR KEY SHARE;

        IF allowed_capacity IS NULL THEN
            RAISE EXCEPTION 'Сеанс % отсутствует на текущем шарде', NEW.session_id;
        END IF;

        SELECT count(*) INTO occupied_places
        FROM planetarium.booking
        WHERE session_id = NEW.session_id
          AND cancelled_at IS NULL
          AND status IN (
              'В ОБРАБОТКЕ'::planetarium.status,
              'УСПЕШНО'::planetarium.status
          )
          AND id IS DISTINCT FROM NEW.id;

        IF occupied_places >= allowed_capacity THEN
            RAISE EXCEPTION 'Вместимость сеанса % исчерпана: % мест',
                NEW.session_id, allowed_capacity
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_booking_capacity
BEFORE INSERT OR UPDATE OF session_id, status, cancelled_at ON booking
FOR EACH ROW EXECUTE FUNCTION enforce_session_capacity();

CREATE OR REPLACE FUNCTION save_booking_status_history()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO planetarium.booking_status_history(
        id, booking_id, session_id, status, changed_at
    ) VALUES (
        (NEW.id::bigint * 10) + 9,
        NEW.id,
        NEW.session_id,
        NEW.status,
        clock_timestamp()
    );
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_booking_status_history
AFTER UPDATE OF status ON booking
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION save_booking_status_history();

GRANT USAGE ON SCHEMA planetarium TO PUBLIC;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA planetarium TO PUBLIC;
