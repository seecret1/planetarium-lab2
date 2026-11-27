-- Выполнять на C, база planetarium_coord.
SET search_path TO planetarium, public;

-- Суммарный объём: 2 000 000 операций и 4 000 000 строк истории.
SELECT count(*) AS bookings_total FROM booking;
SELECT count(*) AS history_total FROM booking_status_history;

-- Баланс: на каждом шарде должно быть по 50% операций.
SELECT mod(session_id, 2) AS shard_mod, count(*) AS rows
FROM booking GROUP BY 1 ORDER BY 1;

-- Одна группа. План должен содержать один Foreign Scan и Remote SQL только A.
EXPLAIN (ANALYZE, VERBOSE, BUFFERS)
SELECT status, count(*)
FROM booking
WHERE mod(session_id, 2) = 0
  AND session_id = 1000002
GROUP BY status;

-- Общий отчёт. Участвуют оба Foreign Scan; финальное объединение выполняет C.
EXPLAIN (ANALYZE, VERBOSE, BUFFERS)
SELECT status, count(*)
FROM booking
GROUP BY status
ORDER BY status;

-- Запись через C маршрутизируется на A, потому что session_id чётный.
BEGIN;
INSERT INTO booking(
    id, visitor_id, session_id, booked_at, status
) VALUES (
    3900002, 1000001, 1000002, clock_timestamp(), 'ОТКЛОНЕНО'
);
INSERT INTO booking_status_history(
    id, booking_id, session_id, status, changed_at
) VALUES (
    39000020, 3900002, 1000002, 'ОТКЛОНЕНО', clock_timestamp()
);
SELECT id, session_id, tableoid::regclass AS routed_foreign_partition
FROM booking WHERE id = 3900002;
ROLLBACK;

-- Отрицательный тест: нечётный session_id не может попасть на A при прямой записи.
-- Выполнять отдельно на A; ожидается ck_booking_shard.
-- INSERT INTO planetarium.booking(id, visitor_id, session_id, status)
-- VALUES (3900001, 1000001, 1000001, 'ОТКЛОНЕНО');
