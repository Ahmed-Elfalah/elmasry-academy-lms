import { useState } from 'react';
import { Plus, Pencil, Wallet, CreditCard, Trash2 } from 'lucide-react';
import { translate } from '@/lib/translations';
import { useQuery } from '@/lib/useQuery';
import { supabase } from '@/lib/supabase';
import { Badge } from '@/components/ui/Badge';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Alert } from '@/components/ui/Alert';
import { Modal } from '@/components/ui/Modal';
import { Input, Select, FormActions } from '@/components/ui/Form';
import type { CashBoxBalance, PaymentMethodConfig } from '@/types/database';

function MethodEditor({ method, boxes, onClose, onSaved }: {
  method: PaymentMethodConfig | null;
  boxes: CashBoxBalance[];
  onClose: () => void;
  onSaved: () => void;
}) {
  const [name, setName] = useState(method?.name ?? '');
  const [boxId, setBoxId] = useState(method?.cash_box_id ?? '');
  const [active, setActive] = useState(method?.is_active ?? true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const choices = boxes.filter(b => b.is_active || (!active && b.cash_box_id === boxId));
  const validBox = boxes.some(b => b.cash_box_id === boxId && (!active || b.is_active));
  const close = () => { if (!saving) onClose(); };
  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (saving) return;
    if (!name.trim() || name.trim().length > 50 || !validBox) {
      setError(translate('أدخل اسم طريقة الدفع واختر خزنة مناسبة.'));
      return;
    }
    setSaving(true);
    setError(null);
    try {
      const { data, error: rpcError } = await supabase.rpc('rbac_fmv2_save_method', {
        p_method_id: method?.payment_method_id ?? null,
        p_name: name.trim(),
        p_box_id: boxId,
        p_active: active,
      });
      if (rpcError || typeof data !== 'string' || !data) {
        setError(rpcError?.message || translate('تعذر حفظ طريقة الدفع.'));
        return;
      }
      onSaved();
      onClose();
    } catch {
      setError(translate('تعذر الاتصال بالخادم لإتمام العملية. تحقق من اتصالك وحاول مرة أخرى.'));
    } finally { setSaving(false); }
  };
  return (
    <Modal open onClose={close} title={translate(method ? 'تعديل طريقة الدفع' : 'إضافة طريقة دفع')}>
      <form onSubmit={submit} className="space-y-4">
        {error && <Alert variant="error">{error}</Alert>}
        <Input label={translate('اسم طريقة الدفع')} aria-label={translate('اسم طريقة الدفع')} required maxLength={50} disabled={saving} value={name} onChange={e => setName(e.target.value)} />
        <Select label={translate('الخزنة المرتبطة')} aria-label={translate('الخزنة المرتبطة')} required disabled={saving} value={validBox ? boxId : ''} onChange={e => setBoxId(e.target.value)} options={[
          {value: '', label: translate('-- اختر خزنة --')},
          ...choices.map(b => ({value: b.cash_box_id, label: b.name + (b.is_active ? '' : ' · ' + translate('مؤرشفة'))})),
        ]} />
        <label className="flex items-center gap-2 text-sm text-obsidian-100">
          <input type="checkbox" checked={active} disabled={saving} onChange={e => setActive(e.target.checked)} />
          {translate('إتاحة طريقة الدفع للدفعات الجديدة')}
        </label>
        <p className="text-xs text-obsidian-300">{translate('تغيير الخزنة أو الاسم يؤثر على الدفعات الجديدة فقط. تبقى الدفعات السابقة محفوظة.')}</p>
        <FormActions>
          <button type="button" onClick={close} disabled={saving} className="btn-secondary">{translate('إلغاء')}</button>
          <button type="submit" disabled={saving || !validBox || !name.trim()} className="btn-primary">{saving ? translate('جاري الحفظ...') : translate('حفظ التعديلات')}</button>
        </FormActions>
      </form>
    </Modal>
  );
}

// Mounted exclusively for authorized platform owners by CashBoxesPage.
export function PaymentMethodsPanel({ boxes }: { boxes: CashBoxBalance[] }) {
  const [editor, setEditor] = useState<{ method: PaymentMethodConfig | null } | null>(null);
  const { data, loading, error, refetch } = useQuery<PaymentMethodConfig[]>(async () => {
    try {
      const { data, error } = await supabase.rpc('rbac_fmv2_manage_methods_list');
      return { data: data as PaymentMethodConfig[] | null, error: error?.message ?? null };
    } catch {
      return { data: null, error: translate('تعذر تحميل طرق الدفع.') };
    }
  });
  const methods = data ?? [];
  const [deleteTarget,setDeleteTarget] = useState<PaymentMethodConfig | null>(null);
  const [deleting,setDeleting] = useState(false);
  const [deleteError,setDeleteError] = useState<string | null>(null);
  const remove = async () => {
    if (!deleteTarget || deleting) return;
    setDeleting(true);setDeleteError(null);
    try {
      const {data,error} = await supabase.rpc('rbac_fmv2_delete_method',{p_method_id:deleteTarget.payment_method_id});
      if (error || data !== true) {setDeleteError(error?.message || translate('تعذر الحذف.'));return;}
      setDeleteTarget(null);refetch();
    } catch {setDeleteError(translate('تعذر الحذف.'));} finally {setDeleting(false);}
  };
  return (
    <section className="card-surface p-4 sm:p-5 space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="min-w-0">
          <h3 className="text-white font-bold flex items-center gap-2"><CreditCard size={19} />{translate('إدارة طرق الدفع')}</h3>
          <p className="text-obsidian-300 text-sm mt-1">{translate('اربط كل طريقة دفع بخزنة واحدة وحدد إتاحتها.')}</p>
        </div>
        <button type="button" className="btn-primary" disabled={loading || !!error || !boxes.some(b => b.is_active)} onClick={() => setEditor({method:null})}><Plus size={16}/>{translate('إضافة طريقة دفع')}</button>
      </div>
      {loading ? <p className="text-sm text-obsidian-300" role="status">{translate('جاري التحميل...')}</p> : error ? (
        <Alert variant="error">{error}<button type="button" className="btn-secondary ms-2" onClick={refetch}>{translate('إعادة المحاولة')}</button></Alert>
      ) : methods.length === 0 ? <p className="text-sm text-obsidian-300">{translate('لا توجد طرق دفع بعد.')}</p> : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
          {methods.map(m => (
            <article key={m.payment_method_id} className="bg-obsidian-700/30 border border-obsidian-500/30 rounded-xl p-3 space-y-2">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <h4 className="text-white font-semibold break-words min-w-0">{m.name}</h4>
                <Badge variant={m.is_active && m.box_active ? 'emerald' : 'gray'}>{translate(m.is_active && m.box_active ? 'نشطة' : 'غير متاحة')}</Badge>
              </div>
              <p className="flex gap-2 items-center text-sm text-obsidian-300"><Wallet size={15}/><span className="break-words">{boxes.find(b => b.cash_box_id === m.cash_box_id)?.name ?? m.cash_box_name}</span></p>
              <button type="button" className="btn-secondary text-xs" onClick={() => setEditor({method:m})}><Pencil size={14}/>{translate('تعديل')}</button>
              {!m.is_active && <button type="button" className="btn-ghost text-xs text-rose-400" onClick={() => {setDeleteError(null);setDeleteTarget(m);}}><Trash2 size={14}/>{translate('حذف نهائي')}</button>}
            </article>
          ))}
        </div>
      )}
      <ConfirmDialog open={!!deleteTarget} onClose={() => {if (!deleting) setDeleteTarget(null);}} onConfirm={remove}
        title={translate('حذف طريقة الدفع نهائيًا')} message={translate('الحذف نهائي ومسموح فقط لطريقة دفع معطلة لم تستخدم في أي معاملة.')}
        confirmLabel={translate('حذف نهائي')} loading={deleting}>{deleteError && <Alert variant="error">{deleteError}</Alert>}</ConfirmDialog>
      {editor && <MethodEditor method={editor.method} boxes={boxes} onClose={() => setEditor(null)} onSaved={refetch}/>}
    </section>
  );
}
