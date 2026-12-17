-- FMV2-021 production release: owner explicitly approved final deployment, 2026-12-17.
-- Assembled from the exact FMV2-020I passed rollback rehearsal; final transaction is committed.
-- Do not replay prior historical migrations. Run once only on the reviewed TrainerPro baseline.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
SET LOCAL fmv2.release_reviewed='yes';
LOCK TABLE public.payments,public.expenses,public.cash_box_transfers,public.cash_boxes,public.telegram_notification_outbox,public.platform_audit_events,public.students,public.courses,public.enrollments,public.admins IN ACCESS EXCLUSIVE MODE;
-- Reviewed production demo row identity set, generated read-only 2026-12-17.
-- No raw UUIDs or row data included. Requires caller to hold release table locks.
DO $scope$
BEGIN
 IF (SELECT encode(sha256(convert_to(coalesce(string_agg(payment_id::text,',' ORDER BY payment_id),''),'UTF8')),'hex') FROM public.payments) IS DISTINCT FROM '6f56a82075d09fbbfec63badbbe5c78c37ef398ce5c9635a8f1504d533e8e7e5'
 OR (SELECT encode(sha256(convert_to(coalesce(string_agg(expense_id::text,',' ORDER BY expense_id),''),'UTF8')),'hex') FROM public.expenses) IS DISTINCT FROM '8768dd549bc53a7865439b9faa8ad461da3c72db5a46f297176b0ce520194f43'
 OR (SELECT encode(sha256(convert_to(coalesce(string_agg(transfer_id::text,',' ORDER BY transfer_id),''),'UTF8')),'hex') FROM public.cash_box_transfers) IS DISTINCT FROM '3b6a08b2216b6d940ea9ae59db294b29851b00d9c6547dd7f0947f8b7294cacd'
 OR (SELECT encode(sha256(convert_to(coalesce(string_agg(cash_box_id::text,',' ORDER BY cash_box_id),''),'UTF8')),'hex') FROM public.cash_boxes) IS DISTINCT FROM 'd994ea03f79d8d8ca4bdbe85b8c9d63bc4cb1d61984c69fcdeb2e8b652f4589e'
 THEN RAISE EXCEPTION 'Demo row identity set changed; stop and review'; END IF;
END;
$scope$;

CREATE TEMP TABLE fmv2_preseed_outbox ON COMMIT DROP AS SELECT event_id FROM public.telegram_notification_outbox;
CREATE TEMP TABLE fmv2_before_counts ON COMMIT DROP AS SELECT (SELECT count(*) FROM public.students) students,(SELECT count(*) FROM public.courses) courses,(SELECT count(*) FROM public.enrollments) enrollments,(SELECT count(*) FROM public.admins) admins,(SELECT count(*) FROM auth.users) users;
-- STAGING ONLY. Additive FMV2 installation; no cleanup, seed or legacy cutover.
-- FMV2 P02 DESIGN PROTOTYPE / NOT A MIGRATION / NOT APPROVED FOR HOSTED EXECUTION.
-- For a verified disposable PostgreSQL baseline only, after review.
-- No cleanup, seed, old-endpoint cutover or permission catalog changes here.
-- Expected existing live schema verified read-only 2026-12-17.


DO $check$
BEGIN
  IF to_regclass('public.payment_methods') IS NOT NULL
     OR to_regclass('public.cash_boxes') IS NULL
     OR to_regclass('public.payments') IS NULL
     OR to_regclass('public.enrollments') IS NULL
     OR to_regclass('public.courses') IS NULL
     OR to_regprocedure('private.has_permission(text)') IS NULL
     OR EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema='public' AND table_name='payments'
                  AND column_name IN ('payment_method_id','request_id'))
     OR NOT EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema='public' AND table_name='payments'
                  AND column_name='method' AND character_maximum_length=50)
     OR NOT EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema='public' AND table_name='payments'
                  AND column_name='amount' AND numeric_precision=10 AND numeric_scale=2)
  THEN RAISE EXCEPTION 'FMV2 draft preflight: unexpected baseline'; END IF;
END;
$check$;

CREATE TABLE public.payment_methods (
  payment_method_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name varchar(50) NOT NULL CHECK (name=btrim(name) AND char_length(name)>0),
  cash_box_id uuid NOT NULL REFERENCES public.cash_boxes(cash_box_id) ON DELETE RESTRICT,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL
);
CREATE UNIQUE INDEX payment_methods_active_name_uq
 ON public.payment_methods (lower(name)) WHERE is_active;
CREATE INDEX payment_methods_cash_box_idx ON public.payment_methods(cash_box_id);
ALTER TABLE public.payment_methods ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.payment_methods FROM PUBLIC, anon, authenticated;

-- Existing text method stays the historical label snapshot.
-- Legacy rows stay NULL until separate pre-launch cleanup/cutover.
ALTER TABLE public.payments
 ADD COLUMN payment_method_id uuid REFERENCES public.payment_methods(payment_method_id) ON DELETE RESTRICT,
 ADD COLUMN request_id uuid;
CREATE INDEX payments_method_idx ON public.payments(payment_method_id);
CREATE UNIQUE INDEX payments_request_id_uq ON public.payments(request_id) WHERE request_id IS NOT NULL;

CREATE FUNCTION private.fmv2_guard_payment_identity() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog AS $fn$
BEGIN
 IF NEW.payment_method_id IS DISTINCT FROM OLD.payment_method_id
 OR NEW.request_id IS DISTINCT FROM OLD.request_id THEN
   RAISE EXCEPTION 'Payment identity is immutable' USING ERRCODE='42501';
 END IF;
 RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION private.fmv2_guard_payment_identity() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_fmv2_payment_identity BEFORE UPDATE ON public.payments
FOR EACH ROW EXECUTE FUNCTION private.fmv2_guard_payment_identity();

-- Operational users may see counts without finance.
CREATE FUNCTION public.rbac_fmv2_dashboard_operational()
RETURNS TABLE(course_id uuid, course_name text, student_count bigint)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('dashboard.operational.read'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 RETURN QUERY
 SELECT c.course_id,c.course_name::text,count(DISTINCT e.student_id)
 FROM public.courses c LEFT JOIN public.enrollments e ON e.course_id=c.course_id AND e.status='Active'
 WHERE c.availability_status='Active'
 GROUP BY c.course_id,c.course_name ORDER BY c.course_name,c.course_id;
END;
$fn$;

-- Proposed policy: preserve current dashboard's Active enrollment scope.
-- Course details / all-time financial reports remain separate.
CREATE FUNCTION public.rbac_fmv2_dashboard_finance()
RETURNS TABLE(course_id uuid, course_name text, currency text, expected numeric,
 collected numeric, remaining numeric, overpaid numeric)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('dashboard.finance.read'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 RETURN QUERY
 WITH per_enrollment AS (
   SELECT e.enrollment_id,e.course_id,e.agreed_currency,e.agreed_cost,
          COALESCE(sum(p.amount),0) paid
   FROM public.enrollments e
   LEFT JOIN public.payments p ON p.enrollment_id=e.enrollment_id
     AND p.currency=e.agreed_currency AND p.voided_at IS NULL
   WHERE e.status='Active'
   GROUP BY e.enrollment_id,e.course_id,e.agreed_currency,e.agreed_cost
 ), currencies(code) AS (VALUES ('EGP'::text),('USD'::text))
 SELECT c.course_id,c.course_name::text,x.code,
   COALESCE(sum(a.agreed_cost),0),COALESCE(sum(a.paid),0),
   COALESCE(sum(greatest(a.agreed_cost-a.paid,0)),0),
   COALESCE(sum(greatest(a.paid-a.agreed_cost,0)),0)
 FROM public.courses c CROSS JOIN currencies x
 LEFT JOIN per_enrollment a ON a.course_id=c.course_id AND a.agreed_currency=x.code
 WHERE c.availability_status='Active'
 GROUP BY c.course_id,c.course_name,x.code ORDER BY c.course_name,c.course_id,x.code;
END;
$fn$;

-- Minimal selection data for payment entry, not balances or private audit metadata.
CREATE FUNCTION public.rbac_fmv2_payment_options()
RETURNS TABLE(payment_method_id uuid, method_name text,cash_box_id uuid,cash_box_name text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('finance.payments.record'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 RETURN QUERY SELECT m.payment_method_id,m.name::text,b.cash_box_id,b.name::text
 FROM public.payment_methods m JOIN public.cash_boxes b ON b.cash_box_id=m.cash_box_id
 WHERE m.is_active AND b.is_active ORDER BY m.name,m.payment_method_id;
END;
$fn$;

-- Request seals permanently prevent delayed writes after an absent result is reconciled.
CREATE TABLE private.fmv2_payment_request_seals (
 request_id uuid PRIMARY KEY, actor_id uuid NOT NULL, sealed_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE private.fmv2_payment_request_seals ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.fmv2_payment_request_seals FROM PUBLIC,anon,authenticated;

-- No client-supplied box. The backend resolves it under locks.
-- Coordinate method edits/archives (method -> box lock order) and box archival checks.
CREATE FUNCTION public.rbac_record_payment_v3(
 p_enrollment_id uuid,p_payment_method_id uuid,p_amount numeric,p_request_id uuid,
 p_payment_date date DEFAULT CURRENT_DATE,p_receipt_ref text DEFAULT NULL,p_notes text DEFAULT NULL
)
RETURNS TABLE(payment_id uuid,receipt_number bigint)
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_enr public.enrollments%ROWTYPE; v_method public.payment_methods%ROWTYPE;
 v_box public.cash_boxes%ROWTYPE; v_payment public.payments%ROWTYPE; v_paid numeric;
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('finance.payments.record'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 IF p_request_id IS NULL OR p_payment_method_id IS NULL OR p_amount IS NULL
    OR p_amount<=0 OR p_amount>99999999.99 OR p_amount<>round(p_amount,2)
 THEN RAISE EXCEPTION 'Invalid payment input' USING ERRCODE='22023'; END IF;
 -- Shared request lock with reconciliation; always before enrollment/method/box locks.
 PERFORM pg_advisory_xact_lock(hashtextextended(p_request_id::text, 62024015));
 IF EXISTS(SELECT 1 FROM private.fmv2_payment_request_seals s WHERE s.request_id=p_request_id)
 THEN RAISE EXCEPTION 'Payment request sealed; start a new request after reconciliation' USING ERRCODE='22023'; END IF;
 SELECT * INTO v_enr FROM public.enrollments e WHERE e.enrollment_id=p_enrollment_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Enrollment not found'; END IF;
 SELECT * INTO v_payment FROM public.payments p WHERE p.request_id=p_request_id;
 IF FOUND THEN
   IF v_payment.enrollment_id IS DISTINCT FROM p_enrollment_id
     OR v_payment.payment_method_id IS DISTINCT FROM p_payment_method_id
     OR v_payment.amount IS DISTINCT FROM p_amount
     OR v_payment.added_by IS DISTINCT FROM auth.uid()
     OR v_payment.payment_date IS DISTINCT FROM COALESCE(p_payment_date,CURRENT_DATE)
     OR v_payment.receipt_ref IS DISTINCT FROM p_receipt_ref
     OR v_payment.notes IS DISTINCT FROM p_notes
   THEN RAISE EXCEPTION 'Request already used with different input' USING ERRCODE='22023'; END IF;
   IF v_payment.voided_at IS NOT NULL THEN RAISE EXCEPTION 'Payment request was voided; reconcile before continuing' USING ERRCODE='22023'; END IF;
   RETURN QUERY SELECT v_payment.payment_id,v_payment.receipt_number;
   RETURN;
 END IF;
 IF v_enr.status='Dropped' THEN RAISE EXCEPTION 'Enrollment dropped'; END IF;
 SELECT * INTO v_method FROM public.payment_methods m WHERE m.payment_method_id=p_payment_method_id FOR UPDATE;
 IF NOT FOUND OR NOT v_method.is_active THEN RAISE EXCEPTION 'Payment method inactive or missing'; END IF;
 SELECT * INTO v_box FROM public.cash_boxes b WHERE b.cash_box_id=v_method.cash_box_id FOR UPDATE;
 IF NOT FOUND OR NOT v_box.is_active THEN RAISE EXCEPTION 'Cash box inactive or missing'; END IF;
 SELECT COALESCE(sum(p.amount),0) INTO v_paid FROM public.payments p
 WHERE p.enrollment_id=p_enrollment_id AND p.currency=v_enr.agreed_currency AND p.voided_at IS NULL;
 IF p_amount>v_enr.agreed_cost-v_paid THEN RAISE EXCEPTION 'Payment exceeds remaining balance'; END IF;
 INSERT INTO public.payments(enrollment_id,cash_box_id,amount,currency,payment_date,method,
    receipt_ref,notes,added_by,payment_method_id,request_id)
 VALUES(p_enrollment_id,v_method.cash_box_id,p_amount,v_enr.agreed_currency,
    COALESCE(p_payment_date,CURRENT_DATE),v_method.name,p_receipt_ref,p_notes,auth.uid(),
    v_method.payment_method_id,p_request_id)
 RETURNING * INTO v_payment;
 RETURN QUERY SELECT v_payment.payment_id,v_payment.receipt_number;
END;
$fn$;

REVOKE ALL ON FUNCTION public.rbac_fmv2_dashboard_operational() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.rbac_fmv2_dashboard_finance() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.rbac_fmv2_payment_options() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.rbac_record_payment_v3(uuid,uuid,numeric,uuid,date,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_dashboard_operational() TO authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_dashboard_finance() TO authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_payment_options() TO authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_record_payment_v3(uuid,uuid,numeric,uuid,date,text,text) TO authenticated;

-- IMPORTANT: management RPCs, audit integration, role tests, legacy endpoint
-- enforcement, seed and cleanup are NOT implemented in this prototype.
-- No COMMIT: default rehearsal transaction rolls back.


-- FMV2-005: management RPC rehearsal module. NOT a hosted migration.
-- Assemble after P02_schema_prototype.sql inside its transaction, before ROLLBACK.
-- Only on disposable database. Existing create_cash_box_v2 remains usable.
CREATE TABLE private.fmv2_config_audit (
 event_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 actor_id uuid NOT NULL, event_type text NOT NULL,
 subject_id uuid NOT NULL, occurred_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE private.fmv2_config_audit ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.fmv2_config_audit FROM PUBLIC,anon,authenticated;

CREATE FUNCTION private.fmv2_audit(p_type text,p_id uuid) RETURNS void
LANGUAGE sql SET search_path=pg_catalog,private,auth AS $fn$
 INSERT INTO private.fmv2_config_audit(actor_id,event_type,subject_id)
 VALUES(auth.uid(),p_type,p_id);
$fn$;
REVOKE ALL ON FUNCTION private.fmv2_audit(text,uuid) FROM PUBLIC,anon,authenticated;

CREATE FUNCTION public.rbac_fmv2_edit_cash_box(p_box_id uuid,p_name text,p_owner text)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('finance.cash_boxes.update'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 IF p_name IS NULL OR char_length(btrim(p_name)) NOT BETWEEN 1 AND 255
 OR char_length(COALESCE(btrim(p_owner),''))>255
 THEN RAISE EXCEPTION 'Invalid box name or owner' USING ERRCODE='22023'; END IF;
 -- Serialize configuration changes, including active name checks.
 PERFORM pg_advisory_xact_lock(62024001);
 PERFORM 1 FROM public.cash_boxes b WHERE b.cash_box_id=p_box_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Cash box not found'; END IF;
 IF EXISTS(SELECT 1 FROM public.cash_boxes b WHERE b.cash_box_id<>p_box_id
 AND b.is_active AND lower(btrim(b.name))=lower(btrim(p_name)))
 THEN RAISE EXCEPTION 'Active cash box name already exists' USING ERRCODE='23505'; END IF;
 UPDATE public.cash_boxes SET name=btrim(p_name),owner=NULLIF(btrim(p_owner),'')
 WHERE cash_box_id=p_box_id;
 PERFORM private.fmv2_audit('cash_box.edit',p_box_id);
 RETURN true;
END;
$fn$;

CREATE FUNCTION public.rbac_fmv2_set_cash_box_active(p_box_id uuid,p_active boolean)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_box public.cash_boxes%ROWTYPE; v_egp numeric; v_usd numeric;
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('finance.cash_boxes.archive'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 IF p_active IS NULL THEN RAISE EXCEPTION 'Active state required' USING ERRCODE='22023'; END IF;
 PERFORM pg_advisory_xact_lock(62024001);
 SELECT * INTO v_box FROM public.cash_boxes b WHERE b.cash_box_id=p_box_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Cash box not found'; END IF;
 IF v_box.is_active=p_active THEN RETURN true; END IF;
 IF p_active THEN
   IF EXISTS(SELECT 1 FROM public.cash_boxes b WHERE b.cash_box_id<>p_box_id
     AND b.is_active AND lower(btrim(b.name))=lower(btrim(v_box.name)))
   THEN RAISE EXCEPTION 'Active cash box name already exists' USING ERRCODE='23505'; END IF;
 ELSE
   IF EXISTS(SELECT 1 FROM public.payment_methods m WHERE m.cash_box_id=p_box_id AND m.is_active)
   THEN RAISE EXCEPTION 'Reassign or archive active payment methods first'; END IF;
   SELECT v_box.opening_balance
    +COALESCE((SELECT sum(p.amount) FROM public.payments p WHERE p.cash_box_id=p_box_id AND p.currency='EGP' AND p.voided_at IS NULL),0)
    -COALESCE((SELECT sum(e.amount) FROM public.expenses e WHERE e.cash_box_id=p_box_id AND e.voided_at IS NULL),0)
    +COALESCE((SELECT sum(t.amount) FROM public.cash_box_transfers t WHERE t.to_box_id=p_box_id),0)
    -COALESCE((SELECT sum(t.amount) FROM public.cash_box_transfers t WHERE t.from_box_id=p_box_id),0),
    v_box.opening_balance_usd+COALESCE((SELECT sum(p.amount) FROM public.payments p WHERE p.cash_box_id=p_box_id AND p.currency='USD' AND p.voided_at IS NULL),0)
   INTO v_egp,v_usd;
   IF v_egp<>0 OR v_usd<>0 THEN RAISE EXCEPTION 'Cash box balance must be zero before archival'; END IF;
 END IF;
 UPDATE public.cash_boxes SET is_active=p_active WHERE cash_box_id=p_box_id;
 PERFORM private.fmv2_audit(CASE WHEN p_active THEN 'cash_box.restore' ELSE 'cash_box.archive' END,p_box_id);
 RETURN true;
END;
$fn$;

CREATE FUNCTION public.rbac_fmv2_manage_methods_list()
RETURNS TABLE(payment_method_id uuid,name text,cash_box_id uuid,cash_box_name text,is_active boolean,box_active boolean)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.is_platform_owner(),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 RETURN QUERY SELECT m.payment_method_id,m.name::text,b.cash_box_id,b.name::text,m.is_active,b.is_active
 FROM public.payment_methods m JOIN public.cash_boxes b ON b.cash_box_id=m.cash_box_id
 ORDER BY m.is_active DESC,m.name,m.payment_method_id;
END;
$fn$;

-- Null id creates; existing id edits or archives/restores in one RPC.
CREATE FUNCTION public.rbac_fmv2_save_method(p_method_id uuid,p_name text,p_box_id uuid,p_active boolean)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_id uuid; v_box_active boolean;
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.is_platform_owner(),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 IF p_name IS NULL OR char_length(btrim(p_name)) NOT BETWEEN 1 AND 50
 OR p_box_id IS NULL OR p_active IS NULL
 THEN RAISE EXCEPTION 'Invalid method input' USING ERRCODE='22023'; END IF;
 PERFORM pg_advisory_xact_lock(62024001);
 IF p_method_id IS NOT NULL THEN
   PERFORM 1 FROM public.payment_methods m WHERE m.payment_method_id=p_method_id FOR UPDATE;
   IF NOT FOUND THEN RAISE EXCEPTION 'Payment method not found'; END IF;
 END IF;
 SELECT b.is_active INTO v_box_active FROM public.cash_boxes b WHERE b.cash_box_id=p_box_id FOR UPDATE;
 IF NOT FOUND OR (p_active AND NOT v_box_active)
 THEN RAISE EXCEPTION 'Destination missing or inactive'; END IF;
 IF p_method_id IS NULL THEN
   INSERT INTO public.payment_methods(name,cash_box_id,is_active,created_by)
   VALUES(btrim(p_name),p_box_id,p_active,auth.uid()) RETURNING payment_method_id INTO v_id;
   PERFORM private.fmv2_audit('payment_method.create',v_id);
 ELSE
   UPDATE public.payment_methods SET name=btrim(p_name),cash_box_id=p_box_id,
   is_active=p_active,updated_at=now() WHERE payment_method_id=p_method_id;
   v_id:=p_method_id;
   PERFORM private.fmv2_audit('payment_method.edit',v_id);
 END IF;
 RETURN v_id;
END;
$fn$;

REVOKE ALL ON FUNCTION public.rbac_fmv2_edit_cash_box(uuid,text,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.rbac_fmv2_set_cash_box_active(uuid,boolean) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.rbac_fmv2_manage_methods_list() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.rbac_fmv2_save_method(uuid,text,uuid,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_edit_cash_box(uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_set_cash_box_active(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_manage_methods_list() TO authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_save_method(uuid,text,uuid,boolean) TO authenticated;

-- CUTOVER GATES (not executed here):
-- old archive/payment writers must no longer bypass new guards; existing create
-- endpoint needs same config lock and active-name uniqueness or replacement;
-- verify all expense/transfer writers take box row locks and check active status.
-- Add/verify active cash-box unique index after legacy normalization.
-- Audit table is private; review integration/retention with platform audit before release.
-- No hard-delete endpoint: archive is the default safe removal.

-- FMV2-008 protective module, disposable rehearsal only.
-- Keep existing immutability triggers; add missing USD protection independently.
CREATE FUNCTION private.fmv2_guard_usd_opening_balance() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog AS $fn$
BEGIN
 IF NEW.opening_balance_usd IS DISTINCT FROM OLD.opening_balance_usd
 THEN RAISE EXCEPTION 'USD opening balance is immutable' USING ERRCODE='42501'; END IF;
 RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION private.fmv2_guard_usd_opening_balance() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_fmv2_usd_opening_balance BEFORE UPDATE ON public.cash_boxes
FOR EACH ROW EXECUTE FUNCTION private.fmv2_guard_usd_opening_balance();

-- Use existing void helpers for original validation, ledger and audit behavior.
-- Lock enrollment -> cash box -> financial row for payment; box -> expense for expense.
-- ID relationships must remain immutable (verified separately against hosted triggers).
CREATE OR REPLACE FUNCTION public.rbac_void_payment(p_payment_id uuid,p_void_reason text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_enrollment uuid; v_box uuid; v_active boolean; v_result public.payments%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('finance.payments.void'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 SELECT p.enrollment_id,p.cash_box_id INTO v_enrollment,v_box FROM public.payments p WHERE p.payment_id=p_payment_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Payment not found'; END IF;
 PERFORM 1 FROM public.enrollments e WHERE e.enrollment_id=v_enrollment FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Enrollment not found'; END IF;
 SELECT b.is_active INTO v_active FROM public.cash_boxes b WHERE b.cash_box_id=v_box FOR UPDATE;
 IF NOT FOUND OR NOT v_active THEN RAISE EXCEPTION 'Restore cash box before voiding'; END IF;
 v_result:=public.void_payment(p_payment_id,p_void_reason);
 RETURN v_result.payment_id;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.rbac_void_expense(p_expense_id uuid,p_void_reason text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_box uuid; v_active boolean; v_result public.expenses%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.has_permission('finance.expenses.void'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 SELECT e.cash_box_id INTO v_box FROM public.expenses e WHERE e.expense_id=p_expense_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Expense not found'; END IF;
 SELECT b.is_active INTO v_active FROM public.cash_boxes b WHERE b.cash_box_id=v_box FOR UPDATE;
 IF NOT FOUND OR NOT v_active THEN RAISE EXCEPTION 'Restore cash box before voiding'; END IF;
 v_result:=public.void_expense(p_expense_id,p_void_reason);
 RETURN v_result.expense_id;
END;
$fn$;
REVOKE ALL ON FUNCTION public.rbac_void_payment(uuid,text),public.rbac_void_expense(uuid,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_void_payment(uuid,text),public.rbac_void_expense(uuid,text) TO authenticated;

-- FMV2-014: reviewed prototype, disposable CI only; NOT a hosted migration.
-- Replaces the inspected cash-box trigger body, retaining existing insert/update rules.
-- Delete is allowed only for an authenticated platform owner, archived zero-opening box,
-- with no movement history (including voids) or method references, even inactive methods.
CREATE OR REPLACE FUNCTION public.prevent_cash_box_mutation()
RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF TG_OP='INSERT' THEN
  IF NEW.opening_balance IS NULL OR NEW.opening_balance<0 OR NEW.opening_balance>99999999.99
 OR NEW.opening_balance_usd IS NULL OR NEW.opening_balance_usd<0 OR NEW.opening_balance_usd>99999999.99
  THEN RAISE EXCEPTION 'Invalid opening balance'; END IF;
  IF NEW.added_by IS NOT NULL AND NEW.added_by IS DISTINCT FROM auth.uid()
  THEN RAISE EXCEPTION 'Unauthorized creator' USING ERRCODE='42501'; END IF;
  NEW.added_by:=auth.uid();
  RETURN NEW;
 END IF;
 IF TG_OP='DELETE' THEN
  IF auth.uid() IS NULL OR NOT COALESCE(private.is_platform_owner(),false)
  THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
  IF OLD.is_active OR OLD.opening_balance<>0 OR OLD.opening_balance_usd<>0
   OR EXISTS(SELECT 1 FROM public.payments p WHERE p.cash_box_id=OLD.cash_box_id)
   OR EXISTS(SELECT 1 FROM public.expenses e WHERE e.cash_box_id=OLD.cash_box_id)
   OR EXISTS(SELECT 1 FROM public.cash_box_transfers t WHERE t.from_box_id=OLD.cash_box_id OR t.to_box_id=OLD.cash_box_id)
   OR EXISTS(SELECT 1 FROM public.payment_methods m WHERE m.cash_box_id=OLD.cash_box_id)
  THEN RAISE EXCEPTION 'Only archived unused zero-opening boxes can be deleted' USING ERRCODE='23514'; END IF;
  RETURN OLD;
 END IF;
 IF NEW.cash_box_id IS DISTINCT FROM OLD.cash_box_id OR NEW.opening_balance IS DISTINCT FROM OLD.opening_balance
 OR NEW.opening_balance_usd IS DISTINCT FROM OLD.opening_balance_usd
 OR (NEW.added_by IS DISTINCT FROM OLD.added_by AND NOT (OLD.added_by IS NOT NULL AND NEW.added_by IS NULL))
 OR NEW.created_at IS DISTINCT FROM OLD.created_at
 THEN RAISE EXCEPTION 'Cash box identity or opening balance is immutable' USING ERRCODE='42501'; END IF;
 RETURN NEW;
END;
$fn$;
-- Existing trigger must already be bound to this exact function; do not disable it.
DO $check$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM pg_trigger t WHERE t.tgrelid='public.cash_boxes'::regclass
 AND t.tgfoid='public.prevent_cash_box_mutation()'::regprocedure AND t.tgenabled IN ('O','A')
 AND (t.tgtype & 8)<>0 AND NOT t.tgisinternal)
 THEN RAISE EXCEPTION 'Expected active cash box delete trigger missing'; END IF;
END;
$check$;
CREATE FUNCTION public.rbac_fmv2_delete_cash_box(p_box_id uuid)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.is_platform_owner(),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 PERFORM pg_advisory_xact_lock(62024001);
 DELETE FROM public.cash_boxes b WHERE b.cash_box_id=p_box_id;
 IF NOT FOUND THEN RETURN false; END IF;
 PERFORM private.fmv2_audit('cash_box.delete',p_box_id);
 RETURN true;
END;
$fn$;
CREATE FUNCTION public.rbac_fmv2_delete_method(p_method_id uuid)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_method public.payment_methods%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT COALESCE(private.is_platform_owner(),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 PERFORM pg_advisory_xact_lock(62024001);
 SELECT * INTO v_method FROM public.payment_methods m WHERE m.payment_method_id=p_method_id FOR UPDATE;
 IF NOT FOUND THEN RETURN false; END IF;
 IF v_method.is_active OR EXISTS(SELECT 1 FROM public.payments p WHERE p.payment_method_id=p_method_id)
 THEN RAISE EXCEPTION 'Only inactive unused methods can be deleted' USING ERRCODE='23514'; END IF;
 DELETE FROM public.payment_methods m WHERE m.payment_method_id=p_method_id;
 PERFORM private.fmv2_audit('payment_method.delete',p_method_id);
 RETURN true;
END;
$fn$;
REVOKE ALL ON FUNCTION public.rbac_fmv2_delete_cash_box(uuid),public.rbac_fmv2_delete_method(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_delete_cash_box(uuid),public.rbac_fmv2_delete_method(uuid) TO authenticated;
REVOKE DELETE,TRUNCATE ON public.cash_boxes,public.payment_methods FROM PUBLIC,anon,authenticated;

-- FMV2-015 disposable rehearsal module. No hosted execution.
-- Returns only outcome, never student, amount, method, or receipt metadata.
CREATE FUNCTION public.rbac_fmv2_reconcile_payment(p_request_id uuid)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public,private,auth AS $fn$
DECLARE v_actor uuid:=auth.uid(); v_payment public.payments%ROWTYPE; v_seal_actor uuid;
BEGIN
 IF v_actor IS NULL OR NOT COALESCE(private.has_permission('finance.payments.record'),false)
 THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 IF p_request_id IS NULL THEN RAISE EXCEPTION 'Request required' USING ERRCODE='22023'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_request_id::text,62024015));
 SELECT * INTO v_payment FROM public.payments p WHERE p.request_id=p_request_id FOR UPDATE;
 IF FOUND THEN
  IF v_payment.added_by IS DISTINCT FROM v_actor THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
  RETURN CASE WHEN v_payment.voided_at IS NULL THEN 'recorded' ELSE 'voided' END;
 END IF;
 SELECT s.actor_id INTO v_seal_actor FROM private.fmv2_payment_request_seals s WHERE s.request_id=p_request_id;
 IF FOUND THEN
  IF v_seal_actor IS DISTINCT FROM v_actor THEN RAISE EXCEPTION 'Permission denied' USING ERRCODE='42501'; END IF;
 ELSE
  INSERT INTO private.fmv2_payment_request_seals(request_id,actor_id) VALUES(p_request_id,v_actor);
 END IF;
 RETURN 'sealed';
END;
$fn$;
REVOKE ALL ON FUNCTION public.rbac_fmv2_reconcile_payment(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.rbac_fmv2_reconcile_payment(uuid) TO authenticated;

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

-- Preserve all existing audit/outbox history. Suppress only notifications generated by this maintenance seed.
-- snapshot taken before seed while tables are locked.
UPDATE public.telegram_notification_outbox o
SET status='dead_letter',lease_until=NULL,last_failure_category='configuration'
FROM public.platform_audit_events e
WHERE e.event_id=o.event_id AND e.event_type='finance.cash_box_archived'
AND e.source='database_trigger' AND o.status='pending'
AND NOT EXISTS(SELECT 1 FROM pg_temp.fmv2_preseed_outbox x WHERE x.event_id=o.event_id);
DO $check$
BEGIN
 IF EXISTS(SELECT 1 FROM public.telegram_notification_outbox o
 WHERE NOT EXISTS(SELECT 1 FROM pg_temp.fmv2_preseed_outbox x WHERE x.event_id=o.event_id)
 AND o.status<>'dead_letter') THEN RAISE EXCEPTION 'Unexpected new outbox delivery'; END IF;
END;
$check$;

-- FMV2-007 CUTOVER DESIGN DRAFT ONLY. NOT a deployable migration.
-- Run only in disposable staging with final schema, clean seed, and migrated callers.
-- Outstanding void locking, audit, trigger and cleanup work is NOT included.
DO $gate$
BEGIN
 IF to_regclass('public.payment_methods') IS NULL
 OR to_regprocedure('public.rbac_record_payment_v3(uuid,uuid,numeric,uuid,date,text,text)') IS NULL
 OR to_regprocedure('public.rbac_fmv2_set_cash_box_active(uuid,boolean)') IS NULL
 THEN RAISE EXCEPTION 'FMV2 endpoints missing'; END IF;
 IF (SELECT count(*) FROM public.cash_boxes WHERE is_active)<>2
 OR (SELECT count(*) FROM public.payment_methods WHERE is_active)<>5
 OR EXISTS(SELECT 1 FROM public.payments WHERE payment_method_id IS NULL OR request_id IS NULL)
 THEN RAISE EXCEPTION 'FMV2 seed/cleanup gate failed'; END IF;
END;
$gate$;
CREATE UNIQUE INDEX fmv2_active_box_name_uq ON public.cash_boxes(lower(btrim(name))) WHERE is_active;
ALTER TABLE public.payments ALTER COLUMN payment_method_id SET NOT NULL,ALTER COLUMN request_id SET NOT NULL;
REVOKE EXECUTE ON FUNCTION public.rbac_record_payment(uuid,uuid,numeric,date,text,text,text) FROM PUBLIC,anon,authenticated;
REVOKE EXECUTE ON FUNCTION public.rbac_record_payment_v2(uuid,uuid,numeric,date,text,text,text) FROM PUBLIC,anon,authenticated;
REVOKE EXECUTE ON FUNCTION public.rbac_archive_cash_box(uuid) FROM PUBLIC,anon,authenticated;
REVOKE EXECUTE ON FUNCTION public.rbac_create_cash_box(character varying,character varying,character varying,numeric,text) FROM PUBLIC,anon,authenticated;
REVOKE EXECUTE ON FUNCTION public.rbac_list_payments_v2(integer,integer,uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.rbac_list_payments_v2(integer,integer,uuid,uuid) TO authenticated;
DO $verify$
BEGIN
 IF has_function_privilege('authenticated','public.rbac_record_payment(uuid,uuid,numeric,date,text,text,text)','EXECUTE')
 OR has_function_privilege('authenticated','public.rbac_record_payment_v2(uuid,uuid,numeric,date,text,text,text)','EXECUTE')
 OR has_function_privilege('authenticated','public.rbac_archive_cash_box(uuid)','EXECUTE')
 OR has_function_privilege('authenticated','public.rbac_create_cash_box(character varying,character varying,character varying,numeric,text)','EXECUTE')
 OR has_function_privilege('anon','public.rbac_list_payments_v2(integer,integer,uuid,uuid)','EXECUTE')
 THEN RAISE EXCEPTION 'Legacy grant still effective'; END IF;
END;
$verify$;
-- Rehearsal only; never commit as written.

DO $post$
BEGIN
 IF EXISTS(SELECT 1 FROM public.payments) OR EXISTS(SELECT 1 FROM public.expenses) OR EXISTS(SELECT 1 FROM public.cash_box_transfers)
 OR (SELECT count(*) FROM public.cash_boxes WHERE is_active)<>2
 OR (SELECT count(*) FROM public.payment_methods WHERE is_active)<>5
 OR (SELECT count(*) FROM public.cash_boxes WHERE NOT is_active)<>3
 OR EXISTS(SELECT 1 FROM pg_temp.fmv2_before_counts b WHERE b.students<>(SELECT count(*) FROM public.students) OR b.courses<>(SELECT count(*) FROM public.courses) OR b.enrollments<>(SELECT count(*) FROM public.enrollments) OR b.admins<>(SELECT count(*) FROM public.admins) OR b.users<>(SELECT count(*) FROM auth.users))
 OR EXISTS(SELECT 1 FROM pg_temp.fmv2_preseed_outbox o WHERE NOT EXISTS(SELECT 1 FROM public.telegram_notification_outbox n WHERE n.event_id=o.event_id))
 THEN RAISE EXCEPTION 'Release postflight failed'; END IF;
 RAISE NOTICE 'FMV2 release candidate postflight passed';
END;
$post$;
-- Owner-approved production execution after passed rehearsal.
COMMIT;
