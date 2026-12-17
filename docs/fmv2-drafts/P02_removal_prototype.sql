-- FMV2-014: reviewed prototype, disposable CI only; NOT a hosted migration.
-- Replaces the inspected cash-box trigger body, retaining existing insert/update rules.
-- Delete is allowed only for an authenticated platform owner, archived zero-opening box,
-- with no movement history (including voids) or method references, even inactive methods.
CREATE OR REPLACE FUNCTION public.prevent_cash_box_mutation()
RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,public,private,auth AS $fn$
BEGIN
 IF TG_OP='INSERT' THEN
  IF NEW.opening_balance IS NULL OR NEW.opening_balance<0 OR NEW.opening_balance>99999999.99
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
