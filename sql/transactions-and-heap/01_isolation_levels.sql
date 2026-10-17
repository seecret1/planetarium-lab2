SET search_path TO planetarium, public;

-- Уровень по умолчанию для новых транзакций текущей сессии.
SHOW default_transaction_isolation;

-- Уровень текущей транзакции.
SHOW transaction_isolation;

-- Вариант 1: уровень только для одной транзакции.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SHOW transaction_isolation;
SELECT count(*) AS person_count FROM person;
COMMIT;

-- Вариант 2: SET TRANSACTION должен быть первой командой после BEGIN.
BEGIN;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SHOW transaction_isolation;
SELECT count(*) AS booking_count FROM booking;
COMMIT;

-- Вариант 3: изменить уровень по умолчанию для текущего подключения.
SET SESSION CHARACTERISTICS AS TRANSACTION
    ISOLATION LEVEL READ COMMITTED;
SHOW default_transaction_isolation;

-- Доступные уровни:
-- READ UNCOMMITTED  -- в PostgreSQL работает как READ COMMITTED;
-- READ COMMITTED    -- уровень PostgreSQL по умолчанию;
-- REPEATABLE READ   -- один снимок данных на всю транзакцию;
-- SERIALIZABLE      -- максимальная изоляция, возможна ошибка сериализации.

