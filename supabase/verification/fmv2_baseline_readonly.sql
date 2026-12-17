-- FMV2 P01: draft read-only catalog preflight; NOT executed against hosted DB.
-- Run only on confirmed TrainerPro target with authorized read-only access.
-- No row data, emails, tokens or function bodies are selected.
BEGIN TRANSACTION READ ONLY;
SET LOCAL statement_timeout = '15s';

SELECT current_setting('server_version') AS postgres_version;

SELECT table_schema, table_name, table_type
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('cash_boxes','payments','payment_methods','expenses','cash_box_transfers','cash_transfers','students','courses','enrollments')
ORDER BY table_name;

SELECT table_name, ordinal_position, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('cash_boxes','payments','payment_methods','expenses','cash_box_transfers','cash_transfers','students','courses','enrollments')
ORDER BY table_name, ordinal_position;

SELECT c.relname AS table_name, k.conname AS constraint_name, k.contype AS constraint_type,
       pg_get_constraintdef(k.oid) AS definition
FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname IN
 ('cash_boxes','payments','payment_methods','expenses','cash_box_transfers','cash_transfers','students','courses','enrollments')
ORDER BY c.relname,k.conname;

SELECT c.relname AS table_name, t.tgname AS trigger_name, t.tgenabled AS enabled
FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND NOT t.tgisinternal AND c.relname IN
 ('cash_boxes','payments','payment_methods','expenses','cash_box_transfers','cash_transfers','students','courses','enrollments')
ORDER BY c.relname,t.tgname;

SELECT n.nspname AS schema_name, p.proname, pg_get_function_identity_arguments(p.oid) AS signature,
       p.prosecdef AS security_definer,
       has_function_privilege('authenticated',p.oid,'EXECUTE') AS authenticated_execute,
       has_function_privilege('anon',p.oid,'EXECUTE') AS anon_execute
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname IN ('public','private') AND
 (p.proname LIKE 'rbac_%cash_box%' OR p.proname LIKE 'rbac_%payment%'
 OR p.proname LIKE 'rbac_%dashboard%' OR p.proname LIKE 'rbac_%course_financial%'
 OR p.proname IN ('rbac_list_enrollments_v2','rbac_list_courses_v2','rbac_transfer_between_boxes','has_permission','prevent_cash_box_mutation'))
ORDER BY n.nspname,p.proname,signature;

SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled,
       has_table_privilege('authenticated',c.oid,'SELECT') AS authenticated_select,
       has_table_privilege('authenticated',c.oid,'INSERT') AS authenticated_insert,
       has_table_privilege('authenticated',c.oid,'UPDATE') AS authenticated_update,
       has_table_privilege('authenticated',c.oid,'DELETE') AS authenticated_delete,
       has_table_privilege('anon',c.oid,'SELECT') AS anon_select
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind IN ('r','p') AND c.relname IN
 ('cash_boxes','payments','payment_methods','expenses','cash_box_transfers','cash_transfers','students','courses','enrollments')
ORDER BY c.relname;

SELECT to_regclass('supabase_migrations.schema_migrations') IS NOT NULL AS migration_ledger_exists;
-- If the ledger exists, inspect its column inventory, then separately SELECT version only
-- from supabase_migrations.schema_migrations ORDER BY version; do not repair here.
SELECT column_name,data_type FROM information_schema.columns
WHERE table_schema='supabase_migrations' AND table_name='schema_migrations'
ORDER BY ordinal_position;

ROLLBACK;
