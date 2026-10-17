SET search_path TO planetarium, public;

-- СЕССИЯ B. Запускайте, пока UPDATE из сессии A ещё не завершён.
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

SELECT pg_backend_pid() AS session_pid,
       pg_current_xact_id() AS transaction_id,
       current_setting('transaction_isolation') AS requested_isolation_level;

-- PostgreSQL не покажет незакоммиченную фамилию из сессии A.
-- Будет видна последняя зафиксированная версия строки.
SELECT id, first_name, last_name, middle_name
FROM person
WHERE id = 304;

COMMIT;

-- Итог: грязного чтения нет, поскольку READ UNCOMMITTED в PostgreSQL
-- имеет поведение READ COMMITTED.

