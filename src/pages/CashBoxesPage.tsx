import { translate } from '@/lib/translations';
import { translateTemplate } from '@/lib/translations';
import { useState } from 'react';
import { Plus, ArrowRightLeft, Archive, History, Pencil, RotateCcw, Trash2 } from 'lucide-react';
import { useQuery } from '@/lib/useQuery';
import { supabase } from '@/lib/supabase';
import { Badge } from '@/components/ui/Badge';
import { EmptyState, PageLoader } from '@/components/ui/Feedback';
import { Alert } from '@/components/ui/Alert';
import { CashBoxForm, TransferForm } from '@/components/forms/CashBoxForm';
import { PaymentMethodsPanel } from '@/components/PaymentMethodsPanel';
import { CashBoxEditForm } from '@/components/forms/CashBoxEditForm';
import { CashBoxLedgerModal } from '@/components/CashBoxLedgerModal';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { formatCurrency, formatEGP, formatBalance } from '@/lib/format';
import type { CashBoxBalance } from '@/types/database';
import { useAuth } from '@/context/useAuth';

const TYPE_LABELS: Record<string, string> = {
  'Main': 'رئيسية', 'Branch': 'فرع', 'Online': 'أونلاين', 'Bank': 'بنك', 'Petty Cash': 'فرعية',
};

const TYPE_VARIANTS: Record<string, 'emerald' | 'blue' | 'amber' | 'violet' | 'gray'> = {
  'Main': 'emerald', 'Branch': 'blue', 'Online': 'amber', 'Bank': 'violet', 'Petty Cash': 'gray',
};

export function CashBoxesPage() {
  const { permissions, isOwner, authorizationReady } = useAuth();
  const canCreateCashBox = permissions.includes('finance.cash_boxes.create');
  const canEditCashBox = permissions.includes('finance.cash_boxes.update');
  const [editTarget, setEditTarget] = useState<CashBoxBalance | null>(null);
  const canArchiveCashBox = permissions.includes('finance.cash_boxes.archive');
  const canTransferFunds = permissions.includes('finance.transfers.create');
  const [formOpen, setFormOpen] = useState(false);
  const [transferOpen, setTransferOpen] = useState(false);
  const [ledgerTarget, setLedgerTarget] = useState<CashBoxBalance | null>(null);
  const [archiveTarget, setArchiveTarget] = useState<CashBoxBalance | null>(null);
  const [archiving, setArchiving] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<CashBoxBalance | null>(null);
  const [deleting, setDeleting] = useState(false);
  const [deleteError, setDeleteError] = useState<string | null>(null);
  const [archiveError, setArchiveError] = useState<string | null>(null);

  const { data: boxes, loading, error: queryError, refetch } = useQuery<CashBoxBalance[]>(async () => {
    const { data, error } = await supabase.rpc('rbac_list_cash_boxes_v2');
    return { data: data as CashBoxBalance[] | null, error: error?.message ?? null };
  });

  const handleArchive = async () => {
    if (!archiveTarget || !canArchiveCashBox || archiving) return;
    setArchiving(true);
    setArchiveError(null);
    try {
      const { data, error } = await supabase.rpc('rbac_fmv2_set_cash_box_active', {
        p_box_id: archiveTarget.cash_box_id,
        p_active: !archiveTarget.is_active,
      });

      if (error) {
        setArchiveError(error.message || translate("تعذر تغيير حالة الخزنة. حاول مرة أخرى."));
        return;
      }

      if (data !== true) {
        setArchiveError(translate("تعذر تغيير حالة الخزنة. حاول مرة أخرى."));
        return;
      }

      setArchiveTarget(null);
      refetch();
    } catch {
      setArchiveError(translate("تعذر الاتصال بالخادم لإتمام العملية. تحقق من اتصالك وحاول مرة أخرى."));
    } finally {
      setArchiving(false);
    }
  };

  const handleDelete = async () => {
    if (!authorizationReady || !isOwner || !deleteTarget || deleting) return;
    setDeleting(true); setDeleteError(null);
    try {
      const {data,error} = await supabase.rpc('rbac_fmv2_delete_cash_box',{p_box_id:deleteTarget.cash_box_id});
      if (error || data !== true) { setDeleteError(error?.message || translate('تعذر الحذف.')); return; }
      setDeleteTarget(null); refetch();
    } catch { setDeleteError(translate('تعذر الحذف.')); }
    finally { setDeleting(false); }
  };
  if (loading) return <PageLoader />;
  if (queryError) return <Alert variant="error">{queryError}<button type="button" className="btn-secondary ms-2" onClick={refetch}>{translate('إعادة المحاولة')}</button></Alert>;

  const activeBoxes = boxes?.filter((b) => b.is_active) ?? [];
  const archivedBoxes = boxes?.filter((b) => !b.is_active) ?? [];

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h2 className="text-white font-bold text-xl">{translate("الخزن وصناديق المال")}</h2>
          <p className="text-obsidian-300 text-sm mt-1">{translate("إدارة كل صناديق المال والأرصدة")}</p>
        </div>
        <div className="flex gap-2">
          {canTransferFunds && <button onClick={() => setTransferOpen(true)} className="btn-secondary" disabled={activeBoxes.length < 2}>
            <ArrowRightLeft size={18} />
            {translate("تحويل أموال")}</button>}
          {canCreateCashBox && <button onClick={() => setFormOpen(true)} className="btn-primary">
            <Plus size={18} />
            {translate("إنشاء خزنة")}</button>}
        </div>
      </div>

      {activeBoxes.length === 0 && archivedBoxes.length === 0 ? (
        <div className="card-surface">
          <EmptyState
            message={translate("لا توجد خزن منشأة — اضغط على زر إنشاء خزنة للبدء")}
            action={canCreateCashBox ? <button onClick={() => setFormOpen(true)} className="btn-primary"><Plus size={16} /> {translate("إنشاء خزنة")}</button> : undefined}
          />
        </div>
      ) : (
        <>
          {/* Active boxes */}
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
            {activeBoxes.map((box) => (
              <div key={box.cash_box_id} className="card-surface p-5 hover:border-obsidian-400/50 transition-all">
                <div className="flex items-start justify-between gap-2 mb-4">
                  <div>
                    <h3 className="text-white font-bold text-base">{box.name}</h3>
                    <p className="text-obsidian-300 text-xs mt-1">{box.owner ?? '—'}</p>
                  </div>
                  <Badge variant={TYPE_VARIANTS[box.type] ?? 'gray'}>
                    {translate(TYPE_LABELS[box.type] ?? box.type)}
                  </Badge>
                </div>

                <div className="bg-obsidian-700/40 rounded-xl p-4 mb-4 text-center">
                  <p className="text-obsidian-300 text-xs mb-1">{translate("الرصيد الفعلي المتوفر")}</p>
                  <div className="space-y-1">
                    <p className={`font-num font-bold text-2xl ${box.current_balance < 0 ? 'text-rose-400' : 'text-emerald-light'}`}>{formatBalance(box.current_balance)}</p>
                    <p className={`font-num font-bold text-lg ${(box.current_balance_usd ?? 0) < 0 ? 'text-rose-400' : 'text-emerald-light'}`}>{formatBalance(box.current_balance_usd ?? 0, 'USD')}</p>
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-2 text-xs">
                  <div className="bg-obsidian-700/30 rounded-lg p-2.5">
                    <p className="text-obsidian-300 mb-0.5">{translate("رصيد بداية المدة")}</p>
                    <p className="text-obsidian-100 font-num font-semibold">{formatEGP(box.opening_balance)}</p>
                  </div>
                  <div className="bg-obsidian-700/30 rounded-lg p-2.5">
                    <p className="text-obsidian-300 mb-0.5">{translate("المقبوضات الواردة")}</p>
                    <p className="text-emerald-light font-num font-semibold">{formatEGP(box.total_payments_in)}</p>
                  </div>
                  <div className="bg-obsidian-700/30 rounded-lg p-2.5">
                    <p className="text-obsidian-300 mb-0.5">{translate('المقبوضات الواردة بالدولار')}</p>
                    <p className="text-emerald-light font-num font-semibold">{formatCurrency(box.total_payments_in_usd ?? 0, 'USD')}</p>
                  </div>
                  <div className="bg-obsidian-700/30 rounded-lg p-2.5">
                    <p className="text-obsidian-300 mb-0.5">{translate("المصروفات الصادرة")}</p>
                    <p className="text-rose-400 font-num font-semibold">{formatEGP(Math.abs(box.total_expenses_out))}</p>
                  </div>
                  <div className="bg-obsidian-700/30 rounded-lg p-2.5">
                    <p className="text-obsidian-300 mb-0.5">{translate("صافي حركات التحويل")}</p>
                    <p className="text-azure-brand font-num font-semibold">
                      {box.total_transfers_in - box.total_transfers_out === 0
                        ? formatEGP(0)
                        : box.total_transfers_in >= box.total_transfers_out
                        ? `${translate("وارد")} ${formatEGP(box.total_transfers_in - box.total_transfers_out)}`
                        : `${translate("صادر")} ${formatEGP(Math.abs(box.total_transfers_in - box.total_transfers_out))}`}
                    </p>
                  </div>
                </div>

                <div className="flex flex-wrap gap-2 mt-4 pt-3 border-t border-obsidian-500/20">
                  <button
                    onClick={() => setLedgerTarget(box)}
                    className="btn-secondary flex-1 text-xs py-1.5 flex items-center justify-center gap-1.5"
                  >
                    <History size={14} /> {translate("سجل الحركات")}
                  </button>
                  {canEditCashBox && <button onClick={() => setEditTarget(box)} className="btn-ghost text-xs py-1.5" title={translate('تعديل الخزنة')}><Pencil size={14} /> {translate('تعديل')}</button>}
                  {canArchiveCashBox && <button
                    onClick={() => setArchiveTarget(box)}
                    className="btn-ghost text-xs py-1.5 text-obsidian-300 hover:text-amber-400"
                    title={translate("أرشفة الخزنة")}
                  >
                    <Archive size={14} /> {translate("أرشفة")}</button>}
                </div>
              </div>
            ))}
          </div>

          {/* Archived boxes */}
          {archivedBoxes.length > 0 && (
            <div className="space-y-3 mt-8">
              <h3 className="text-obsidian-300 text-sm font-semibold">{translate("الخزن المؤرشفة")}</h3>
              <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
                {archivedBoxes.map((box) => (
                  <div key={box.cash_box_id} className="card-surface p-4 opacity-50 hover:opacity-80 transition-opacity">
                    <div className="flex items-center justify-between mb-2">
                      <h4 className="text-white font-medium text-sm">{box.name}</h4>
                      <div className="flex items-center gap-2">
                        <button
                          onClick={() => setLedgerTarget(box)}
                          className="text-xs text-obsidian-300 hover:text-white flex items-center gap-1"
                          title={translate("سجل الحركات")}
                        >
                          <History size={13} /> {translate("سجل الحركات")}
                        </button>
                        {canEditCashBox && <button onClick={() => setEditTarget(box)} className="btn-ghost text-xs" title={translate('تعديل الخزنة')}><Pencil size={14} /> {translate('تعديل')}</button>}
                        {canArchiveCashBox && <button onClick={() => setArchiveTarget(box)} className="btn-ghost text-xs" title={translate('استعادة الخزنة')}><RotateCcw size={14} /> {translate('استعادة')}</button>}
                        {authorizationReady && isOwner && <button type="button" className="btn-ghost text-xs text-rose-400" title={translate('حذف الخزنة نهائيًا')} onClick={() => {setDeleteError(null);setDeleteTarget(box);}}><Trash2 size={14}/></button>}
                        <Badge variant="gray">{translate("مؤرشفة")}</Badge>
                      </div>
                    </div>
                    <p className="text-obsidian-300 text-xs font-num">
                      {translate("الرصيد:")}{' '}{formatBalance(box.current_balance)}
                    </p>
                  </div>
                ))}
              </div>
            </div>
          )}
        </>
      )}

      {authorizationReady && isOwner && <PaymentMethodsPanel boxes={boxes ?? []} />}
      {canEditCashBox && editTarget && <CashBoxEditForm key={editTarget.cash_box_id} box={editTarget} onClose={() => setEditTarget(null)} onSaved={refetch} />}
      <CashBoxForm open={formOpen} onClose={() => setFormOpen(false)} onSaved={refetch} />
      <TransferForm open={transferOpen} onClose={() => setTransferOpen(false)} onSaved={refetch} cashBoxes={activeBoxes} />
      <CashBoxLedgerModal open={!!ledgerTarget} onClose={() => setLedgerTarget(null)} box={ledgerTarget} />
      <ConfirmDialog open={!!deleteTarget} onClose={() => {if (!deleting) setDeleteTarget(null);}} onConfirm={handleDelete}
        title={translate('حذف الخزنة نهائيًا')} message={translate('الحذف نهائي ومسموح فقط للخزنة المؤرشفة غير المستخدمة وذات رصيد افتتاحي صفري.')}
        confirmLabel={translate('حذف نهائي')} loading={deleting}>
        {deleteError && <Alert variant="error">{deleteError}</Alert>}
      </ConfirmDialog>
      <ConfirmDialog
        open={!!archiveTarget}
        onClose={() => {
          if (!archiving) {
            setArchiveTarget(null);
            setArchiveError(null);
          }
        }}
        onConfirm={handleArchive}
        title={translate(archiveTarget?.is_active ? "أرشفة الخزنة" : "استعادة الخزنة")}
        message={archiveTarget?.is_active ? translateTemplate('هل أنت متأكد من أرشفة خزنة "{box}"؟ لن تظهر في خيارات الدفع أو الصرف ولكن ستبقى كل معاملاتها التاريخية محفوظة.', { box: archiveTarget?.name ?? '' }) : translateTemplate('هل تريد استعادة خزنة "{box}" وإتاحتها للاستخدام؟', { box: archiveTarget?.name ?? '' })}
        confirmLabel={translate(archiveTarget?.is_active ? 'أرشفة' : 'استعادة')}
        loading={archiving}
        danger={false}
      >
        {archiveError && <Alert variant="error">{archiveError}</Alert>}
      </ConfirmDialog>
    </div>
  );
}
