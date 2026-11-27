SET search_path TO planetarium, public;

-- Индекс для фильтра по успешному статусу и выдачи уже в нужном порядке.
CREATE INDEX IF NOT EXISTS idx_booking_recent_success
    ON planetarium.booking (booked_at DESC, id DESC)
    INCLUDE (visitor_id, session_id, status)
    WHERE status = 'УСПЕШНО'::planetarium.status;

-- Индекс для фильтра по периоду и последующего соединения с сеансом.
CREATE INDEX IF NOT EXISTS idx_booking_recent_session
    ON planetarium.booking (booked_at, session_id)
    INCLUDE (status);

ANALYZE planetarium.booking;


