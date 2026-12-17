-- SYNTHETIC CI ONLY. No hosted cleanup SQL. Runs in the outer rolled-back test.
DO $guard$
BEGIN
 IF current_database() <> 'fmv2_ci' OR to_regprocedure('private.fixture_box_guard()') IS NULL
 THEN RAISE EXCEPTION 'Synthetic fixture required'; END IF;
END;
$guard$;
-- Create deterministic obsolete demo movements (5 payments, 2 expenses, 2 transfers).
INSERT INTO public.payments(enrollment_id,cash_box_id,amount,payment_date,method,currency)
SELECT e.enrollment_id,b.cash_box_id,1,CURRENT_DATE,'Cash','EGP'
FROM (SELECT enrollment_id FROM public.enrollments WHERE agreed_currency='EGP' AND status='Active' LIMIT 5) e
CROSS JOIN (SELECT cash_box_id FROM public.cash_boxes WHERE name='Legacy cash') b;
INSERT INTO public.expenses(cash_box_id,amount)
SELECT cash_box_id,1 FROM public.cash_boxes WHERE name IN ('Legacy cash','Legacy bank');
INSERT INTO public.cash_box_transfers(from_box_id,to_box_id,amount)
SELECT a.cash_box_id,b.cash_box_id,1 FROM public.cash_boxes a CROSS JOIN public.cash_boxes b
WHERE a.name='Legacy cash' AND b.name IN ('Legacy bank','Legacy wallet');
SAVEPOINT demo_cleanup_rehearsal;
DELETE FROM public.payments;
DELETE FROM public.expenses;
DELETE FROM public.cash_box_transfers;
DO $check$
BEGIN
 IF EXISTS(SELECT 1 FROM public.payments) OR EXISTS(SELECT 1 FROM public.expenses)
 OR EXISTS(SELECT 1 FROM public.cash_box_transfers) OR (SELECT count(*) FROM public.enrollments)<>503
 OR (SELECT count(*) FROM public.courses)<>3 OR (SELECT count(*) FROM auth.users)<>2
 THEN RAISE EXCEPTION 'Cleanup scope mismatch'; END IF;
END;
$check$;
ROLLBACK TO SAVEPOINT demo_cleanup_rehearsal;
DO $check$
BEGIN
 IF (SELECT count(*) FROM public.payments)<>5 OR (SELECT count(*) FROM public.expenses)<>2
 OR (SELECT count(*) FROM public.cash_box_transfers)<>2 THEN RAISE EXCEPTION 'Cleanup rollback mismatch'; END IF;
 RAISE NOTICE 'FMV2 synthetic demo cleanup rollback assertions passed';
END;
$check$;
-- Repeat for the seeded disposable test (fixture deliberately has no movement immutability triggers).
DELETE FROM public.payments;
DELETE FROM public.expenses;
DELETE FROM public.cash_box_transfers;
