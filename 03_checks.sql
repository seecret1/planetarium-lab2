SET search_path TO planetarium, public;

-- Фактический объём таблиц.
SELECT relname AS table_name,
       n_live_tup AS estimated_rows,
       pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables
WHERE schemaname = 'planetarium'
ORDER BY relname;

SELECT count(*) AS bookings_total,
       count(*) FILTER (WHERE id BETWEEN 1000001 AND 3000000) AS bookings_lab3
FROM planetarium.booking;

SELECT count(*) AS history_total,
       count(*) FILTER (
           WHERE booking_id BETWEEN 1000001 AND 3000000
       ) AS history_lab3
FROM planetarium.booking_status_history;

-- Все проверки ниже должны вернуть 0 строк либо значение 0.

-- Осиротевшие бронирования без посетителя.
SELECT count(*) AS orphan_booking_visitors
FROM planetarium.booking b
LEFT JOIN planetarium.visitor v ON v.person_id = b.visitor_id
WHERE v.person_id IS NULL;

-- Осиротевшие бронирования без сеанса.
SELECT count(*) AS orphan_booking_sessions
FROM planetarium.booking b
LEFT JOIN planetarium.planetarium_session s ON s.id = b.session_id
WHERE s.id IS NULL;

-- Осиротевшие строки истории.
SELECT count(*) AS orphan_history_rows
FROM planetarium.booking_status_history h
LEFT JOIN planetarium.booking b ON b.id = h.booking_id
WHERE b.id IS NULL;

-- Успешных бронирований не должно быть больше вместимости сеанса.
SELECT s.id,
       s.capacity,
       count(*) FILTER (WHERE b.status = 'УСПЕШНО') AS successful_bookings
FROM planetarium.planetarium_session s
JOIN planetarium.booking b ON b.session_id = s.id
WHERE s.id BETWEEN 1000001 AND 1020000
GROUP BY s.id, s.capacity
HAVING count(*) FILTER (WHERE b.status = 'УСПЕШНО') > s.capacity
LIMIT 20;

-- В каждом синтетическом сеансе должно быть ровно 100 бронирований.
SELECT s.id, count(b.id) AS booking_count
FROM planetarium.planetarium_session s
LEFT JOIN planetarium.booking b ON b.session_id = s.id
WHERE s.id BETWEEN 1000001 AND 1020000
GROUP BY s.id
HAVING count(b.id) <> 100
LIMIT 20;

-- Для каждого синтетического бронирования две строки истории:
-- «В ОБРАБОТКЕ» и итоговый статус основной записи.
SELECT b.id,
       count(h.id) AS history_count,
       count(*) FILTER (WHERE h.status = 'В ОБРАБОТКЕ') AS processing_count,
       count(*) FILTER (WHERE h.status = b.status) AS final_status_count
FROM planetarium.booking b
LEFT JOIN planetarium.booking_status_history h ON h.booking_id = b.id
WHERE b.id BETWEEN 1000001 AND 3000000
GROUP BY b.id
HAVING count(h.id) <> 2
    OR count(*) FILTER (WHERE h.status = 'В ОБРАБОТКЕ') <> 1
    OR count(*) FILTER (WHERE h.status = b.status) <> 1
LIMIT 20;

-- События истории не должны происходить раньше создания бронирования.
SELECT count(*) AS invalid_history_dates
FROM planetarium.booking_status_history h
JOIN planetarium.booking b ON b.id = h.booking_id
WHERE h.changed_at < b.booked_at;


