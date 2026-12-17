import { useState } from 'react';
import { Modal } from '@/components/ui/Modal';
import { Alert } from '@/components/ui/Alert';
import { FormActions } from '@/components/ui/Form';
import { translate } from '@/lib/translations';
import { paymentRecoveryToken, reconcilePayment } from '@/lib/fmv2Payments';

export function recoveryGate(): string | null {
  try { return paymentRecoveryToken(); }
  catch { return 'storage-unavailable'; }
}
export function PaymentRecoveryDialog({token,onClose,onResolved}: {token:string;onClose:()=>void;onResolved:()=>void}) {
  const [busy,setBusy]=useState(false);
  const [error,setError]=useState<string|null>(null);
  const [result,setResult]=useState<'recorded'|'voided'|'sealed'|null>(null);
  const resolve=async()=>{
    if(busy||token==='storage-unavailable')return;
    setBusy(true);setError(null);
    try{setResult(await reconcilePayment(token));}
    catch{setError(translate('تعذر التحقق من الطلب السابق. لا تسجل دفعة جديدة قبل التأكد.'));}
    finally{setBusy(false);}
  };
  const close=()=>{if(!busy){if(result)onResolved();else onClose();}};
  return <Modal open onClose={close} title={translate('مراجعة طلب الدفع السابق')}>
    <div className="space-y-4">
      {token==='storage-unavailable'?<Alert variant="error">{translate('تخزين الاستعادة غير متاح. لا يمكن تسجيل دفعة بأمان.')}</Alert>:
        result ? <Alert variant={result==='recorded'?'success':'warning'}>{translate(result==='recorded'?'الدفعة السابقة مسجلة بالفعل. لا تسجلها مرة أخرى.':result==='voided'?'الدفعة السابقة ملغاة. راجع السجل قبل أي تحصيل جديد.':'لم تسجل الدفعة السابقة وتم إغلاق طلبها لمنع تنفيذه لاحقًا. راجع الاشتراك قبل بدء طلب جديد.')}</Alert>:
        <Alert variant="warning">{translate('يوجد طلب دفع غير مؤكد. تحقق من السيرفر؛ إذا لم تسجل الدفعة سيتم إغلاق الطلب لمنع تنفيذه لاحقًا. راجع الاشتراك والسجل قبل تحصيل جديد.')}</Alert>}
      {error&&<Alert variant="error">{error}</Alert>}
      <FormActions>
        <button type="button" className="btn-secondary" disabled={busy} onClick={close}>{translate(result?'تمت المراجعة':'إلغاء')}</button>
        {!result&&token!=='storage-unavailable'&&<button type="button" className="btn-primary" disabled={busy} onClick={resolve}>{translate('تحقق وأغلق الطلب غير المسجل')}</button>}
      </FormActions>
    </div>
  </Modal>;
}
