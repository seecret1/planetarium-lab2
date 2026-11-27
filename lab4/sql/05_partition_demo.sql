-- Выполнять на A или B, planetarium_shard.
SET search_path TO planetarium, public;

-- Одна часть: ожидается одна диапазонная партиция.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM booking
WHERE id >= 1000001 AND id < 1010001;

-- Все части: Append по непустым партициям.
EXPLAIN (ANALYZE, BUFFERS)
SELECT status, count(*)
FROM booking
GROUP BY status;

-- Индекс внутри части: idx_booking_session_status.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, visitor_id, status
FROM booking
WHERE id >= 1000001 AND id < 1333335
  AND session_id = 1000002
  AND status = 'УСПЕШНО';

-- Маршрутизация через родителя в DEFAULT-партицию.
BEGIN;
INSERT INTO booking(
    id, visitor_id, session_id, booked_at, status
)
VALUES (
    3900002, 1000001, 1000002, clock_timestamp(), 'ОТКЛОНЕНО'
);
SELECT id, tableoid::regclass AS physical_partition
FROM booking WHERE id = 3900002;
ROLLBACK;
