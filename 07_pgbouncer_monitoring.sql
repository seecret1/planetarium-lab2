-- А. Нагрузочный запрос. Запускается одновременно в 1, 4 или 8 окнах.
SELECT
    pg_backend_pid() AS backend_pid,
    clock_timestamp() AS started_at,
    pg_sleep(10),
    clock_timestamp() AS finished_at;

-- В. Выполняется в виртуальной административной БД pgbouncer.
SHOW POOLS;
SHOW CLIENTS;
SHOW SERVERS;
SHOW STATS;
