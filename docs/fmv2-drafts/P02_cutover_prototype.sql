-- FMV2-007 CUTOVER DESIGN DRAFT ONLY. NOT a deployable migration.
-- Run only in disposable staging with final schema, clean seed, and migrated callers.
-- Outstanding void locking, audit, trigger and cleanup work is NOT included.
BEGIN;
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
ROLLBACK;
