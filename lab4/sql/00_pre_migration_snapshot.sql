-- Выполнять в исходной базе лабораторной 3 до запуска нового контура.
-- Исходный Docker-том не изменяется, поэтому он является обратимой точкой возврата.
SET search_path TO planetarium, public;

SELECT current_database() AS database_name,
       current_setting('server_version') AS server_version,
       clock_timestamp() AS captured_at;

SELECT count(*) AS bookings,
       min(id) AS min_id,
       max(id) AS max_id,
       sum(id::bigint) AS id_sum
FROM booking
WHERE id BETWEEN 1000001 AND 3000000;

SELECT count(*) AS history_rows,
       min(booking_id) AS min_booking_id,
       max(booking_id) AS max_booking_id,
       sum(booking_id::bigint) AS booking_id_sum
FROM booking_status_history
WHERE booking_id BETWEEN 1000001 AND 3000000;

SELECT count(*) - count(DISTINCT id) AS duplicate_booking_ids
FROM booking WHERE id BETWEEN 1000001 AND 3000000;

SELECT count(*) AS orphan_history
FROM booking_status_history h
LEFT JOIN booking b ON b.id = h.booking_id
WHERE h.booking_id BETWEEN 1000001 AND 3000000
  AND b.id IS NULL;
