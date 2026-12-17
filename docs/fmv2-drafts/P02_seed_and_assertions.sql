-- FMV2-005 seed rehearsal module. NOT a hosted migration.
-- Append after schema/management in disposable transaction before ROLLBACK.
-- Refuses to run until separate, approved demo cleanup has occurred.
-- Does not delete rows, bypass triggers, or zero existing balances.
DO $seed$
DECLARE v_masry uuid; v_yahya uuid;
BEGIN
 PERFORM pg_advisory_xact_lock(62024001);
 LOCK TABLE public.payments,public.expenses,public.cash_box_transfers,public.cash_boxes,public.payment_methods IN ACCESS EXCLUSIVE MODE;
 IF EXISTS(SELECT 1 FROM public.payments)
 OR EXISTS(SELECT 1 FROM public.expenses)
 OR EXISTS(SELECT 1 FROM public.cash_box_transfers)
 OR EXISTS(SELECT 1 FROM public.cash_boxes WHERE opening_balance<>0 OR opening_balance_usd<>0)
 OR EXISTS(SELECT 1 FROM public.payment_methods)
 THEN RAISE EXCEPTION 'Seed refused: clean demo financial baseline required'; END IF;
 -- Existing unused boxes stay archived; no deletion.
 -- Archive notifications MUST be mocked/isolated before rehearsal.
 UPDATE public.cash_boxes SET is_active=false WHERE is_active;
 INSERT INTO public.cash_boxes(name,type,owner,opening_balance,opening_balance_usd,is_active)
 VALUES('خزنة المصري','Main','المصري',0,0,true) RETURNING cash_box_id INTO v_masry;
 INSERT INTO public.cash_boxes(name,type,owner,opening_balance,opening_balance_usd,is_active)
 VALUES('خزنة يحيى','Main','يحيى',0,0,true) RETURNING cash_box_id INTO v_yahya;
 INSERT INTO public.payment_methods(name,cash_box_id)
 VALUES('إنستاباي المصري',v_masry),('أورانج كاش المصري',v_masry),('نقدًا — المصري',v_masry),
 ('فودافون كاش يحيى',v_yahya),('نقدًا — يحيى',v_yahya);
 IF (SELECT count(*) FROM public.cash_boxes WHERE is_active)<>2
 OR (SELECT count(*) FROM public.payment_methods WHERE is_active)<>5
 THEN RAISE EXCEPTION 'Seed postflight failed'; END IF;
END;
$seed$;

-- Non-destructive acceptance assertions; fixture must already be seeded.
DO $test$
BEGIN
 IF (SELECT count(*) FROM public.cash_boxes WHERE is_active)<>2 THEN
   RAISE EXCEPTION 'Expected exactly two active boxes'; END IF;
 IF (SELECT count(*) FROM public.payment_methods WHERE is_active)<>5 THEN
   RAISE EXCEPTION 'Expected exactly five active methods'; END IF;
 IF EXISTS(
 SELECT 1 FROM (VALUES
 ('إنستاباي المصري','خزنة المصري'),('أورانج كاش المصري','خزنة المصري'),
 ('نقدًا — المصري','خزنة المصري'),('فودافون كاش يحيى','خزنة يحيى'),('نقدًا — يحيى','خزنة يحيى')
 ) AS expected(method_name,box_name)
 WHERE NOT EXISTS(SELECT 1 FROM public.payment_methods m JOIN public.cash_boxes b USING(cash_box_id)
 WHERE m.is_active AND b.is_active AND m.name=expected.method_name AND b.name=expected.box_name)
 ) THEN RAISE EXCEPTION 'Payment mapping mismatch'; END IF;
 IF EXISTS(SELECT 1 FROM public.cash_boxes WHERE is_active AND (opening_balance<>0 OR opening_balance_usd<>0))
 THEN RAISE EXCEPTION 'Nonzero opening balance'; END IF;
 IF has_table_privilege('authenticated','public.payment_methods','INSERT')
 OR has_table_privilege('authenticated','public.payment_methods','UPDATE')
 OR has_table_privilege('anon','public.payment_methods','SELECT')
 OR has_function_privilege('anon','public.rbac_fmv2_save_method(uuid,text,uuid,boolean)','EXECUTE')
 OR has_function_privilege('anon','public.rbac_fmv2_set_cash_box_active(uuid,boolean)','EXECUTE')
 THEN RAISE EXCEPTION 'Unexpected direct privileges'; END IF;
END;
$test$;
-- Expected result if executed in disposable transaction: no exceptions.
-- Role, mutation, concurrency, payment and dashboard tests are separate gates.
