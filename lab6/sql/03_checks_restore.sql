-- Выполнять в lab6_restore или в новой демонстрационной базе.
SELECT current_database() AS db, id, name
FROM public.lab6_control
ORDER BY id;

-- В архиве ожидается только исходная строка id 1.
SELECT count(*) AS rows_expected_1,
       count(*) FILTER (WHERE id = 1 AND name = 'Звёздное небо') AS original_expected_1,
       count(*) FILTER (WHERE id = 2) AS later_expected_0
FROM public.lab6_control;
