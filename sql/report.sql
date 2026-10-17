SET search_path TO planetarium, public;

SELECT
    CAST(s.starts_at AS DATE) AS session_date,
    s.id AS session_id,
    s.title,
    s.capacity,
    COUNT(b.id) FILTER (WHERE b.status = 'УСПЕШНО') AS occupied_places,
    s.capacity - COUNT(b.id) FILTER (WHERE b.status = 'УСПЕШНО') AS free_places,
    ROUND(
        100.0 * COUNT(b.id) FILTER (WHERE b.status = 'УСПЕШНО') / s.capacity,
        1
    ) AS occupancy_percent
FROM planetarium.planetarium_session s
LEFT JOIN planetarium.booking b ON b.session_id = s.id
GROUP BY s.id, s.title, s.starts_at, s.capacity
ORDER BY session_date, s.starts_at;
