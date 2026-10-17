DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'planetarium_owner') THEN
        CREATE ROLE planetarium_owner LOGIN PASSWORD 'planetarium_pass';
    END IF;
END
$$;

CREATE DATABASE planetarium OWNER planetarium_owner ENCODING 'UTF8';
CREATE DATABASE planetarium_copy OWNER planetarium_owner ENCODING 'UTF8';
