-- Выполнять на A и B только при обновлении уже созданного стенда.
CREATE OR REPLACE FUNCTION planetarium.enforce_session_capacity()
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
