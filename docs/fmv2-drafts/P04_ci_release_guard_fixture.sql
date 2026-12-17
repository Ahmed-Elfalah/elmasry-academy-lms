-- Additional CI fixture: inspected real movement guards + actual notification routing body.
-- No external workers; minimal event/outbox tables model relevant constraints, not full schema.
CREATE TABLE public.platform_audit_events(event_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),event_type text NOT NULL,outcome text NOT NULL,source text NOT NULL,actor_auth_user_id uuid,subject_type text,subject_id uuid,occurred_at timestamptz);
CREATE TABLE public.telegram_notification_outbox(event_id uuid PRIMARY KEY REFERENCES public.platform_audit_events,event_id_unused boolean DEFAULT false,status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','processing','retry','sent','dead_letter')),lease_until timestamptz,last_failure_category text, CHECK((status='processing')=(lease_until IS NOT NULL)));
ALTER TABLE public.cash_box_transfers ADD COLUMN added_by uuid;
CREATE OR REPLACE FUNCTION public.prevent_financial_record_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Financial records cannot be deleted; use the audited void operation.';
  END IF;

  IF (to_jsonb(NEW) - 'voided_at' - 'voided_by' - 'void_reason')
     IS DISTINCT FROM
     (to_jsonb(OLD) - 'voided_at' - 'voided_by' - 'void_reason') THEN
    RAISE EXCEPTION 'Financial record fields are immutable; use an audited void operation.';
  END IF;

  IF OLD.voided_at IS NOT NULL THEN
    RAISE EXCEPTION 'A voided financial record is immutable.';
  END IF;

  IF NEW.voided_at IS NULL THEN
    IF NEW.voided_by IS DISTINCT FROM OLD.voided_by
       OR NEW.void_reason IS DISTINCT FROM OLD.void_reason THEN
      RAISE EXCEPTION 'Void metadata may only be set as part of a void operation.';
    END IF;
  ELSIF NEW.voided_by IS NULL
     OR NULLIF(btrim(NEW.void_reason), '') IS NULL
     OR length(btrim(NEW.void_reason)) < 5 THEN
    RAISE EXCEPTION 'Voiding requires an authenticated actor and a reason of at least 5 characters.';
  END IF;

  RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.prevent_transfer_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  RAISE EXCEPTION 'Cash box transfers are append-only and cannot be updated or deleted.';
END;
$function$;
CREATE OR REPLACE FUNCTION private.route_financial_telegram_notification()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  v_event_type text;
  v_actor_auth_user_id uuid;
  v_subject_type text;
  v_subject_id uuid;
  v_event_id uuid;
BEGIN
  IF TG_TABLE_NAME = 'payments' THEN
    IF TG_OP <> 'UPDATE' OR OLD.voided_at IS NOT NULL OR NEW.voided_at IS NULL THEN
      RETURN NEW;
    END IF;
    v_event_type := 'finance.payment_voided';
    v_actor_auth_user_id := NEW.voided_by;
    v_subject_type := 'payment';
    v_subject_id := NEW.payment_id;
  ELSIF TG_TABLE_NAME = 'expenses' THEN
    IF TG_OP <> 'UPDATE' OR OLD.voided_at IS NOT NULL OR NEW.voided_at IS NULL THEN
      RETURN NEW;
    END IF;
    v_event_type := 'finance.expense_voided';
    v_actor_auth_user_id := NEW.voided_by;
    v_subject_type := 'expense';
    v_subject_id := NEW.expense_id;
  ELSIF TG_TABLE_NAME = 'cash_box_transfers' THEN
    IF TG_OP <> 'INSERT' THEN RETURN NEW; END IF;
    v_event_type := 'finance.transfer_created';
    v_actor_auth_user_id := NEW.added_by;
    v_subject_type := 'cash_box_transfer';
    v_subject_id := NEW.transfer_id;
  ELSIF TG_TABLE_NAME = 'cash_boxes' THEN
    IF TG_OP <> 'UPDATE' OR OLD.is_active IS NOT TRUE OR NEW.is_active IS NOT FALSE THEN
      RETURN NEW;
    END IF;
    v_event_type := 'finance.cash_box_archived';
    v_actor_auth_user_id := auth.uid();
    v_subject_type := 'cash_box';
    v_subject_id := NEW.cash_box_id;
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.platform_audit_events (
    event_type, outcome, source, actor_auth_user_id,
    subject_type, subject_id, occurred_at
  ) VALUES (
    v_event_type, 'success', 'database_trigger', v_actor_auth_user_id,
    v_subject_type, v_subject_id, clock_timestamp()
  ) RETURNING event_id INTO v_event_id;

  INSERT INTO public.telegram_notification_outbox (event_id)
  VALUES (v_event_id);
  RETURN NEW;
END;
$function$;
CREATE TRIGGER qa_payment_guard BEFORE DELETE OR UPDATE ON public.payments FOR EACH ROW EXECUTE FUNCTION public.prevent_financial_record_mutation();
CREATE TRIGGER qa_expense_guard BEFORE DELETE OR UPDATE ON public.expenses FOR EACH ROW EXECUTE FUNCTION public.prevent_financial_record_mutation();
CREATE TRIGGER qa_transfer_guard BEFORE DELETE OR UPDATE ON public.cash_box_transfers FOR EACH ROW EXECUTE FUNCTION public.prevent_transfer_mutation();
CREATE TRIGGER qa_archive_notify AFTER UPDATE OF is_active ON public.cash_boxes FOR EACH ROW WHEN (OLD.is_active IS TRUE AND NEW.is_active IS FALSE) EXECUTE FUNCTION private.route_financial_telegram_notification();
INSERT INTO public.payments(enrollment_id,cash_box_id,amount,payment_date,method,currency)
SELECT e.enrollment_id,b.cash_box_id,1,CURRENT_DATE,'Cash','EGP' FROM (SELECT enrollment_id FROM public.enrollments WHERE agreed_currency='EGP' LIMIT 5)e CROSS JOIN (SELECT cash_box_id FROM public.cash_boxes WHERE name='Legacy cash')b;
INSERT INTO public.expenses(cash_box_id,amount) SELECT cash_box_id,1 FROM public.cash_boxes WHERE name IN ('Legacy cash','Legacy bank');
INSERT INTO public.cash_box_transfers(from_box_id,to_box_id,amount) SELECT a.cash_box_id,b.cash_box_id,1 FROM public.cash_boxes a CROSS JOIN public.cash_boxes b WHERE a.name='Legacy cash' AND b.name IN ('Legacy bank','Legacy wallet');
INSERT INTO public.platform_audit_events(event_type,outcome,source) VALUES('auth.login_succeeded','success','database_rpc');
INSERT INTO public.telegram_notification_outbox(event_id,status) SELECT event_id,'sent' FROM public.platform_audit_events;
DO $guardtest$ BEGIN
 BEGIN DELETE FROM public.payments; RAISE EXCEPTION 'guard absent'; EXCEPTION WHEN raise_exception THEN IF SQLERRM NOT LIKE 'Financial records cannot be deleted%' THEN RAISE; END IF; END;
 RAISE NOTICE 'Real-body movement DELETE guard verified';
END;$guardtest$;
