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
