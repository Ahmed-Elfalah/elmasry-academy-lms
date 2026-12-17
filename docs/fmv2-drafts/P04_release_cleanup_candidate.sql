-- Release candidate module. NOT approved for hosted execution; requires backup and reviewed scope.
-- Execute only in a coordinated transaction after write/dispatcher maintenance isolation.
-- No trigger disabling, no CASCADE, no identity reset.
DO $gate$
BEGIN
 IF current_setting('fmv2.release_reviewed',true) IS DISTINCT FROM 'yes'
 THEN RAISE EXCEPTION 'Release review gate required'; END IF;
 IF (SELECT count(*) FROM public.payments)<>5 OR (SELECT count(*) FROM public.expenses)<>2
 OR (SELECT count(*) FROM public.cash_box_transfers)<>2 OR (SELECT count(*) FROM public.cash_boxes)<>3
 OR EXISTS(SELECT 1 FROM public.cash_boxes WHERE opening_balance<>0 OR opening_balance_usd<>0)
 OR EXISTS(SELECT 1 FROM public.payment_methods)
 OR EXISTS(SELECT 1 FROM pg_constraint WHERE contype='f' AND confrelid IN ('public.payments'::regclass,'public.expenses'::regclass,'public.cash_box_transfers'::regclass))
 OR EXISTS(SELECT 1 FROM pg_trigger WHERE tgrelid IN ('public.payments'::regclass,'public.expenses'::regclass,'public.cash_box_transfers'::regclass) AND NOT tgisinternal AND (tgtype & 32)<>0)
 OR EXISTS(SELECT 1 FROM public.telegram_notification_outbox WHERE status IN ('pending','processing','retry'))
 THEN RAISE EXCEPTION 'Unexpected release baseline; stop and review'; END IF;
END;
$gate$;
-- Caller holds locks on all affected tables before preflight; use RESTRICT deliberately.
TRUNCATE TABLE public.payments,public.expenses,public.cash_box_transfers CONTINUE IDENTITY RESTRICT;
