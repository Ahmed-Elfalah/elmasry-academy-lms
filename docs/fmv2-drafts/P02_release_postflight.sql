-- Run ONLY in disposable release rehearsal, after commit.
DO $check$
BEGIN
 IF current_database()<>'fmv2_ci' OR to_regprocedure('private.fixture_box_guard()') IS NULL
 THEN RAISE EXCEPTION 'Fixture required'; END IF;
 IF (SELECT count(*) FROM public.cash_boxes WHERE is_active)<>2
 OR (SELECT count(*) FROM public.payment_methods WHERE is_active)<>5
 OR EXISTS(SELECT 1 FROM public.payments)
 OR EXISTS(SELECT 1 FROM public.expenses)
 OR EXISTS(SELECT 1 FROM public.cash_box_transfers)
 OR (SELECT count(*) FROM public.enrollments)<>503
 OR (SELECT count(*) FROM public.courses)<>3
 OR (SELECT count(*) FROM auth.users)<>2
 THEN RAISE EXCEPTION 'Committed baseline incorrect'; END IF;
 IF EXISTS(SELECT 1 FROM public.payment_methods m JOIN public.cash_boxes b USING(cash_box_id)
 WHERE m.is_active AND (NOT b.is_active OR (m.name IN ('إنستاباي المصري','أورانج كاش المصري','نقدًا — المصري') AND b.name<>'خزنة المصري')
 OR (m.name IN ('فودافون كاش يحيى','نقدًا — يحيى') AND b.name<>'خزنة يحيى')))
 THEN RAISE EXCEPTION 'Committed routing incorrect'; END IF;
 IF (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE (n.nspname,c.relname) IN (('public','payment_methods'),('private','fmv2_config_audit'),('private','fmv2_payment_request_seals')) AND c.relrowsecurity)<>3
 THEN RAISE EXCEPTION 'RLS missing'; END IF;
 IF has_function_privilege('anon','public.rbac_fmv2_reconcile_payment(uuid)','EXECUTE')
 OR has_function_privilege('authenticated','public.rbac_record_payment_v2(uuid,uuid,numeric,date,text,text,text)','EXECUTE')
 OR has_table_privilege('authenticated','public.payment_methods','UPDATE')
 THEN RAISE EXCEPTION 'Committed permission regression'; END IF;
 RAISE NOTICE 'FMV2 committed clean-start release postflight passed';
END;
$check$;
