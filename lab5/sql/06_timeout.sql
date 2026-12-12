-- Выполнять по одной команде в Auto-commit.
\set VERBOSITY verbose
SELECT pg_backend_pid();
SET statement_timeout = '2s';
SELECT pg_sleep(5); -- ожидается SQLSTATE 57014
RESET statement_timeout;
SELECT 1;
