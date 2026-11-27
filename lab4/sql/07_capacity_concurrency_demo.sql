-- Две вкладки pgAdmin, подключение к нужному физическому шарду.
-- Пример использует A и сеанс 1000002.

-- Подготовка: создаёт тестовый сеанс с одним местом.
-- Выполнить один раз и оставить данные для двух сессий.
SET search_path TO planetarium, public;
INSERT INTO planetarium_session(
    id, presenter_id, title, starts_at, ends_at, capacity
) VALUES (
    4000002, 200001, 'Проверка конкурентной вместимости',
    clock_timestamp() + interval '1 day',
    clock_timestamp() + interval '1 day 1 hour', 1
)
ON CONFLICT (id) DO NOTHING;

-- СЕССИЯ 1:
-- BEGIN;
-- INSERT INTO booking(id, visitor_id, session_id, status)
-- VALUES (4000002, 1000001, 4000002, 'УСПЕШНО');
-- SELECT pg_sleep(10);
-- COMMIT;

-- СЕССИЯ 2 (запустить во время pg_sleep):
-- BEGIN;
-- INSERT INTO booking(id, visitor_id, session_id, status)
-- VALUES (4000004, 1000002, 4000002, 'УСПЕШНО');
-- Ожидается check_violation после завершения первой транзакции.
-- ROLLBACK;

-- Очистка:
-- DELETE FROM booking WHERE session_id = 4000002;
-- DELETE FROM planetarium_session WHERE id = 4000002;
