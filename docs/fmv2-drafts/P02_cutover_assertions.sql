-- Execute after base assertions and cutover, in disposable transaction.
DO $test$
DECLARE v_box uuid;
BEGIN
 SELECT cash_box_id INTO v_box FROM public.cash_boxes WHERE name='خزنة المصري تجريبية';
 BEGIN
  UPDATE public.cash_boxes SET opening_balance_usd=1 WHERE cash_box_id=v_box;
  RAISE EXCEPTION 'assertion: USD opening balance mutable';
 EXCEPTION WHEN insufficient_privilege THEN
  IF SQLERRM<>'USD opening balance is immutable' THEN RAISE; END IF;
 END;
 BEGIN
  INSERT INTO public.cash_boxes(name) VALUES(' خزنة المصري تجريبية ');
  RAISE EXCEPTION 'assertion: duplicate active box accepted';
 EXCEPTION WHEN unique_violation THEN NULL;
 END;
 IF EXISTS(SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='payments'
 AND column_name IN ('payment_method_id','request_id') AND is_nullable='YES')
 THEN RAISE EXCEPTION 'identity still nullable'; END IF;
 RAISE NOTICE 'FMV2 cutover index/identity/USD guard assertions passed';
END;
$test$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
SET LOCAL ROLE authenticated;
DO $test$
BEGIN
 BEGIN
  PERFORM public.rbac_record_payment_v2(NULL,NULL,1,CURRENT_DATE,'Cash',NULL,NULL);
  RAISE EXCEPTION 'assertion: legacy write accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 BEGIN
  PERFORM public.rbac_archive_cash_box(NULL);
  RAISE EXCEPTION 'assertion: old archive accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 IF NOT public.rbac_list_payments_v2(1,0,NULL,NULL) THEN RAISE EXCEPTION 'authenticated read fixture broken'; END IF;
 RAISE NOTICE 'FMV2 legacy write retirement assertions passed';
END;
$test$;
RESET ROLE;
DO $test$
DECLARE v_id uuid; v_box uuid; v_expense uuid; v_total numeric;
BEGIN
 SELECT payment_id,cash_box_id INTO v_id,v_box FROM public.payments LIMIT 1;
 -- Mark destination inactive as fixture owner to exercise wrapper fail-closed path.
 UPDATE public.cash_boxes SET is_active=false WHERE cash_box_id=v_box;
 BEGIN
  PERFORM public.rbac_void_payment(v_id,'Synthetic void reason');
  RAISE EXCEPTION 'assertion: archived payment void accepted';
 EXCEPTION WHEN raise_exception THEN
  IF SQLERRM<>'Restore cash box before voiding' THEN RAISE; END IF;
 END;
 INSERT INTO public.expenses(cash_box_id,amount) VALUES(v_box,10) RETURNING expense_id INTO v_expense;
 BEGIN
  PERFORM public.rbac_void_expense(v_expense,'Synthetic void reason');
  RAISE EXCEPTION 'assertion: archived expense void accepted';
 EXCEPTION WHEN raise_exception THEN
  IF SQLERRM<>'Restore cash box before voiding' THEN RAISE; END IF;
 END;
 UPDATE public.cash_boxes SET is_active=true WHERE cash_box_id=v_box;
 PERFORM public.rbac_void_payment(v_id,'Synthetic void reason');
 PERFORM public.rbac_void_expense(v_expense,'Synthetic void reason');
 IF EXISTS(SELECT 1 FROM public.payments WHERE payment_id=v_id AND voided_at IS NULL)
 OR EXISTS(SELECT 1 FROM public.expenses WHERE expense_id=v_expense AND voided_at IS NULL)
 THEN RAISE EXCEPTION 'void failed'; END IF;
 SELECT collected INTO v_total FROM public.rbac_fmv2_dashboard_finance() WHERE course_name='CMA' AND currency='USD';
 IF v_total<>0 THEN RAISE EXCEPTION 'void not reflected in totals'; END IF;
 RAISE NOTICE 'FMV2 archived-box and void assertions passed';
END;
$test$;
