import { BookOpen, Users, TrendingUp } from 'lucide-react';
import { translate } from '@/lib/translations';
import { formatCurrency, formatNumber } from '@/lib/format';
import { Alert } from '@/components/ui/Alert';
import type { CourseOperationalStats, CourseFinanceStats, Currency } from '@/types/database';

type Props = {
  operational: CourseOperationalStats[] | null;
  finance: CourseFinanceStats[] | null;
  canReadOperational: boolean;
  canReadFinance: boolean;
  operationalLoading: boolean;
  financeLoading: boolean;
  operationalError: string | null;
  financeError: string | null;
  retryOperational: () => void;
  retryFinance: () => void;
};

function MoneyPanel({ row }: { row: CourseFinanceStats }) {
  const { currency } = row;
  const expected = Number(row.expected);
  const collected = Number(row.collected);
  const remaining = Number(row.remaining);
  const overpaid = Number(row.overpaid);
  const ratio = expected > 0 ? collected / expected * 100 : null;
  const progress = ratio === null ? 0 : Math.max(0, Math.min(100, ratio));
  return (
    <div className="rounded-xl bg-obsidian-700/40 p-3 space-y-3">
      <p className="text-xs font-medium text-obsidian-200">{translate(currency === 'EGP' ? 'جنيه مصري (EGP)' : 'دولار أمريكي (USD)')}</p>
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-2">
        {[
          { label: 'المبلغ الإجمالي', value: expected, color: 'text-white' },
          { label: 'المدفوع', value: collected, color: 'text-emerald-light' },
          { label: 'المتبقي', value: remaining, color: 'text-amber-400' },
        ].map(item => (
          <div key={item.label} className="rounded-lg bg-obsidian-800/40 p-2 min-w-0">
            <p className="text-xs text-obsidian-300">{translate(item.label)}</p>
            <p dir="ltr" className={'font-num font-bold text-sm break-words mt-1 ' + item.color}>{formatCurrency(item.value, currency)}</p>
          </div>
        ))}
      </div>
      <div className="flex justify-between text-xs text-obsidian-300">
        <span>{translate('نسبة التحصيل')}</span>
        <span dir="ltr" className="font-num">{ratio === null ? '—' : formatNumber(Math.round(ratio * 10) / 10) + '%'}</span>
      </div>
      <div role="progressbar" aria-label={translate('نسبة التحصيل')} aria-valuemin={0} aria-valuemax={100} aria-valuenow={progress} className="h-1.5 bg-obsidian-500/40 rounded-full overflow-hidden">
        <div className="h-full bg-emerald-brand rounded-full transition-all" style={{width: progress + '%'}} />
      </div>
      {overpaid > 0 && <p className="text-xs text-amber-400">{translate('مدفوعات زائدة')}: {formatCurrency(overpaid, currency)}</p>}
    </div>
  );
}

export function CourseDashboardCards(props: Props) {
  const { canReadOperational, canReadFinance, operationalLoading, financeLoading, operationalError, financeError } = props;
  if (!canReadOperational && !canReadFinance) return null;
  // Never expose cached finance data after permission changes.
  const operational = canReadOperational && !operationalLoading && !operationalError ? props.operational : null;
  const finance = canReadFinance && !financeLoading && !financeError ? props.finance : null;
  const courses = new Map<string, string>();
  for (const row of operational ?? []) courses.set(row.course_id, row.course_name);
  for (const row of finance ?? []) courses.set(row.course_id, row.course_name);
  const students = new Map((operational ?? []).map(row => [row.course_id, Number(row.student_count)]));
  const money = new Map((finance ?? []).map(row => [row.course_id + ':' + row.currency, row]));
  const sorted = [...courses.entries()].sort((a, b) => a[1].localeCompare(b[1]) || a[0].localeCompare(b[0]));
  const loading = (canReadOperational && operationalLoading) || (canReadFinance && financeLoading);
  const error = (canReadOperational && operationalError) || (canReadFinance && financeError);
  return (
    <section className="space-y-3">
      <h3 className="text-white font-bold text-base flex items-center gap-2"><BookOpen size={19} className="text-azure-brand"/>{translate('توزيع الطلاب والتحصيل حسب الكورس النشط')}</h3>
      <p className="text-xs text-obsidian-300">{translate('كل كورس نشط يعرض عدد طلابه وإجمالي الرسوم والمدفوع والمتبقي على تسجيلاته النشطة.')}</p>
      {canReadOperational && operationalError && <Alert variant="error">{translate('تعذر تحميل أعداد الطلاب.')} <button type="button" className="btn-secondary ms-2" onClick={props.retryOperational}>{translate('إعادة المحاولة')}</button></Alert>}
      {canReadFinance && financeError && <Alert variant="error">{translate('تعذر تحميل مالية الدورات.')} <button type="button" className="btn-secondary ms-2" onClick={props.retryFinance}>{translate('إعادة المحاولة')}</button></Alert>}
      {loading && <p role="status" className="text-sm text-obsidian-300">{translate('جاري التحميل...')}</p>}
      {!loading && !error && sorted.length === 0 && <p className="card-surface p-4 text-sm text-obsidian-300">{translate('لا توجد كورسات نشطة حالياً')}</p>}
      <div className="grid grid-cols-1 xl:grid-cols-2 gap-4">
        {sorted.map(([id, name]) => (
          <article key={id} className="card-surface p-4 lg:p-5 space-y-4 min-w-0 bg-gradient-to-br from-obsidian-700/40 to-transparent">
            <div className="flex items-start justify-between gap-3">
              <div className="min-w-0">
                <p className="text-xs text-obsidian-300">{translate('الدورات النشطة')}</p>
                <h4 className="text-lg font-bold text-white break-words">{name}</h4>
              </div>
              <div className="w-10 h-10 shrink-0 rounded-lg bg-azure-brand/15 text-azure-brand flex items-center justify-center"><BookOpen size={20}/></div>
            </div>
            {canReadOperational && operational && students.has(id) && <div className="flex items-center gap-3 text-emerald-light">
              <Users size={20}/><p className="font-num font-bold text-2xl">{formatNumber(students.get(id)!)}</p><span className="text-sm text-obsidian-300">{translate('عدد الطلاب')}</span>
            </div>}
            {canReadFinance && finance && <div className="space-y-2">
              <h5 className="flex items-center gap-2 text-xs text-obsidian-200 font-semibold"><TrendingUp size={15}/>{translate('مالية الدورة')}</h5>
              {(['EGP', 'USD'] as Currency[]).map(currency => {
                const row = money.get(id + ':' + currency);
                return row ? <MoneyPanel key={currency} row={row}/> : null;
              })}
            </div>}
          </article>
        ))}
      </div>
    </section>
  );
}
