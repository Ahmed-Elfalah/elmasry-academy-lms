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
export async function submitPayment(request: PendingPayment) {
  const { data, error } = await supabase.rpc('rbac_record_payment_v3', {
    ...request.payload, p_request_id: request.requestId,
  });
  if (error) throw new Error(error.message);
  const row = Array.isArray(data) ? data[0] : data;
  if (!row?.payment_id) throw new Error('Payment confirmation unavailable');
  return row;
}
export function validPaymentAmount(value: string) {
  return /^\d+(\.\d{1,2})?$/.test(value.trim()) && Number(value) > 0 && Number(value) <= 99999999.99;
}
