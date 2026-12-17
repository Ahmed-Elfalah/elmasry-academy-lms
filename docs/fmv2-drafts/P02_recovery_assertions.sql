SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $test$
DECLARE v_req uuid:=gen_random_uuid(); v_new uuid:=gen_random_uuid(); v_method uuid; v_old uuid;
BEGIN
 SELECT p.request_id INTO v_old FROM public.payments p WHERE p.voided_at IS NOT NULL LIMIT 1;
 IF v_old IS NULL OR public.rbac_fmv2_reconcile_payment(v_old)<>'voided' THEN RAISE EXCEPTION 'Voided recovery mismatch'; END IF;
 SELECT m.payment_method_id INTO v_method FROM public.payment_methods m JOIN public.cash_boxes b USING(cash_box_id)
 WHERE m.is_active AND b.is_active LIMIT 1;
 IF public.rbac_fmv2_reconcile_payment(v_req)<>'sealed' OR public.rbac_fmv2_reconcile_payment(v_req)<>'sealed' THEN RAISE EXCEPTION 'Seal not idempotent'; END IF;
 BEGIN
  PERFORM public.rbac_record_payment_v3('20000000-0000-0000-0000-000000000001',v_method,1,v_req);
  RAISE EXCEPTION 'assertion: sealed request accepted';
 EXCEPTION WHEN invalid_parameter_value THEN
  IF SQLERRM NOT LIKE 'Payment request sealed%' THEN RAISE; END IF;
 END;
 PERFORM public.rbac_record_payment_v3('20000000-0000-0000-0000-000000000001',v_method,1,v_new);
 IF public.rbac_fmv2_reconcile_payment(v_new)<>'recorded' THEN RAISE EXCEPTION 'Recorded recovery mismatch'; END IF;
 IF (SELECT count(*) FROM public.payments WHERE request_id=v_new)<>1 THEN RAISE EXCEPTION 'Unexpected payment count'; END IF;
 IF has_table_privilege('authenticated','private.fmv2_payment_request_seals','SELECT')
 OR has_function_privilege('anon','public.rbac_fmv2_reconcile_payment(uuid)','EXECUTE') THEN RAISE EXCEPTION 'Unsafe recovery grants'; END IF;
 RAISE NOTICE 'FMV2 recorded/voided/sealed recovery and delayed write assertions passed';
END;
$test$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
SET LOCAL ROLE authenticated;
DO $test$
BEGIN
 BEGIN PERFORM public.rbac_fmv2_reconcile_payment(gen_random_uuid());
 RAISE EXCEPTION 'assertion: restricted recovery'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 RAISE NOTICE 'FMV2 restricted recovery assertions passed';
END;
$test$;
RESET ROLE;
