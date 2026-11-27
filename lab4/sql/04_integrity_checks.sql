-- Выполнять на A и B в базе planetarium_shard.
SET search_path TO planetarium, public;

SELECT node_name, shard_mod, initialized_at FROM shard_metadata;

SELECT count(*) AS bookings,
       count(DISTINCT session_id) AS sessions_with_bookings
FROM booking;

SELECT count(*) AS history_rows FROM booking_status_history;

-- Каждая проверка ниже должна вернуть 0.
SELECT count(*) AS orphan_visitors
FROM booking b LEFT JOIN visitor v ON v.person_id = b.visitor_id
WHERE v.person_id IS NULL;

SELECT count(*) AS orphan_sessions
FROM booking b LEFT JOIN planetarium_session s ON s.id = b.session_id
WHERE s.id IS NULL;

SELECT count(*) AS orphan_history
FROM booking_status_history h
LEFT JOIN booking b
  ON b.id = h.booking_id AND b.session_id = h.session_id
WHERE b.id IS NULL;

SELECT count(*) AS wrong_shard_rows
FROM booking b CROSS JOIN shard_metadata m
WHERE mod(b.session_id, 2) <> m.shard_mod;

SELECT count(*) AS invalid_history_dates
FROM booking_status_history h
JOIN booking b ON b.id = h.booking_id
WHERE h.changed_at < b.booked_at;

SELECT count(*) AS overbooked_sessions
FROM (
    SELECT s.id
    FROM planetarium_session s
    JOIN booking b ON b.session_id = s.id
    WHERE b.cancelled_at IS NULL
      AND b.status IN ('В ОБРАБОТКЕ'::status, 'УСПЕШНО'::status)
    GROUP BY s.id, s.capacity
    HAVING count(*) > s.capacity
) AS violations;

-- По шесть непустых диапазонных партиций на каждом шарде.
SELECT tableoid::regclass AS physical_partition, count(*) AS rows
FROM booking
WHERE id BETWEEN 1000001 AND 3000000
GROUP BY tableoid
ORDER BY tableoid::regclass::text;
