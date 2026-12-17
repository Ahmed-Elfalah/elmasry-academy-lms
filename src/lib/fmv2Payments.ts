import { supabase } from '@/lib/supabase';
export interface PaymentRequest {
  p_enrollment_id: string;
  p_payment_method_id: string;
  p_amount: number;
  p_payment_date: string;
  p_receipt_ref: string | null;
  p_notes: string | null;
}
export interface PendingPayment { payload: PaymentRequest; requestId: string }
export function newPaymentRequest(payload: PaymentRequest): PendingPayment {
  return { payload, requestId: crypto.randomUUID() };
}
// Only an opaque UUID in tab-scoped storage; no student, amount, or payment payload.
const RECOVERY_KEY = 'fmv2.pending-payment.v1';
export function paymentRecoveryToken(): string | null {
  try { return sessionStorage.getItem(RECOVERY_KEY); }
  catch { throw new Error('Payment recovery storage unavailable'); }
}
export function clearPaymentRecovery(requestId: string) {
  if (paymentRecoveryToken() === requestId) sessionStorage.removeItem(RECOVERY_KEY);
}
export async function reconcilePayment(requestId: string): Promise<'recorded' | 'voided' | 'sealed'> {
  const {data,error} = await supabase.rpc('rbac_fmv2_reconcile_payment',{p_request_id:requestId});
  if (error) throw new Error(error.message);
  if (data !== 'recorded' && data !== 'voided' && data !== 'sealed') throw new Error('Recovery confirmation unavailable');
  clearPaymentRecovery(requestId);
  return data;
}
export async function submitPayment(request: PendingPayment) {
  const existing = paymentRecoveryToken();
  if (existing && existing !== request.requestId) throw new Error('Resolve the previous payment first');
  sessionStorage.setItem(RECOVERY_KEY, request.requestId);
  const { data, error } = await supabase.rpc('rbac_record_payment_v3', {
    ...request.payload, p_request_id: request.requestId,
  });
  if (error) throw new Error(error.message);
  const row = Array.isArray(data) ? data[0] : data;
  if (!row?.payment_id) throw new Error('Payment confirmation unavailable');
  clearPaymentRecovery(request.requestId);
  return row;
}
export function validPaymentAmount(value: string) {
  return /^\d+(\.\d{1,2})?$/.test(value.trim()) && Number(value) > 0 && Number(value) <= 99999999.99;
}
