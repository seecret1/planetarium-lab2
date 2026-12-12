-- Выполнять в planetarium_lab6.
SELECT current_database() AS db, id, name
FROM public.lab6_control
ORDER BY id;

-- В финальном состоянии ожидаются id 1 и id 2.
SELECT count(*) AS rows_expected_2,
       count(*) FILTER (WHERE id = 1 AND name = 'Звёздное небо') AS restored_expected_1,
       count(*) FILTER (WHERE id = 2 AND name = 'Глубокий космос') AS later_expected_1
FROM public.lab6_control;
