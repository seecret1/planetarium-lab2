SET search_path TO planetarium, public;

CREATE OR REPLACE FUNCTION save_person_history_version()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    next_version INTEGER;
BEGIN
    SELECT COALESCE(MAX(version), 0) + 1
    INTO next_version
    FROM planetarium.person_history
    WHERE person_id = NEW.id;

    INSERT INTO planetarium.person_history (
        person_id,
        version,
        first_name,
        last_name,
        middle_name,
        changed_at
    )
    VALUES (
        NEW.id,
        next_version,
        NEW.first_name,
        NEW.last_name,
        NEW.middle_name,
        CURRENT_TIMESTAMP
    );

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_person_history_after_update ON person;

CREATE TRIGGER trg_person_history_after_update
AFTER UPDATE OF first_name, last_name, middle_name
ON person
FOR EACH ROW
WHEN (
    OLD.first_name IS DISTINCT FROM NEW.first_name
    OR OLD.last_name IS DISTINCT FROM NEW.last_name
    OR OLD.middle_name IS DISTINCT FROM NEW.middle_name
)
EXECUTE FUNCTION save_person_history_version();
