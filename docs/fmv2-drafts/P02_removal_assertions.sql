-- Synthetic post-cutover assertions; inside outer transaction.
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $test$
DECLARE b uuid; m uuid; used_m uuid; used_b uuid; nonzero uuid;
BEGIN
 INSERT INTO public.cash_boxes(name,is_active) VALUES('Unused removal fixture',false) RETURNING cash_box_id INTO b;
 INSERT INTO public.cash_boxes(name,is_active,opening_balance) VALUES('Nonzero fixture',false,1) RETURNING cash_box_id INTO nonzero;
 SELECT p.payment_method_id,p.cash_box_id INTO used_m,used_b FROM public.payments p LIMIT 1;
 UPDATE public.payment_methods SET is_active=false WHERE payment_method_id=used_m;
 UPDATE public.cash_boxes SET is_active=false WHERE cash_box_id=used_b;
 m:=public.rbac_fmv2_save_method(NULL,'Unused method fixture',b,false);
 BEGIN
  PERFORM public.rbac_fmv2_delete_cash_box(b);
  RAISE EXCEPTION 'assertion: referenced box deleted';
 EXCEPTION WHEN check_violation THEN NULL; END;
 IF NOT public.rbac_fmv2_delete_method(m) THEN RAISE EXCEPTION 'unused method not deleted'; END IF;
 IF NOT public.rbac_fmv2_delete_cash_box(b) THEN RAISE EXCEPTION 'unused box not deleted'; END IF;
 BEGIN
  PERFORM public.rbac_fmv2_delete_method(used_m);
  RAISE EXCEPTION 'assertion: historical method deleted';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  PERFORM public.rbac_fmv2_delete_cash_box(used_b);
  RAISE EXCEPTION 'assertion: historical box deleted';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  PERFORM public.rbac_fmv2_delete_cash_box(nonzero);
  RAISE EXCEPTION 'assertion: nonzero box deleted';
 EXCEPTION WHEN check_violation THEN NULL; END;
 IF (SELECT count(*) FROM private.fmv2_config_audit WHERE event_type IN ('cash_box.delete','payment_method.delete'))<>2
 THEN RAISE EXCEPTION 'Missing deletion audit'; END IF;
 IF has_table_privilege('authenticated','public.cash_boxes','DELETE')
 OR has_table_privilege('authenticated','public.payment_methods','DELETE')
 OR has_function_privilege('anon','public.rbac_fmv2_delete_cash_box(uuid)','EXECUTE')
 OR has_function_privilege('anon','public.rbac_fmv2_delete_method(uuid)','EXECUTE') THEN RAISE EXCEPTION 'Unsafe grants'; END IF;
 RAISE NOTICE 'FMV2 unused-only deletion and history protection assertions passed';
END;
$test$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
SET LOCAL ROLE authenticated;
DO $test$
BEGIN
 BEGIN PERFORM public.rbac_fmv2_delete_cash_box(gen_random_uuid());
 RAISE EXCEPTION 'assertion: restricted box deletion'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN PERFORM public.rbac_fmv2_delete_method(gen_random_uuid());
 RAISE EXCEPTION 'assertion: restricted method deletion'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 RAISE NOTICE 'FMV2 restricted deletion assertions passed';
END;
$test$;
RESET ROLE;
