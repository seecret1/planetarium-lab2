-- Выполнять администратором; итоговое состояние остаётся безопасным.
GRANT SELECT (service_note) ON planetarium.booking TO analyst;
SET SESSION AUTHORIZATION analyst;
SELECT id, service_note FROM planetarium.booking ORDER BY id;
RESET SESSION AUTHORIZATION;

REVOKE SELECT (service_note) ON planetarium.booking FROM analyst;

-- В новом подключении analyst следующий запрос должен дать SQLSTATE 42501:
-- SELECT id, service_note FROM planetarium.booking;
