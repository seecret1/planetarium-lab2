-- Выполнять администратором в planetarium_lab5.
SELECT rolname, rolcanlogin, rolsuper, rolbypassrls
FROM pg_roles
WHERE rolname IN (
  'lab5_owner', 'lab5_readers', 'lab5_operators',
  'analyst', 'operator_a', 'operator_b'
)
ORDER BY rolname;

SELECT grantee, privilege_type, column_name
FROM information_schema.column_privileges
WHERE table_schema = 'planetarium'
  AND table_name = 'booking'
ORDER BY grantee, privilege_type, column_name;

SELECT polname, polcmd, polroles::regrole[], polqual, polwithcheck
FROM pg_policy
WHERE polrelid = 'planetarium.booking'::regclass
ORDER BY polname;
