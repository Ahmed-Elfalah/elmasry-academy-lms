import { translate, translateTemplate } from '@/lib/translations';
import { useState, useEffect, useRef } from 'react';
import { supabase } from '@/lib/supabase';
import { Modal } from '@/components/ui/Modal';
import { Input, Select, Textarea, FormActions } from '@/components/ui/Form';
import { SearchableSelect } from '@/components/ui/SearchableSelect';
import { Alert } from '@/components/ui/Alert';
import { formatCurrency, todayISO } from '@/lib/format';
import type { EnrollmentBalance, PaymentMethodOption } from '@/types/database';

import { PaymentRecoveryDialog, recoveryGate } from '@/components/PaymentRecoveryDialog';
import { newPaymentRequest, submitPayment, validPaymentAmount } from '@/lib/fmv2Payments';
import type { PendingPayment } from '@/lib/fmv2Payments';

const PAYMENT_ENROLLMENT_PAGE_SIZE = 500;

async function loadAllPaymentEnrollments(): Promise<EnrollmentBalance[]> {
  const rows: EnrollmentBalance[] = [];
  let offset = 0;
  while (true) {
    const { data, error } = await supabase.rpc('rbac_list_enrollments_v2', {
      p_search: null,
      p_limit: PAYMENT_ENROLLMENT_PAGE_SIZE,
      p_offset: offset,
      p_student_id: null,
      p_course_id: null,
    });
    if (error) throw new Error(error.message);
    const page = (data ?? []) as EnrollmentBalance[];
    rows.push(...page);
    if (page.length < PAYMENT_ENROLLMENT_PAGE_SIZE) return rows;
    offset += PAYMENT_ENROLLMENT_PAGE_SIZE;
  }
}

interface PaymentFormProps {
  open: boolean;
  onClose: () => void;
  onSaved: () => void;
  preselectedEnrollmentId?: string;
}

export function PaymentForm({ open, onClose, onSaved, preselectedEnrollmentId }: PaymentFormProps) {
  const [enrollments, setEnrollments] = useState<EnrollmentBalance[]>([]);
  const [methods, setMethods] = useState<PaymentMethodOption[]>([]);
  const [recoverToken,setRecoverToken] = useState<string|null>(null);
  const pending = useRef<PendingPayment | null>(null);
  const busy = useRef(false);
  const [selectedStudentId, setSelectedStudentId] = useState('');
  const [selectedEnrollment, setSelectedEnrollment] = useState(preselectedEnrollmentId ?? '');
  const [amount, setAmount] = useState('');
  const [paymentDate, setPaymentDate] = useState(todayISO());
  const [method, setMethod] = useState('');
  const [receiptRef, setReceiptRef] = useState('');
  const [notes, setNotes] = useState('');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (open) {
      setError(null);
      setAmount('');
      setReceiptRef('');
      setNotes('');
      const initialEnrId = preselectedEnrollmentId ?? '';
      setSelectedEnrollment(initialEnrId);
      setPaymentDate(todayISO());
      setMethod('');
      setMethods([]);
      pending.current = null;
      setRecoverToken(recoveryGate());

      Promise.all([
        loadAllPaymentEnrollments(),
        supabase.rpc('rbac_fmv2_payment_options'),
      ]).then(([allEnrollments, boxRes]) => {
        const enrollmentRows = allEnrollments.filter(
          (enrollment) => enrollment.enrollment_status !== 'Dropped'
        );
        setEnrollments(enrollmentRows);

        if (initialEnrId) {
          const pre = enrollmentRows.find((e) => e.enrollment_id === initialEnrId);
          if (pre) setSelectedStudentId(pre.student_id);
          else {
            setSelectedStudentId('');
            setSelectedEnrollment('');
          }
        } else {
          setSelectedStudentId('');
        }

        if (boxRes.error) setError(boxRes.error.message || translate('تعذر تحميل طرق الدفع.'));
        setMethods((boxRes.data ?? []) as PaymentMethodOption[]);
      }).catch((err) => setError(err instanceof Error ? err.message : translate('تعذر تحميل طرق الدفع.')));
    }
  }, [open, preselectedEnrollmentId]);

  // Unique students from active enrollments
  const studentsList = Array.from(
    new Map(
      enrollments.map((e) => [
        e.student_id,
        { student_id: e.student_id, student_name: e.student_name },
      ])
    ).values()
  ).sort((a, b) => a.student_name.localeCompare(b.student_name, 'ar'));

  const studentOptions = studentsList.map((student) => ({
    value: student.student_id,
    label: student.student_name,
    searchText: student.student_name,
  }));

  // Courses are selectable only from this student's existing enrollments.
  const studentEnrollments = selectedStudentId
    ? enrollments.filter((enrollment) => enrollment.student_id === selectedStudentId)
    : [];

  const courseOptions = studentEnrollments.map((enrollment) => ({
    value: enrollment.enrollment_id,
    label: translateTemplate('{course} (المتبقي: {amount})', {
      course: enrollment.course_name,
      amount: formatCurrency(enrollment.remaining_balance ?? 0, enrollment.agreed_currency ?? 'EGP'),
    }),
    searchText: enrollment.course_name,
  }));

  const selectedEnr = enrollments.find((e) => e.enrollment_id === selectedEnrollment);
  const remaining = selectedEnr?.remaining_balance ?? 0;

  const handleStudentChange = (newStudentId: string) => {
    setSelectedStudentId(newStudentId);
    // Always require an explicit course choice after changing the student.
    setSelectedEnrollment('');
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedStudentId) { setError(translate("يرجى اختيار الطالب")); return; }
    if (!selectedEnrollment) { setError(translate("يرجى اختيار الدورة التدريبية")); return; }
    if (busy.current) return;
    const unresolved = recoveryGate();
    if (unresolved && unresolved !== pending.current?.requestId) { setRecoverToken(unresolved); return; }
    if (!methods.some(m => m.payment_method_id === method)) { setError(translate('اختر طريقة دفع متاحة.')); return; }
    if (!validPaymentAmount(amount)) { setError(translate('المبلغ يجب أن يكون أكبر من صفر ولا يمكن إدخال مبالغ بالسالب')); return; }
    const payload = {
      p_enrollment_id: selectedEnrollment, p_payment_method_id: method,
      p_amount: Number(amount), p_payment_date: paymentDate,
      p_receipt_ref: receiptRef.trim() || null, p_notes: notes.trim() || null,
    };
    if (!pending.current) pending.current = newPaymentRequest(payload);
    else if (JSON.stringify(pending.current.payload) !== JSON.stringify(payload)) {
      setError(translate('توجد دفعة غير مؤكدة. أعد نفس البيانات وحاول مرة أخرى، أو راجع سجل الدفعات قبل بدء طلب جديد.'));
      return;
    }
    busy.current = true;
    setSaving(true);
    setError(null);
    try {
      await submitPayment(pending.current);
      pending.current = null;
      onSaved();
      onClose();
    } catch (err) {
      setError(translate('تعذر تأكيد الدفعة. أعد المحاولة بنفس البيانات أو راجع سجل الدفعات قبل تسجيلها من جديد.') + ' ' + (err instanceof Error ? err.message : ''));
    } finally { busy.current = false; setSaving(false); }
  };

  if (open && recoverToken) return <PaymentRecoveryDialog token={recoverToken} onClose={onClose} onResolved={()=>{setRecoverToken(null);onSaved();onClose();}}/>;
  const selectedMethod = methods.find(m => m.payment_method_id === method);
  const close = () => { if (!busy.current && (!pending.current || window.confirm(translate('توجد دفعة غير مؤكدة. راجع سجل الدفعات قبل تسجيلها من جديد. هل تريد الإغلاق؟')))) onClose(); };
  return (
    <Modal open={open} onClose={close} title={translate("تسجيل دفعة جديدة")} subtitle={translate("أدخل تفاصيل الدفعة")}>
      <form onSubmit={handleSubmit} className="space-y-4">
        {error && <Alert variant="error">{error}</Alert>}

        <fieldset disabled={saving} className="space-y-4">
        {/* Select the student first, then one of that student's enrolled courses. */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 bg-obsidian-700/40 p-3 rounded-xl border border-obsidian-500/30">
          <SearchableSelect
            label={translate('اسم الطالب')}
            value={selectedStudentId}
            onChange={handleStudentChange}
            options={studentOptions}
            placeholder={translate('-- اختر اسم الطالب --')}
            searchPlaceholder={translate('ابحث عن اسم الطالب...')}
            emptyMessage={translate('لا توجد نتائج مطابقة.')}
            disabled={studentsList.length === 0}
            required
            hint={translateTemplate('عدد الطلاب المتاحين: {count}', { count: studentsList.length })}
          />

          <SearchableSelect
            label={translate('اسم الكورس')}
            value={selectedEnrollment}
            onChange={setSelectedEnrollment}
            options={courseOptions}
            placeholder={selectedStudentId ? translate('-- اختر اسم الكورس --') : translate('اختر الطالب أولاً')}
            searchPlaceholder={translate('ابحث عن اسم الكورس...')}
            emptyMessage={translate('لا توجد كورسات مسجلة لهذا الطالب.')}
            noResultsMessage={translate('لا توجد نتائج مطابقة.')}
            disabled={!selectedStudentId || studentEnrollments.length === 0}
            required
            hint={selectedStudentId && studentEnrollments.length > 0
              ? translateTemplate('عدد الكورسات المسجلة: {count}', { count: studentEnrollments.length })
              : undefined}
          />
        </div>

        {selectedEnr && (
          <div className="bg-obsidian-700/60 rounded-lg p-3 border border-obsidian-500/30 text-xs space-y-1">
            <div className="flex justify-between">
              <span className="text-obsidian-300">{translate("المبلغ المتفق عليه:")}</span>
              <span className="text-white font-num font-semibold">{formatCurrency(selectedEnr.agreed_cost ?? 0, selectedEnr.agreed_currency ?? 'EGP')}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-obsidian-300">{translate("إجمالي المدفوع سابقاً:")}</span>
              <span className="text-emerald-light font-num font-semibold">{formatCurrency(selectedEnr.total_paid ?? 0, selectedEnr.agreed_currency ?? 'EGP')}</span>
            </div>
            <div className="flex justify-between">
              <span className="text-obsidian-300">{translate("المتبقي المطلوب:")}</span>
              <span className="text-amber-400 font-num font-semibold">{formatCurrency(selectedEnr.remaining_balance ?? 0, selectedEnr.agreed_currency ?? 'EGP')}</span>
            </div>
          </div>
        )}

        <Input label={translate("الخزنة المستلمة")} value={selectedMethod?.cash_box_name ?? "—"} readOnly />

        <div className="grid grid-cols-2 gap-4">
          <Input
            label={translateTemplate('المبلغ ({currency})', { currency: selectedEnr?.agreed_currency ?? 'EGP' })}
            type="number"
            step="0.01"
            min="0.01"
            max={remaining > 0 ? remaining : undefined}
            placeholder="0.00"
            value={amount}
            onChange={(e) => { const v = e.target.value; if (!v.startsWith("-")) setAmount(v); }}
            required
            hint={selectedEnr ? translateTemplate('الحد الأقصى: {amount}', { amount: formatCurrency(remaining, selectedEnr.agreed_currency ?? 'EGP') }) : undefined}
          />
          <Input
            label={translate("تاريخ الدفع")}
            type="date"
            value={paymentDate}
            onChange={(e) => setPaymentDate(e.target.value)}
            required
          />
        </div>

        <div className="grid grid-cols-2 gap-4">
          <Select
            label={translate("طريقة الدفع")}
            value={method}
            onChange={(e) => setMethod(e.target.value)}
            options={[{value: "", label: translate("اختر طريقة دفع متاحة.")}, ...methods.map(m => ({value:m.payment_method_id,label:m.method_name}))]}
            required
          />
          <Input
            label={translate("مرجع التحويل الخارجي (اختياري)")}
            placeholder={translate("رقم عملية البنك أو المحفظة")}
            value={receiptRef}
            onChange={(e) => setReceiptRef(e.target.value)}
          />
        </div>

        <Textarea
          label={translate("ملاحظات")}
          rows={2}
          placeholder={translate("أي تفاصيل إضافية...")}
          value={notes}
          onChange={(e) => setNotes(e.target.value)}
        />

        </fieldset>
        <FormActions>
          <button type="button" onClick={close} disabled={saving} className="btn-secondary">{translate("إلغاء")}</button>
          <button type="submit" disabled={saving || !selectedMethod} className="btn-primary">
            {saving ? translate("جاري التسجيل...") : translate("تسجيل الدفعة")}
          </button>
        </FormActions>
      </form>
    </Modal>
  );
}
