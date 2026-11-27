\set ON_ERROR_STOP on
SET search_path TO planetarium, public;
SET synchronous_commit = off;

INSERT INTO person(id, first_name, last_name, middle_name)
SELECT 200000 + n, 'Ведущий', 'Лабораторный' || n, 'Тестович'
FROM generate_series(1, 200) AS g(n);

INSERT INTO presenter(person_id, topic)
SELECT 200000 + n,
       (ARRAY['Астрономия', 'Космонавтика', 'Астрофизика',
              'История освоения космоса', 'Наблюдательная астрономия'])
       [1 + ((n - 1) % 5)]
FROM generate_series(1, 200) AS g(n);

INSERT INTO person(id, first_name, last_name, middle_name)
SELECT 1000000 + n, 'Посетитель', 'Синтетический' || n, NULL
FROM generate_series(1, 100000) AS g(n);

INSERT INTO visitor(person_id, phone, email)
SELECT 1000000 + n,
       '+7' || lpad(n::text, 10, '0'),
       'visitor' || n || '@lab4.local'
FROM generate_series(1, 100000) AS g(n);

INSERT INTO planetarium_session(
    id, presenter_id, title, description, starts_at, ends_at, capacity
)
SELECT 1000000 + n,
       200001 + ((n - 1) % 200),
       'Синтетический сеанс ' || n,
       'Учебные данные лабораторной работы 4',
       TIMESTAMP '2025-01-01 09:00'
           + ((n - 1) / 24) * INTERVAL '1 day'
           + ((n - 1) % 12) * INTERVAL '1 hour',
       TIMESTAMP '2025-01-01 10:00'
           + ((n - 1) / 24) * INTERVAL '1 day'
           + ((n - 1) % 12) * INTERVAL '1 hour',
       100
FROM generate_series(1, 20000) AS g(n)
WHERE mod(1000000 + n, 2) = :shard_mod;

ALTER TABLE booking DISABLE TRIGGER trg_booking_capacity;

INSERT INTO booking(
    id, visitor_id, session_id, booked_at, status,
    cancelled_at, cancellation_reason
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
       CASE WHEN n % 20 IN (16, 17)
            THEN TIMESTAMP '2024-12-03 09:00'
               + ((n - 1) / 2400) * INTERVAL '1 day'
               + (((n - 1) / 100) % 12) * INTERVAL '1 hour'
               + ((n - 1) % 100) * INTERVAL '1 minute'
            ELSE NULL END,
       CASE WHEN n % 20 IN (16, 17)
            THEN 'Отмена синтетической записи' ELSE NULL END
FROM generate_series(1, 2000000) AS g(n)
WHERE mod(1000001 + ((n - 1) / 100), 2) = :shard_mod;

ALTER TABLE booking ENABLE TRIGGER trg_booking_capacity;

INSERT INTO booking_status_history(
    id, booking_id, session_id, status, changed_at
)
SELECT (b.id::bigint * 10) + event_no,
       b.id,
       b.session_id,
       CASE WHEN event_no = 0 THEN 'В ОБРАБОТКЕ'::status ELSE b.status END,
       CASE WHEN event_no = 0 THEN b.booked_at
            ELSE b.booked_at + INTERVAL '1 day' END
FROM booking b
CROSS JOIN (VALUES (0), (1)) AS events(event_no);

ANALYZE person;
ANALYZE presenter;
ANALYZE visitor;
ANALYZE planetarium_session;
ANALYZE booking;
ANALYZE booking_status_history;
