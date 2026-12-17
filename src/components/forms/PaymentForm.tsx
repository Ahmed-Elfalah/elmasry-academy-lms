import { translate, translateTemplate } from '@/lib/translations';
import { useState, useEffect, useRef } from 'react';
import { Search } from 'lucide-react';
import { supabase } from '@/lib/supabase';
import { Modal } from '@/components/ui/Modal';
import { Input, Select, Textarea, FormActions } from '@/components/ui/Form';
import { Alert } from '@/components/ui/Alert';
import { formatCurrency, todayISO } from '@/lib/format';
import type { EnrollmentBalance, PaymentMethodOption } from '@/types/database';

import { PaymentRecoveryDialog, recoveryGate } from '@/components/PaymentRecoveryDialog';
import { newPaymentRequest, submitPayment, validPaymentAmount } from '@/lib/fmv2Payments';
import type { PendingPayment } from '@/lib/fmv2Payments';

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
  const [studentSearch, setStudentSearch] = useState('');
  const [courseSearch, setCourseSearch] = useState('');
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
      setStudentSearch('');
      setCourseSearch('');
      setPaymentDate(todayISO());
      setMethod('');
      setMethods([]);
      pending.current = null;
      setRecoverToken(recoveryGate());

      Promise.all([
        supabase.rpc('rbac_list_enrollments_v2', { p_search: null, p_limit: 500, p_offset: 0 }),
        supabase.rpc('rbac_fmv2_payment_options'),
      ]).then(([enrRes, boxRes]) => {
        const enrollmentRows = ((enrRes.data ?? []) as EnrollmentBalance[]).filter(
          (enrollment) => enrollment.enrollment_status !== 'Dropped'
        );
        setEnrollments(enrollmentRows);

        if (initialEnrId) {
          const pre = enrollmentRows.find((e) => e.enrollment_id === initialEnrId);
          if (pre) setSelectedStudentId(pre.student_id);
        } else {
          setSelectedStudentId('');
        }

        if (enrRes.error || boxRes.error) setError(enrRes.error?.message || boxRes.error?.message || translate('تعذر تحميل طرق الدفع.'));
        setMethods((boxRes.data ?? []) as PaymentMethodOption[]);
      }).catch(() => setError(translate('تعذر تحميل طرق الدفع.')));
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

  const filteredStudents = studentSearch.trim()
    ? studentsList.filter((s) =>
        s.student_name.toLowerCase().includes(studentSearch.trim().toLowerCase())
      )
    : studentsList;

  // Enrollments specific to the selected student
  const studentEnrollments = selectedStudentId
    ? enrollments.filter((e) => e.student_id === selectedStudentId)
    : [];

  const filteredStudentEnrollments = courseSearch.trim()
    ? studentEnrollments.filter((e) =>
        e.course_name.toLowerCase().includes(courseSearch.trim().toLowerCase())
      )
    : studentEnrollments;

  const selectedEnr = enrollments.find((e) => e.enrollment_id === selectedEnrollment);
  const remaining = selectedEnr?.remaining_balance ?? 0;

  const handleStudentChange = (newStudentId: string) => {
    setSelectedStudentId(newStudentId);
    setCourseSearch('');
    if (!newStudentId) {
      setSelectedEnrollment('');
      return;
    }
    const studentEnrs = enrollments.filter((e) => e.student_id === newStudentId);
    if (studentEnrs.length === 1) {
      setSelectedEnrollment(studentEnrs[0].enrollment_id);
    } else if (!studentEnrs.some((e) => e.enrollment_id === selectedEnrollment)) {
      setSelectedEnrollment('');
    }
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
        {/* 2-Step Enrollment Selection: Student + Course */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 bg-obsidian-700/40 p-3 rounded-xl border border-obsidian-500/30">
          {/* 1. Student Selection with Search */}
          <div className="space-y-1.5">
            <div className="flex items-center justify-between">
              <label className="text-xs font-medium text-obsidian-100">
                {translate("1. اسم الطالب")} <span className="text-rose-400">*</span>
              </label>
              {studentsList.length > 0 && (
                <span className="text-[11px] text-obsidian-400">
                  {studentsList.length} {translate("طالب متاح")}
                </span>
              )}
            </div>

            <div className="relative">
              <Search size={14} className="absolute right-2.5 top-1/2 -translate-y-1/2 text-obsidian-400 pointer-events-none" />
              <input
                type="text"
                placeholder={translate("بحث سريع بالاسم...")}
                value={studentSearch}
                onChange={(e) => setStudentSearch(e.target.value)}
                className="w-full bg-obsidian-800/90 border border-obsidian-500/40 rounded-lg pr-8 pl-2.5 py-1.5 text-xs text-white placeholder-obsidian-400 focus:outline-none focus:border-azure-brand transition-colors"
              />
            </div>

            <Select
              value={selectedStudentId}
              onChange={(e) => handleStudentChange(e.target.value)}
              options={[
                { value: '', label: translate("-- اختر الطالب --") },
                ...filteredStudents.map((s) => ({
                  value: s.student_id,
                  label: s.student_name,
                })),
              ]}
              required
            />
          </div>

          {/* 2. Course Selection */}
          <div className="space-y-1.5">
            <div className="flex items-center justify-between">
              <label className="text-xs font-medium text-obsidian-100">
                {translate("2. الدورة التدريبية")} <span className="text-rose-400">*</span>
              </label>
              {selectedStudentId && studentEnrollments.length > 0 && (
                <span className="text-[11px] text-azure-brand font-medium">
                  {studentEnrollments.length} {translate("دورة مسجلة")}
                </span>
              )}
            </div>

            {studentEnrollments.length > 2 && (
              <div className="relative">
                <Search size={14} className="absolute right-2.5 top-1/2 -translate-y-1/2 text-obsidian-400 pointer-events-none" />
                <input
                  type="text"
                  placeholder={translate("بحث في دورات الطالب...")}
                  value={courseSearch}
                  onChange={(e) => setCourseSearch(e.target.value)}
                  className="w-full bg-obsidian-800/90 border border-obsidian-500/40 rounded-lg pr-8 pl-2.5 py-1.5 text-xs text-white placeholder-obsidian-400 focus:outline-none focus:border-azure-brand transition-colors"
                />
              </div>
            )}

            <Select
              value={selectedEnrollment}
              onChange={(e) => setSelectedEnrollment(e.target.value)}
              disabled={!selectedStudentId || studentEnrollments.length === 0}
              options={[
                {
                  value: '',
                  label: !selectedStudentId
                    ? translate("-- اختر الطالب أولاً --")
                    : studentEnrollments.length === 0
                    ? translate("لا توجد دورات نشطة لهذا الطالب")
                    : translate("-- اختر الدورة التدريبية --"),
                },
                ...filteredStudentEnrollments.map((e) => ({
                  value: e.enrollment_id,
                  label: translateTemplate('{course} (المتبقي: {amount})', {
                    course: e.course_name,
                    amount: formatCurrency(e.remaining_balance ?? 0, e.agreed_currency ?? 'EGP'),
                  }),
                })),
              ]}
              required
            />
          </div>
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
