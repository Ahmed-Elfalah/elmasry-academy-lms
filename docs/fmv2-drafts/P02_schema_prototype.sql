-- FMV2 P02 DESIGN PROTOTYPE / NOT A MIGRATION / NOT APPROVED FOR HOSTED EXECUTION.
-- For a verified disposable PostgreSQL baseline only, after review.
-- No cleanup, seed, old-endpoint cutover or permission catalog changes here.
-- Expected existing live schema verified read-only 2026-12-17.
BEGIN;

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
ROLLBACK;
