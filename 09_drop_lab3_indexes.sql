SET search_path TO planetarium, public;

DROP INDEX IF EXISTS idx_booking_recent_success;
DROP INDEX IF EXISTS idx_booking_recent_session;

ANALYZE booking;
