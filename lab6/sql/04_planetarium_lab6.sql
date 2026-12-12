
-- подключение расширения
CREATE EXTENSION IF NOT EXISTS dblink;

-- Перенес строки из восстановленной базы
INSERT INTO public.lab6_control(id, name)
SELECT id, name
FROM dblink(
             'dbname=lab6_restore_demo',
             'SELECT id, name
              FROM public.lab6_control
              WHERE id = 1'
     ) AS restored(id integer, name text)
ON CONFLICT (id) DO NOTHING;

SELECT current_database() AS db, id, name
FROM public.lab6_control ORDER BY id;