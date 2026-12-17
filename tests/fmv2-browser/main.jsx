import React,{useState} from 'react';
import {createRoot} from 'react-dom/client';
import {setActiveLocale} from '@/context/localeState';
import {CashBoxesPage} from '@/pages/CashBoxesPage';
import {DashboardPage} from '@/pages/DashboardPage';
import {PaymentForm} from '@/components/forms/PaymentForm';
import {ReceiptModal} from '@/components/modals/ReceiptModal';
import {QuickEnrollModal} from '@/components/forms/QuickEnrollModal';
import '../../src/index.css';
const query=new URLSearchParams(location.search);
const locale=query.get('lang')==='ar'?'ar':'en';
setActiveLocale(locale);
document.documentElement.lang=locale;
document.documentElement.dir=locale==='ar'?'rtl':'ltr';
function Harness(){
 const [view,setView]=useState(query.get('view')||'dashboard');
 const [saved,setSaved]=useState(0);
 const complete=()=>setSaved(n=>n+1);
 return <main className="p-3 sm:p-6"><nav className="flex flex-wrap gap-2 mb-3">
 {['dashboard','boxes','payment','quick'].map(v=><button key={v} onClick={()=>setView(v)}>{v}</button>)}
 </nav><output data-testid="saved">{saved}</output>
 {view==='dashboard'&&<DashboardPage/>}{view==='boxes'&&<CashBoxesPage/>}
 {view==='payment'&&<PaymentForm open preselectedEnrollmentId="e1" onClose={()=>setView('dashboard')} onSaved={complete}/>}
 {view==='receipt'&&<ReceiptModal open onClose={()=>setView('dashboard')} payment={{payment_id:'fixture',receipt_number:1,student_name:'Fixture student',course_name:'CMA',amount:50,currency:'EGP',payment_date:'2026-12-17',method:'أورانج كاش المصري',cash_box_name:'Fixture cash box'}}/>}
 {view==='quick'&&<QuickEnrollModal open preselectedCourseId="c2" preselectedStudentId="s1" onClose={()=>setView('dashboard')} onSaved={complete}/>}
 </main>;
}
createRoot(document.getElementById('root')).render(<Harness/>);
