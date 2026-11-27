SET search_path TO planetarium, public;

-- 1. FOREIGN KEY: несуществующий сеанс запрещён.
-- Ожидается ошибка fk_booking_session.
INSERT INTO booking (
    id, visitor_id, session_id, booked_at, status
)
VALUES (
    3999991, 1000001, 999999999, CURRENT_TIMESTAMP, 'В ОБРАБОТКЕ'
);

-- Если клиент оставил транзакцию в aborted-состоянии:
ROLLBACK;

-- 2. Ключевое правило: у посетителя не может быть двух активных
-- бронирований одного сеанса. Правило реализовано частичным UNIQUE.
BEGIN;

INSERT INTO booking (
    id, visitor_id, session_id, booked_at, status
)
VALUES (
    3999992, 1000500, 1000001, CURRENT_TIMESTAMP, 'В ОБРАБОТКЕ'
);

-- Эта строка должна быть отклонена индексом
-- uq_booking_active_visitor_session.
INSERT INTO booking (
    id, visitor_id, session_id, booked_at, status
)
VALUES (
    3999993, 1000500, 1000001, CURRENT_TIMESTAMP, 'УСПЕШНО'
);

ROLLBACK;

-- CHECK-ограничения намеренно отсутствуют согласно требованиям варианта.
-- Допустимые статусы задаёт тип ENUM planetarium.status.
