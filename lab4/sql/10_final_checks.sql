-- C / planetarium_coord
SET search_path TO planetarium, public;

SELECT count(*) AS bookings_expected_2000000 FROM booking;
SELECT count(*) AS history_expected_4000000 FROM booking_status_history;
SELECT mod(session_id, 2) AS shard_mod, count(*)
FROM booking GROUP BY 1 ORDER BY 1;

-- Сверка набора ключей в обе стороны через EXCEPT ALL: оба результата равны 0.
SELECT count(*) AS keys_missing_after_migration
FROM (
    SELECT 1000000 + n AS id
    FROM generate_series(1, 2000000) AS g(n)
    EXCEPT ALL
    SELECT id FROM booking WHERE id BETWEEN 1000001 AND 3000000
) AS missing;

SELECT count(*) AS unexpected_keys_after_migration
FROM (
    SELECT id FROM booking WHERE id BETWEEN 1000001 AND 3000000
    EXCEPT ALL
    SELECT 1000000 + n AS id
    FROM generate_series(1, 2000000) AS g(n)
) AS unexpected;

-- Сверка значимых полей с детерминированным исходным набором.
WITH expected AS (
    SELECT 1000000 + n AS id,
           1000001 + ((n - 1) % 100000) AS visitor_id,
           1000001 + ((n - 1) / 100) AS session_id,
           CASE
               WHEN n % 20 BETWEEN 0 AND 15 THEN 'УСПЕШНО'::status
               WHEN n % 20 IN (16, 17) THEN 'ОТМЕНЕНО'::status
               WHEN n % 20 = 18 THEN 'ОТКЛОНЕНО'::status
               ELSE 'ОШИБКА'::status
           END AS status
    FROM generate_series(1, 2000000) AS g(n)
)
SELECT count(*) AS differing_meaningful_rows
FROM (
    (SELECT id, visitor_id, session_id, status FROM expected
     EXCEPT ALL
     SELECT id, visitor_id, session_id, status FROM booking)
    UNION ALL
    (SELECT id, visitor_id, session_id, status FROM booking
     EXCEPT ALL
     SELECT id, visitor_id, session_id, status FROM expected)
) AS differences;

-- A / planetarium_shard
-- SELECT pg_is_in_recovery();
-- SELECT state, sync_state FROM pg_stat_replication;

-- A_replica / planetarium_shard
-- SELECT pg_is_in_recovery(), pg_get_wal_replay_pause_state();

-- B / planetarium_lookup
-- SELECT subenabled FROM pg_subscription WHERE subname='presenter_from_c';
-- SELECT count(*) AS presenter_copy_expected_200 FROM planetarium.presenter;
