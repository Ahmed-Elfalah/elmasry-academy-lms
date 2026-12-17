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
