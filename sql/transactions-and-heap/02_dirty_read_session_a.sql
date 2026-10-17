SET search_path TO planetarium, public;

-- СЕССИЯ A. Выполняйте команды по порядку в первой SQL-консоли.
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT pg_backend_pid() AS session_pid,
       pg_current_xact_id() AS transaction_id,
       current_setting('transaction_isolation') AS isolation_level;

SELECT id, first_name, last_name, middle_name
FROM person
WHERE id = 304;

-- Изменение видно в сессии A, но ещё не зафиксировано.
UPDATE person
SET last_name = 'ГРЯЗНОЕ_ЧТЕНИЕ_ТЕСТ'
WHERE id = 304;

SELECT id, first_name, last_name, middle_name
FROM person
WHERE id = 304;

-- ОСТАНОВИТЕСЬ ЗДЕСЬ и выполните 03_dirty_read_session_b.sql
-- во второй консоли. Не закрывайте эту транзакцию.

-- После проверки во второй консоли отмените тестовое изменение.
ROLLBACK;

SELECT id, first_name, last_name, middle_name
FROM person
WHERE id = 304;

