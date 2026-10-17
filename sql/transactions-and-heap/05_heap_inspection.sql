SET search_path TO planetarium, public;

-- PostgreSQL хранит обычные таблицы в heap-файлах.
-- Размер только heap-файла таблицы.
SELECT pg_size_pretty(pg_relation_size('planetarium.person')) AS heap_size;

-- Heap вместе с TOAST, но без индексов.
SELECT pg_size_pretty(pg_table_size('planetarium.person')) AS table_size;

-- Таблица вместе с индексами и TOAST.
SELECT pg_size_pretty(pg_total_relation_size('planetarium.person')) AS total_size;

-- Число heap-страниц размером block_size.
SELECT current_setting('block_size')::integer AS block_size_bytes,
       ceil(
           pg_relation_size('planetarium.person')::numeric /
           current_setting('block_size')::integer
       ) AS heap_pages;

-- Приблизительное количество живых и мёртвых версий строк.
SELECT schemaname,
       relname,
       n_live_tup,
       n_dead_tup,
       last_vacuum,
       last_autovacuum,
       last_analyze,
       last_autoanalyze
FROM pg_stat_user_tables
WHERE schemaname = 'planetarium'
ORDER BY relname;

-- ctid показывает физическое положение версии строки: (страница, позиция).
-- xmin — транзакция, создавшая версию; xmax — удалившая/заменившая её.
SELECT ctid, xmin, xmax, tableoid::regclass AS table_name,
       id, first_name, last_name, middle_name
FROM planetarium.person
ORDER BY ctid;
