SET search_path TO planetarium, public;

-- PID текущего подключения.
SELECT pg_backend_pid() AS current_session_pid;

-- Возвращает NULL, если текущей транзакции ещё не назначен XID.
SELECT pg_current_xact_id_if_assigned() AS xid_before_assignment;

BEGIN;

-- Назначает и возвращает номер текущей транзакции PostgreSQL (xid8).
SELECT pg_current_xact_id() AS current_transaction_id;

-- Старый совместимый способ получить числовой идентификатор.
SELECT txid_current() AS legacy_transaction_id;

-- Служебные номера версий строк: xmin создал версию, xmax удалил/заменил её.
SELECT ctid, xmin, xmax, id, first_name, last_name, middle_name
FROM planetarium.person
ORDER BY id;

COMMIT;

-- Активные транзакции во всех подключениях.
-- Для просмотра чужих запросов могут потребоваться дополнительные права.
SELECT pid,
       usename,
       datname,
       state,
       backend_xid,
       backend_xmin,
       xact_start,
       query_start,
       query
FROM pg_stat_activity
WHERE datname = current_database()
ORDER BY xact_start NULLS LAST, pid;

