-- Отдельное подключение analyst, БД planetarium_lab5, TLS verify-full.
SELECT session_user, current_user;

SELECT id, visitor_name, session_title, area_code, status, created_at
FROM planetarium.booking
ORDER BY id;

-- Отрицательные проверки выполнять отдельно: ожидается SQLSTATE 42501.
-- SELECT id, service_note FROM planetarium.booking;
-- UPDATE planetarium.booking SET status = 'ОТМЕНЕНО' WHERE id = 1001;

SELECT ssl, version, cipher
FROM pg_stat_ssl
WHERE pid = pg_backend_pid();
