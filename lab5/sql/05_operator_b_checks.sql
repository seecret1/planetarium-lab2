-- Отдельное подключение operator_b.
SELECT session_user, current_user;

-- Тот же запрос возвращает только две строки области B.
SELECT id, visitor_name, area_code, status
FROM planetarium.booking ORDER BY id;

-- Контрольная строка B не должна измениться после опыта operator_a.
SELECT id, visitor_name, area_code, status
FROM planetarium.booking
WHERE id = 2001 AND area_code = 'B';
