SET search_path TO planetarium, public;

DROP INDEX IF EXISTS idx_booking_recent_success;
DROP INDEX IF EXISTS idx_booking_recent_session;
ANALYZE planetarium.booking;

-- Запрос A. Последние успешные бронирования.
EXPLAIN (ANALYZE, BUFFERS, SETTINGS)
SELECT id,
       visitor_id,
       session_id,
       booked_at,
       status
FROM planetarium.booking
WHERE status = 'УСПЕШНО'
  AND booked_at >= TIMESTAMP '2027-03-01 00:00:00'
ORDER BY booked_at DESC, id DESC
LIMIT 100;

-- Запрос B. Самые популярные ведущие за недавний период.
EXPLAIN (ANALYZE, BUFFERS, SETTINGS)
SELECT p.id AS presenter_id,
       p.last_name || ' ' || p.first_name AS presenter_name,
       count(*) AS booking_count,
       count(*) FILTER (WHERE b.status = 'УСПЕШНО') AS successful_count
FROM planetarium.booking b
JOIN planetarium.planetarium_session s ON s.id = b.session_id
JOIN planetarium.presenter pr ON pr.person_id = s.presenter_id
JOIN planetarium.person p ON p.id = pr.person_id
WHERE b.booked_at >= TIMESTAMP '2027-03-01 00:00:00'
GROUP BY p.id, p.last_name, p.first_name
ORDER BY booking_count DESC, p.id
LIMIT 20;


