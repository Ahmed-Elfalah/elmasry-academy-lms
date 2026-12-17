// TEST ONLY. No network client, credentials or external services.
import { useAuth } from './auth.mjs';
const boxes = ['Masry fixture','Yahya fixture','Archived fixture'].map((name,i) => ({
 cash_box_id:'b'+(i+1),name,type:'Main',owner:'Fixture',is_active:i<2,
 opening_balance:0,opening_balance_usd:0,total_payments_in:0,total_payments_in_usd:0,total_expenses_out:0,total_transfers_in:0,total_transfers_out:0,current_balance:0,current_balance_usd:0,
}));
const methods = [{payment_method_id:'m1',name:'Fixture wallet',cash_box_id:'b1',is_active:true},{payment_method_id:'m2',name:'Fixture cash',cash_box_id:'b2',is_active:true}];
const students=[{student_id:'s1',name:'Fixture student'},{student_id:'s2',name:'Second fixture student'}];
const courses=[{course_id:'c1',course_name:'CMA',availability_status:'Active',default_cost:1000,default_cost_usd:200},{course_id:'c2',course_name:'System',availability_status:'Active',default_cost:500,default_cost_usd:100}];
const baseEnrollments=[
 {enrollment_id:'e1',student_id:'s1',student_name:'Fixture student',course_id:'c1',course_name:'CMA',enrollment_status:'Active',agreed_cost:1000,agreed_currency:'EGP',total_paid:0,remaining_balance:1000},
 {enrollment_id:'e2',student_id:'s1',student_name:'Fixture student',course_id:'c2',course_name:'System',enrollment_status:'Active',agreed_cost:500,agreed_currency:'EGP',total_paid:100,remaining_balance:400},
 {enrollment_id:'e3',student_id:'s2',student_name:'Second fixture student',course_id:'c1',course_name:'CMA',enrollment_status:'Active',agreed_cost:1000,agreed_currency:'EGP',total_paid:0,remaining_balance:1000},
];
const manyEnrollments=[baseEnrollments[0],...Array.from({length:499},(_,i)=>({enrollment_id:'bulk-enr-'+i,student_id:'bulk-student-'+i,student_name:'Bulk Student '+i,course_id:'c1',course_name:'CMA',enrollment_status:'Active',agreed_cost:1000,agreed_currency:'EGP',total_paid:0,remaining_balance:1000})),{enrollment_id:'beyond-page',student_id:'s999',student_name:'Beyond Page Student',course_id:'c2',course_name:'System',enrollment_status:'Active',agreed_cost:500,agreed_currency:'EGP',total_paid:0,remaining_balance:500}];
const enrollments=new URLSearchParams(location.search).get('many')==='1'?manyEnrollments:baseEnrollments;
const calls=[], records=new Map();
let failOnce=new URLSearchParams(location.search).get('fail')==='1';
const ok=data=>({data:structuredClone(data),error:null});
const err=message=>({data:null,error:{message}});
const methodRows=()=>methods.map(m=>({...m,cash_box_name:boxes.find(b=>b.cash_box_id===m.cash_box_id)?.name,box_active:boxes.find(b=>b.cash_box_id===m.cash_box_id)?.is_active}));
window.__fmv2={calls,records,boxes,methods,enrollments};
export const supabase={rpc:async (name,args={})=>{
 calls.push({name,args:structuredClone(args)});
 const auth=useAuth();
 switch(name){
 case 'rbac_list_cash_boxes_v2': return ok(boxes);
 case 'rbac_fmv2_edit_cash_box': {const b=boxes.find(x=>x.cash_box_id===args.p_box_id);Object.assign(b,{name:args.p_name,owner:args.p_owner});return ok(true);}
 case 'rbac_fmv2_set_cash_box_active': {const b=boxes.find(x=>x.cash_box_id===args.p_box_id);if(!args.p_active&&methods.some(m=>m.cash_box_id===b.cash_box_id&&m.is_active))return err('Reassign or archive active payment methods first');b.is_active=args.p_active;return ok(true);}
 case 'rbac_fmv2_delete_cash_box': {const i=boxes.findIndex(x=>x.cash_box_id===args.p_box_id);if(!auth.isOwner||i<0||boxes[i].is_active||methods.some(m=>m.cash_box_id===args.p_box_id)||[...records.values()].some(r=>r.box===args.p_box_id))return err('Only archived unused zero-opening boxes can be deleted');boxes.splice(i,1);return ok(true);}
 case 'rbac_fmv2_delete_method': {const i=methods.findIndex(x=>x.payment_method_id===args.p_method_id);if(!auth.isOwner||i<0||methods[i].is_active||[...records.values()].some(r=>r.payload.p_payment_method_id===args.p_method_id))return err('Only inactive unused methods can be deleted');methods.splice(i,1);return ok(true);}
 case 'rbac_fmv2_manage_methods_list': return auth.isOwner?ok(methodRows()):err('Denied');
 case 'rbac_fmv2_save_method': {if(!auth.isOwner)return err('Denied');const id=args.p_method_id||'m'+(methods.length+1);const patch={payment_method_id:id,name:args.p_name,cash_box_id:args.p_box_id,is_active:args.p_active};const m=methods.find(x=>x.payment_method_id===id);if(m)Object.assign(m,patch);else methods.push(patch);return ok(id);}
 case 'rbac_fmv2_payment_options': return ok(methodRows().filter(m=>m.is_active&&m.box_active).map(m=>({payment_method_id:m.payment_method_id,method_name:m.name,cash_box_id:m.cash_box_id,cash_box_name:m.cash_box_name})));
 case 'rbac_list_enrollments_v2': {const offset=args.p_offset??0,limit=args.p_limit??500;return ok(enrollments.slice(offset,offset+limit));}
 case 'rbac_list_courses_v2': return ok(courses);
 case 'rbac_list_students_v2': return ok(students);
 case 'rbac_enroll_student_v2': {const e={enrollment_id:'e4',student_id:args.p_student_id,course_id:args.p_course_id};enrollments.push(e);return ok([e]);}
 case 'rbac_fmv2_reconcile_payment': {
  if(!auth.permissions.includes('finance.payments.record'))return err('Denied');
  const marker='fixture.server.outcome.'+args.p_request_id;
  const outcome=sessionStorage.getItem(marker);
  if(outcome==='recorded')return ok('recorded');
  sessionStorage.setItem(marker,'sealed');return ok('sealed');
 }
 case 'rbac_record_payment_v3': {
  if('p_cash_box_id' in args)return err('Unexpected client cash box');
  const method=methods.find(x=>x.payment_method_id===args.p_payment_method_id);
  if(!method?.is_active)return err('Inactive method');
  if(!records.has(args.p_request_id)) records.set(args.p_request_id,{payment_id:'p'+(records.size+1),receipt_number:1,box:method.cash_box_id,payload:args});
  sessionStorage.setItem('fixture.server.outcome.'+args.p_request_id,'recorded');
  if(failOnce){failOnce=false;return err('Synthetic lost confirmation');}
  return ok([records.get(args.p_request_id)]);
 }
 case 'rbac_operational_dashboard_metrics': return ok([{total_students:502,active_courses:3}]);
 case 'rbac_fmv2_dashboard_operational': return ok([{course_id:'c1',course_name:'CMA',student_count:502},{course_id:'c2',course_name:'System',student_count:1},{course_id:'c3',course_name:'New fixture course',student_count:0}]);
 case 'rbac_fmv2_dashboard_finance': return ok(['c1','c2','c3'].flatMap((id,i)=>['EGP','USD'].map(currency=>({course_id:id,course_name:['CMA','System','New fixture course'][i],currency,expected:i===0?(currency==='EGP'?50100:200):0,collected:i===0&&currency==='USD'?50:0,remaining:i===0?(currency==='EGP'?50100:150):0,overpaid:0}))));
 case 'rbac_list_payments_v2': return ok([]);
 case 'rbac_list_expenses': case 'rbac_list_transfers': return ok([]);
 default: return err('Unexpected mock RPC: '+name);
 }
}};
