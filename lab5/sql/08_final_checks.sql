-- Администратор: контроль итогового безопасного состояния.
SELECT count(*) AS control_rows_expected_4
FROM planetarium.booking;

SELECT area_code, count(*) AS rows_expected_2
FROM planetarium.booking
GROUP BY area_code
ORDER BY area_code;

SELECT has_table_privilege('analyst', 'planetarium.booking', 'UPDATE')
       AS analyst_update_expected_false,
       has_column_privilege('analyst', 'planetarium.booking', 'service_note', 'SELECT')
       AS analyst_service_note_expected_false,
       has_table_privilege('operator_a', 'planetarium.booking', 'DELETE')
       AS operator_delete_expected_false;

SELECT id, visitor_name, area_code, status
FROM planetarium.booking
WHERE id IN (1001, 2001)
ORDER BY id;
