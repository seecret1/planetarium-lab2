SET search_path TO planetarium, public;

-- Ускоряет выборку последних успешных бронирований с LIMIT.
-- INCLUDE позволяет выполнить запрос без чтения строк из heap.
CREATE INDEX IF NOT EXISTS idx_booking_recent_success
    ON booking (booked_at DESC, id DESC)
    INCLUDE (visitor_id, session_id, status)
    WHERE status = 'УСПЕШНО'::status;

-- Ускоряет отбор бронирований по периоду и соединение с сеансами.
CREATE INDEX IF NOT EXISTS idx_booking_recent_session
    ON booking (booked_at, session_id)
    INCLUDE (status);

ANALYZE booking;
