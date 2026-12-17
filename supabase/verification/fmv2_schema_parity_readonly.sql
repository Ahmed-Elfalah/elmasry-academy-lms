-- FMV2-017: read-only metadata comparison; no record contents or function bodies output.
-- Fingerprints are drift indicators, not a complete database equivalence or backup proof.
WITH target AS (
 SELECT c.oid,n.nspname,c.relname,c.relrowsecurity,c.relforcerowsecurity
 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname='public' AND c.relkind IN ('r','p')
 AND c.relname IN ('cash_boxes','payments','expenses','cash_box_transfers','courses','enrollments','students','admins','admin_roles','permission_catalog','admin_role_permissions','platform_audit_events','telegram_notification_outbox','platform_notification_settings','academy_branding')
), parts AS (
 SELECT 'tables' AS kind,nspname||'.'||relname AS key,relrowsecurity::text||':'||relforcerowsecurity::text AS definition FROM target
 UNION ALL SELECT 'columns',t.relname||'.'||a.attname,format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text||':'||a.attidentity::text||':'||coalesce(pg_get_expr(d.adbin,d.adrelid),'') FROM target t JOIN pg_attribute a ON a.attrelid=t.oid AND a.attnum>0 AND NOT a.attisdropped LEFT JOIN pg_attrdef d ON d.adrelid=t.oid AND d.adnum=a.attnum
 UNION ALL SELECT 'constraints',t.relname||'.'||c.conname,pg_get_constraintdef(c.oid) FROM target t JOIN pg_constraint c ON c.conrelid=t.oid
 UNION ALL SELECT 'triggers',t.relname||'.'||g.tgname,g.tgenabled::text||':'||pg_get_triggerdef(g.oid) FROM target t JOIN pg_trigger g ON g.tgrelid=t.oid AND NOT g.tgisinternal
 UNION ALL SELECT 'policies',t.relname||'.'||p.policyname,concat_ws(':',p.permissive,p.roles::text,p.cmd,p.qual,p.with_check) FROM target t JOIN pg_policies p ON p.schemaname=t.nspname AND p.tablename=t.relname
 UNION ALL SELECT 'routines',n.nspname||'.'||p.proname||'('||pg_get_function_identity_arguments(p.oid)||')',replace(pg_get_functiondef(p.oid),chr(13),'')||':'||has_function_privilege('anon',p.oid,'EXECUTE')::text||':'||has_function_privilege('authenticated',p.oid,'EXECUTE')::text FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
 WHERE p.prokind='f' AND ((n.nspname='public' AND (p.proname LIKE 'rbac_%' OR p.proname IN ('prevent_cash_box_mutation','prevent_financial_record_mutation','prevent_transfer_mutation','void_payment','void_expense','record_expense','transfer_between_boxes'))) OR (n.nspname='private' AND p.proname IN ('has_permission','is_platform_owner','route_financial_telegram_notification')))
 UNION ALL SELECT 'table_grants',t.relname||'.'||r.role||'.'||v.priv,has_table_privilege(r.role,t.oid,v.priv)::text FROM target t CROSS JOIN (VALUES('anon'),('authenticated')) r(role) CROSS JOIN (VALUES('SELECT'),('INSERT'),('UPDATE'),('DELETE'),('TRUNCATE')) v(priv)
)
SELECT kind,count(*) AS objects,md5(string_agg(key||':'||md5(definition),chr(10) ORDER BY key)) AS fingerprint FROM parts GROUP BY kind ORDER BY kind;
