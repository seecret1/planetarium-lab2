-- Выполнять в одном окне под analyst.
PREPARE find_booking(text) AS
SELECT id, visitor_name, session_title, area_code, status
FROM planetarium.booking
WHERE visitor_name = $1
ORDER BY id;

EXECUTE find_booking('Иван Петров');
EXECUTE find_booking('O''Connor');

DEALLOCATE find_booking;
