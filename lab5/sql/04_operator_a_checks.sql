-- Отдельное подключение operator_a.
SELECT session_user, current_user;

-- Видны только две строки области A.
SELECT id, visitor_name, area_code, status
FROM planetarium.booking ORDER BY id;

-- Своя строка: UPDATE 1, результат откатывается.
BEGIN;
UPDATE planetarium.booking
SET status = 'ОТМЕНЕНО'
WHERE id = 1001 AND area_code = 'A';
SELECT id, area_code, status FROM planetarium.booking WHERE id = 1001;
ROLLBACK;

-- Чужая строка скрыта RLS: UPDATE 0.
BEGIN;
UPDATE planetarium.booking
SET status = 'ОТМЕНЕНО'
WHERE id = 2001 AND area_code = 'B';
ROLLBACK;

-- Корректная вставка области A проходит и откатывается.
BEGIN;
INSERT INTO planetarium.booking(visitor_name, session_title, area_code, status)
VALUES ('Контроль A', 'Учебный сеанс', 'A', 'НОВОЕ');
ROLLBACK;

-- Выполнять отдельно: чужая область отклоняется WITH CHECK.
-- INSERT INTO planetarium.booking(visitor_name, session_title, area_code, status)
-- VALUES ('Нарушение', 'Учебный сеанс', 'B', 'НОВОЕ');

-- Выполнять отдельно: DELETE запрещён правами, SQLSTATE 42501.
-- DELETE FROM planetarium.booking WHERE id = 1001 AND area_code = 'A';

-- Альтернативный прямой маршрут к партиции запрещён.
-- SELECT * FROM planetarium.booking_area_a;
