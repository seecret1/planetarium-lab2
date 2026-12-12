-- Шаг 1. Рабочая база planetarium_lab6.
DROP TABLE IF EXISTS public.lab6_control;
CREATE TABLE public.lab6_control (
    id integer PRIMARY KEY,
    name text NOT NULL
);
INSERT INTO public.lab6_control VALUES (1, 'Звёздное небо');

SELECT current_database() AS db, id, name
FROM public.lab6_control ORDER BY id;

-- Шаг 2 выполняется между блоками через pg_dump или Backup в pgAdmin:
-- pg_dump -Fc -t public.lab6_control -f lab6.dump planetarium_lab6

-- Шаг 3. Только после создания архива.
INSERT INTO public.lab6_control VALUES (2, 'Глубокий космос');
DELETE FROM public.lab6_control WHERE id = 1;

SELECT current_database() AS db, id, name
FROM public.lab6_control ORDER BY id;

-- После восстановления архива в lab6_restore вернуть строку в рабочей базе:
-- INSERT INTO public.lab6_control(id, name) VALUES (1, 'Звёздное небо');
