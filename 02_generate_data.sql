SET search_path TO planetarium, public;

-- Вариант 19 «Планетарий».
-- Основная операция: booking, 2 000 000 синтетических строк.
-- Дочерняя сущность: booking_status_history, 4 000 000 строк.
-- Генерация выполняется только SQL-средствами PostgreSQL.

BEGIN;
SET LOCAL synchronous_commit = OFF;
SET LOCAL work_mem = '128MB';
SET LOCAL maintenance_work_mem = '512MB';

DO $$
DECLARE
    step_started TIMESTAMPTZ;
BEGIN
    step_started := clock_timestamp();

    DELETE FROM booking_status_history h
    USING booking b
    WHERE h.booking_id = b.id
      AND b.id BETWEEN 1000001 AND 3000000;

    DELETE FROM booking
    WHERE id BETWEEN 1000001 AND 3000000;

    DELETE FROM planetarium_session
    WHERE id BETWEEN 1000001 AND 1020000;

    DELETE FROM visitor
    WHERE person_id BETWEEN 1000001 AND 1100000;

    DELETE FROM presenter
    WHERE person_id BETWEEN 200001 AND 200200;

    DELETE FROM person
    WHERE id BETWEEN 1000001 AND 1100000
       OR id BETWEEN 200001 AND 200200;

    RAISE NOTICE 'Очистка синтетического диапазона: %', clock_timestamp() - step_started;
    step_started := clock_timestamp();

    INSERT INTO person (id, first_name, last_name, middle_name)
    SELECT 200000 + n,
           'Ведущий',
           'Лабораторный' || n,
           'Тестович'
    FROM generate_series(1, 200) AS g(n);

    INSERT INTO presenter (person_id, topic)
    SELECT 200000 + n,
           (ARRAY[
               'Астрономия',
               'Космонавтика',
               'Астрофизика',
               'История освоения космоса',
               'Наблюдательная астрономия'
           ])[1 + ((n - 1) % 5)]
    FROM generate_series(1, 200) AS g(n);

    INSERT INTO person (id, first_name, last_name, middle_name)
    SELECT 1000000 + n,
           'Посетитель',
           'Синтетический' || n,
           NULL
    FROM generate_series(1, 100000) AS g(n);

    INSERT INTO visitor (person_id, phone, email)
    SELECT 1000000 + n,
           '+7' || lpad(n::text, 10, '0'),
           'visitor' || n || '@lab3.local'
    FROM generate_series(1, 100000) AS g(n);

    RAISE NOTICE 'Участники: %', clock_timestamp() - step_started;
    step_started := clock_timestamp();

    INSERT INTO planetarium_session (
        id,
        presenter_id,
        title,
        description,
        starts_at,
        ends_at,
        capacity
    )
    SELECT 1000000 + n,
           200001 + ((n - 1) % 200),
           'Синтетический сеанс ' || n,
           'Учебные данные для лабораторной работы 3',
           TIMESTAMP '2025-01-01 09:00'
               + ((n - 1) / 24) * INTERVAL '1 day'
               + ((n - 1) % 12) * INTERVAL '1 hour',
           TIMESTAMP '2025-01-01 10:00'
               + ((n - 1) / 24) * INTERVAL '1 day'
               + ((n - 1) % 12) * INTERVAL '1 hour',
           100
    FROM generate_series(1, 20000) AS g(n);

    RAISE NOTICE 'Сеансы: %', clock_timestamp() - step_started;
    step_started := clock_timestamp();

    INSERT INTO booking (
        id,
        visitor_id,
        session_id,
        booked_at,
        status,
        cancelled_at,
        cancellation_reason
    )
    SELECT 1000000 + n,
           1000001 + ((n - 1) % 100000),
           1000001 + ((n - 1) / 100),
           TIMESTAMP '2024-12-02 09:00'
               + ((n - 1) / 2400) * INTERVAL '1 day'
               + (((n - 1) / 100) % 12) * INTERVAL '1 hour'
               + ((n - 1) % 100) * INTERVAL '1 minute',
           CASE
               WHEN n % 20 BETWEEN 0 AND 15 THEN 'УСПЕШНО'::status
               WHEN n % 20 IN (16, 17) THEN 'ОТМЕНЕНО'::status
               WHEN n % 20 = 18 THEN 'ОТКЛОНЕНО'::status
               ELSE 'ОШИБКА'::status
           END,
           CASE
               WHEN n % 20 IN (16, 17)
               THEN TIMESTAMP '2024-12-03 09:00'
                    + ((n - 1) / 2400) * INTERVAL '1 day'
                    + (((n - 1) / 100) % 12) * INTERVAL '1 hour'
                    + ((n - 1) % 100) * INTERVAL '1 minute'
               ELSE NULL
           END,
           CASE
               WHEN n % 20 IN (16, 17) THEN 'Отмена синтетической записи'
               ELSE NULL
           END
    FROM generate_series(1, 2000000) AS g(n);

    RAISE NOTICE 'Бронирования: %', clock_timestamp() - step_started;
    step_started := clock_timestamp();

    INSERT INTO booking_status_history (booking_id, status, changed_at)
    SELECT b.id,
           CASE
               WHEN event_no = 0 THEN 'В ОБРАБОТКЕ'::status
               ELSE b.status
           END,
           CASE
               WHEN event_no = 0 THEN b.booked_at
               ELSE b.booked_at + INTERVAL '1 day'
           END
    FROM booking b
    CROSS JOIN (VALUES (0), (1)) AS events(event_no)
    WHERE b.id BETWEEN 1000001 AND 3000000;

    RAISE NOTICE 'История статусов: %', clock_timestamp() - step_started;
END;
$$;

SELECT setval(
    pg_get_serial_sequence('person', 'id'),
    (SELECT max(id) FROM person)
);
SELECT setval(
    pg_get_serial_sequence('planetarium_session', 'id'),
    (SELECT max(id) FROM planetarium_session)
);
SELECT setval(
    pg_get_serial_sequence('booking', 'id'),
    (SELECT max(id) FROM booking)
);

COMMIT;

ANALYZE person;
ANALYZE presenter;
ANALYZE visitor;
ANALYZE planetarium_session;
ANALYZE booking;
ANALYZE booking_status_history;

SELECT 'person' AS table_name, count(*) AS row_count FROM person
UNION ALL
SELECT 'presenter', count(*) FROM presenter
UNION ALL
SELECT 'visitor', count(*) FROM visitor
UNION ALL
SELECT 'planetarium_session', count(*) FROM planetarium_session
UNION ALL
SELECT 'booking', count(*) FROM booking
UNION ALL
SELECT 'booking_status_history', count(*) FROM booking_status_history
ORDER BY table_name;


