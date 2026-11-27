SET search_path TO planetarium, public;

-- Удаление индексов позволяет повторно получить планы запросов
-- до оптимизации и сравнить их с планами после V6.
DROP INDEX IF EXISTS idx_booking_recent_success;
DROP INDEX IF EXISTS idx_booking_recent_session;

ANALYZE planetarium.booking;
