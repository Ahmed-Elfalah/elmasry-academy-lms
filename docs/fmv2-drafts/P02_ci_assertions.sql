-- Execute after schema, management and seed modules in the same transaction.
-- All IDs/users are synthetic. No external services. Fail on first assertion.
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
SET LOCAL ROLE authenticated;
DO $test$
DECLARE v_box uuid; v_method uuid; v_new uuid; v_count bigint; v_paid numeric;
 v_expected numeric; v_remaining numeric; v_payment uuid; v_retry uuid; v_req uuid:=gen_random_uuid();
BEGIN
 SELECT count(*) INTO v_count FROM public.rbac_fmv2_payment_options();
 IF v_count<>5 THEN RAISE EXCEPTION 'payment options count'; END IF;
 SELECT student_count INTO v_count FROM public.rbac_fmv2_dashboard_operational() WHERE course_name='CMA';
 IF v_count<>502 THEN RAISE EXCEPTION 'unbounded enrollment count: %',v_count; END IF;
 SELECT expected,collected,remaining INTO v_expected,v_paid,v_remaining
 FROM public.rbac_fmv2_dashboard_finance() WHERE course_name='CMA' AND currency='EGP';
 IF v_expected<>50100 OR v_paid<>0 OR v_remaining<>50100 THEN RAISE EXCEPTION 'EGP initial totals'; END IF;
 SELECT expected INTO v_expected FROM public.rbac_fmv2_dashboard_finance() WHERE course_name='CMA' AND currency='USD';
 IF v_expected<>200 THEN RAISE EXCEPTION 'USD initial total'; END IF;
 SELECT cash_box_id,payment_method_id INTO v_box,v_method FROM public.rbac_fmv2_payment_options() WHERE method_name='إنستاباي المصري';
 PERFORM public.rbac_fmv2_edit_cash_box(v_box,'خزنة المصري تجريبية','المصري');
 IF NOT EXISTS(SELECT 1 FROM public.rbac_fmv2_payment_options() WHERE cash_box_id=v_box AND cash_box_name='خزنة المصري تجريبية') THEN RAISE EXCEPTION 'rename failed'; END IF;
 BEGIN
  PERFORM public.rbac_fmv2_set_cash_box_active(v_box,false);
  RAISE EXCEPTION 'assertion: dependency archive accepted';
 EXCEPTION WHEN raise_exception THEN
  IF SQLERRM NOT LIKE 'Reassign or archive%' THEN RAISE; END IF;
 END;
 v_new:=public.rbac_fmv2_save_method(NULL,'Synthetic method',v_box,true);
 PERFORM public.rbac_fmv2_save_method(v_new,'Synthetic method',v_box,false);
 IF EXISTS(SELECT 1 FROM public.rbac_fmv2_payment_options() WHERE payment_method_id=v_new) THEN RAISE EXCEPTION 'inactive option visible'; END IF;
 PERFORM public.rbac_fmv2_save_method(v_new,'Synthetic restored',v_box,true);
 SELECT payment_id INTO v_payment FROM public.rbac_record_payment_v3('20000000-0000-0000-0000-000000000001',v_method,50,v_req);
 SELECT payment_id INTO v_retry FROM public.rbac_record_payment_v3('20000000-0000-0000-0000-000000000001',v_method,50,v_req);
 IF v_payment IS NULL OR v_payment IS DISTINCT FROM v_retry THEN RAISE EXCEPTION 'retry failed'; END IF;
 SELECT collected,remaining INTO v_paid,v_remaining FROM public.rbac_fmv2_dashboard_finance() WHERE course_name='CMA' AND currency='USD';
 IF v_paid<>50 OR v_remaining<>150 THEN RAISE EXCEPTION 'USD payment totals'; END IF;
 BEGIN
  PERFORM public.rbac_record_payment_v3('20000000-0000-0000-0000-000000000001',v_method,151,gen_random_uuid());
  RAISE EXCEPTION 'assertion: overpayment accepted';
 EXCEPTION WHEN raise_exception THEN
  IF SQLERRM<>'Payment exceeds remaining balance' THEN RAISE; END IF;
 END;
 RAISE NOTICE 'FMV2 owner assertions passed';
END;
$test$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
SET LOCAL ROLE authenticated;
DO $test$
BEGIN
 IF (SELECT count(*) FROM public.rbac_fmv2_dashboard_operational())<>2 THEN RAISE EXCEPTION 'operational access'; END IF;
 BEGIN
  PERFORM public.rbac_fmv2_dashboard_finance();
  RAISE EXCEPTION 'assertion: finance exposed';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 BEGIN
  PERFORM public.rbac_fmv2_manage_methods_list();
  RAISE EXCEPTION 'assertion: management exposed';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 RAISE NOTICE 'FMV2 restricted role assertions passed';
END;
$test$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','',true);
SET LOCAL ROLE anon;
DO $test$
BEGIN
 BEGIN
  PERFORM public.rbac_fmv2_dashboard_operational();
  RAISE EXCEPTION 'assertion: anonymous access';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 RAISE NOTICE 'FMV2 anonymous assertion passed';
END;
$test$;
RESET ROLE;
DO $test$
BEGIN
 IF (SELECT count(*) FROM public.payments)<>1 THEN RAISE EXCEPTION 'duplicate payment inserted'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.payments p JOIN public.cash_boxes b ON b.cash_box_id=p.cash_box_id
 WHERE p.method='إنستاباي المصري' AND b.name='خزنة المصري تجريبية' AND p.currency='USD') THEN RAISE EXCEPTION 'wrong routing/snapshot'; END IF;
 RAISE NOTICE 'FMV2 persisted routing assertions passed';
END;
$test$;
