
-- Перенос строки
INSERT INTO public.lab6_control(id, name)
SELECT id, name
FROM dblink(
             'dbname=lab6_restore',
             'SELECT id, name
              FROM public.lab6_control
              WHERE id = 1'
     ) AS restored(id integer, name text)
    ON CONFLICT (id) DO NOTHING;