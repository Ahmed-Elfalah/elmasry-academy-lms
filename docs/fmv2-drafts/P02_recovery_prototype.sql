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
