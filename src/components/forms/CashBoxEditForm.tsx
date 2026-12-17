import { useState } from 'react';
import { translate } from '@/lib/translations';
import { supabase } from '@/lib/supabase';
import { Modal } from '@/components/ui/Modal';
import { Input, FormActions } from '@/components/ui/Form';
import { Alert } from '@/components/ui/Alert';
import { formatBalance } from '@/lib/format';
import type { CashBoxBalance } from '@/types/database';

interface Props {
  box: CashBoxBalance;
  onClose: () => void;
  onSaved: () => void;
}

export function CashBoxEditForm({ box, onClose, onSaved }: Props) {
  const [name, setName] = useState(box.name);
  const [owner, setOwner] = useState(box.owner ?? '');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const close = () => { if (!saving) onClose(); };
  const submit = async (event: React.FormEvent) => {
    event.preventDefault();
    if (saving) return;
    if (!name.trim() || name.trim().length > 255 || owner.trim().length > 255) {
      setError(translate('اسم الخزنة مطلوب، والحد الأقصى للاسم والمسؤول 255 حرفًا.'));
      return;
    }
    setSaving(true);
    setError(null);
    try {
      const { data, error: rpcError } = await supabase.rpc('rbac_fmv2_edit_cash_box', {
        p_box_id: box.cash_box_id, p_name: name.trim(), p_owner: owner.trim() || null,
      });
      if (rpcError || data !== true) {
        setError(rpcError?.message || translate('تعذر تعديل الخزنة.'));
        return;
      }
      onSaved();
      onClose();
    } catch {
      setError(translate('تعذر الاتصال بالخادم لإتمام العملية. تحقق من اتصالك وحاول مرة أخرى.'));
    } finally { setSaving(false); }
  };
  return (
    <Modal open onClose={close} title={translate('تعديل الخزنة')} subtitle={translate('يمكن تعديل الاسم والمسؤول دون تغيير الرصيد أو سجل الحركات.')}>
      <form onSubmit={submit} className="space-y-4">
        {error && <Alert variant="error">{error}</Alert>}
        <Input label={translate('اسم الخزنة')} aria-label={translate('اسم الخزنة')} required maxLength={255} value={name} disabled={saving} onChange={e => setName(e.target.value)} />
        <Input label={translate('مسؤول الخزنة')} aria-label={translate('مسؤول الخزنة')} maxLength={255} value={owner} disabled={saving} onChange={e => setOwner(e.target.value)} />
        <div className="rounded-xl bg-obsidian-700/40 p-3 text-sm">
          <p className="text-obsidian-300">{translate('الرصيد الفعلي المتوفر')}</p>
          <p className="font-num text-white">{formatBalance(box.current_balance)} · {formatBalance(box.current_balance_usd ?? 0, 'USD')}</p>
        </div>
        <FormActions>
          <button type="button" className="btn-secondary" disabled={saving} onClick={close}>{translate('إلغاء')}</button>
          <button type="submit" className="btn-primary" disabled={saving || !name.trim()}>{saving ? translate('جاري الحفظ...') : translate('حفظ التعديلات')}</button>
        </FormActions>
      </form>
    </Modal>
  );
}
