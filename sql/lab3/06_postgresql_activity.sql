-- Выполнять через прямое подключение к PostgreSQL во время нагрузки.
SELECT pid,
       usename,
       application_name,
       client_addr,
       state,
       wait_event_type,
       wait_event,
       backend_xid,
       backend_xmin,
       xact_start,
       left(query, 100) AS query_text
FROM pg_stat_activity
WHERE datname = current_database()
ORDER BY pid;

