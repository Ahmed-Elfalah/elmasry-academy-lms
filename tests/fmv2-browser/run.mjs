import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {mkdir} from 'node:fs/promises';
const base='http://127.0.0.1:4178/tests/fmv2-browser/';
const browser=await chromium.launch({headless:true});
await mkdir('fmv2-screenshots',{recursive:true});
let passed=0;
async function scenario(name,query,fn,viewport={width:1440,height:900}){
 const page=await browser.newPage({viewport});
 const external=[], errors=[];
 page.on('pageerror',e=>errors.push(e.message));
 await page.route('**/*',route=>{if(route.request().url().startsWith('http://127.0.0.1:4178/'))return route.continue();external.push(route.request().url());return route.abort();});
 try{
  await page.goto(base+'?'+query);
  await fn(page);
  assert.deepEqual(errors,[],'browser exceptions');
  assert.deepEqual(external,[],'external calls attempted');
  await page.screenshot({path:'fmv2-screenshots/'+name+'.png',fullPage:true});
  passed++; console.log('PASS '+name);
 }catch(e){await page.screenshot({path:'fmv2-screenshots/FAIL-'+name+'.png',fullPage:true}).catch(()=>{});throw e;}
 finally{await page.close();}
}
const wait=async(p,selector)=>p.locator(selector).first().waitFor({state:'attached'});
const rpcCalls=(p,name)=>p.evaluate(n=>window.__fmv2.calls.filter(c=>c.name===n),name);
try{
 await scenario('dashboard-owner','view=dashboard',async p=>{
  await p.getByRole('heading',{name:'New fixture course',exact:true}).waitFor();
  const c=p.locator('article').filter({has:p.getByRole('heading',{name:'CMA',exact:true})});
  assert.match(await c.innerText(),/502/);assert.match(await c.innerText(),/50,100 EGP/);
  assert.match(await c.innerText(),/150 USD/);assert.match(await c.innerText(),/25%/);
  assert.equal(await p.locator('article').count(),3);
  assert.match(await c.innerText(),/Total amount/);
  assert.match(await c.innerText(),/Paid/);
  assert.match(await c.innerText(),/Remaining/);
  assert.equal((await rpcCalls(p,'rbac_list_enrollments_v2')).length,0);
 });
 await scenario('dashboard-operational','view=dashboard&role=operational',async p=>{
  await p.getByRole('heading',{name:'CMA',exact:true}).waitFor();
  assert.equal(await p.getByRole('progressbar').count(),0);
  assert.equal((await rpcCalls(p,'rbac_fmv2_dashboard_finance')).length,0);
  assert.match(await p.locator('article').first().innerText(),/502/);
 });
 await scenario('dashboard-finance-only','view=dashboard&role=finance',async p=>{
  await p.getByRole('heading',{name:'CMA',exact:true}).waitFor();
  assert.equal((await rpcCalls(p,'rbac_fmv2_dashboard_operational')).length,0);
  assert.equal(await p.getByText('Registered students',{exact:true}).count(),0);
  assert.equal(await p.getByRole('progressbar').count(),6);
 });
 await scenario('dashboard-mobile-rtl','view=dashboard&lang=ar',async p=>{
  await p.getByRole('heading',{name:'CMA',exact:true}).waitFor();
  assert.equal(await p.locator('html').getAttribute('dir'),'rtl');
  assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),true,'horizontal page overflow');
 },{width:390,height:844});
 await scenario('payment-searchable-student-course','view=payment&lang=en',async p=>{
  const d=p.getByRole('dialog');
  const student=d.getByRole('combobox',{name:'Student name'});
  const course=d.getByRole('combobox',{name:'Course name'});
  await student.waitFor();
  assert.equal(await student.innerText(),'Fixture student');
  await course.click();
  assert.equal(await d.getByRole('option',{name:/CMA/}).count(),1);
  assert.equal(await d.getByRole('option',{name:/System/}).count(),1);
  const courseSearch=d.getByRole('searchbox',{name:'Search course name...'});
  const courseList=d.getByRole('listbox',{name:'Course name'});
  await courseSearch.fill('System');
  assert.equal(await courseList.getByRole('option').count(),1);
  await d.getByRole('option',{name:/System/}).click();
  assert.match(await course.innerText(),/System/);
  await student.click();
  await d.getByRole('searchbox',{name:'Search student name...'}).fill('Second');
  await d.getByRole('option',{name:'Second fixture student',exact:true}).click();
  assert.equal(await student.innerText(),'Second fixture student');
  assert.equal(await course.innerText(),'-- Choose a course --');
  await course.click();
  const secondCourseList=d.getByRole('listbox',{name:'Course name'});
  assert.equal(await secondCourseList.getByRole('option',{name:/CMA/}).count(),1);
  assert.equal(await secondCourseList.getByRole('option',{name:/System/}).count(),0);
  await secondCourseList.getByRole('option',{name:/CMA/}).click();
  assert.match(await course.innerText(),/CMA/);
  await course.click();
  await d.getByRole('searchbox',{name:'Search course name...'}).fill('not-a-course');
  await d.getByText('No matching results.',{exact:true}).waitFor();
  await d.getByRole('searchbox',{name:'Search course name...'}).press('Escape');
  assert.match(await course.innerText(),/CMA/);
  assert.equal(await d.locator('select').count(),1,'only the payment method remains a native select');
 });
 await scenario('payment-search-pagination','view=payment&many=1',async p=>{
  const d=p.getByRole('dialog');
  const student=d.getByRole('combobox',{name:'Student name'});
  const course=d.getByRole('combobox',{name:'Course name'});
  await student.click();
  await d.getByRole('searchbox',{name:'Search student name...'}).fill('Beyond Page');
  await d.getByRole('option',{name:'Beyond Page Student',exact:true}).click();
  await course.click();
  await d.getByRole('searchbox',{name:'Search course name...'}).fill('System');
  await d.getByRole('option',{name:/System/}).click();
  assert.match(await course.innerText(),/System/);
  const calls=await rpcCalls(p,'rbac_list_enrollments_v2');
  assert.deepEqual(calls.map(call=>call.args.p_offset),[0,500]);
 });
 await scenario('payment-searchable-mobile-rtl','view=payment&lang=ar',async p=>{
  const d=p.getByRole('dialog');
  assert.equal(await p.locator('html').getAttribute('dir'),'rtl');
  const student=d.getByRole('combobox',{name:'اسم الطالب'});
  const course=d.getByRole('combobox',{name:'اسم الدورة التدريبية'});
  await student.click();
  await d.getByRole('searchbox',{name:'ابحث عن اسم الطالب...'}).fill('Second');
  await d.getByRole('option',{name:'Second fixture student',exact:true}).click();
  assert.equal(await course.innerText(),'-- اختر اسم الدورة التدريبية --');
  await course.click();
  const courseList=d.getByRole('listbox',{name:'اسم الدورة التدريبية'});
  await d.getByRole('searchbox',{name:'ابحث عن اسم الدورة التدريبية...'}).fill('CMA');
  await courseList.getByRole('option',{name:/CMA/}).click();
  assert.match(await course.innerText(),/CMA/);
  assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),true,'payment modal horizontal overflow');
 },{width:390,height:844});
 await scenario('cashbox-and-method','view=boxes',async p=>{
  await p.getByRole('heading',{name:'Fixture wallet',exact:true}).waitFor();
  await p.locator('button[title="Edit cash box"]').first().click();
  let d=p.getByRole('dialog');await d.locator('input').nth(0).fill('Renamed fixture');await d.locator('button[type=submit]').click();
  await p.getByRole('heading',{name:'Renamed fixture',exact:true}).waitFor();
  await p.getByRole('button',{name:'Add payment method',exact:true}).click();
  d=p.getByRole('dialog');await d.locator('input').first().fill('New fixture method');await d.locator('select').selectOption('b2');await d.locator('button[type=submit]').click();
  await p.getByRole('heading',{name:'New fixture method',exact:true}).waitFor();
  const card=p.locator('article').filter({has:p.getByRole('heading',{name:'New fixture method',exact:true})});
  assert.match(await card.innerText(),/Yahya fixture/);
  await card.locator('button').click();d=p.getByRole('dialog');await d.locator('input[type=checkbox]').uncheck();await d.locator('button[type=submit]').click();
  await p.waitForFunction(()=>window.__fmv2.methods.some(m=>m.name==='New fixture method'&&!m.is_active));
  await p.getByRole('button',{name:'payment',exact:true}).click();
  await wait(p,'select option[value="m2"]');
  assert.equal(await p.locator('select option[value="m3"]').count(),0);
 });
 await scenario('cashbox-reader','view=boxes&role=reader',async p=>{
  await p.getByRole('heading',{name:'Masry fixture',exact:true}).waitFor();
  assert.equal(await p.locator('button[title="Edit cash box"]').count(),0);
  assert.equal(await p.getByRole('button',{name:'Add payment method',exact:true}).count(),0);
  assert.equal((await rpcCalls(p,'rbac_fmv2_manage_methods_list')).length,0);
 });
 await scenario('payment-retry','view=payment&fail=1',async p=>{
  await wait(p,'select option[value="m2"]');
  const d=p.getByRole('dialog');await d.locator('select').last().selectOption('m2');
  assert.equal(await d.locator('input[readonly]').inputValue(),'Yahya fixture');
  await d.locator('input[type=number]').fill('100');await d.locator('button[type=submit]').click();
  await p.getByText(/Synthetic lost confirmation/).waitFor();
  await d.locator('button[type=submit]').click();
  await p.waitForFunction(()=>document.querySelector('[data-testid=saved]')?.textContent==='1');
  const calls=await rpcCalls(p,'rbac_record_payment_v3');assert.equal(calls.length,2);
  assert.equal(calls[0].args.p_request_id,calls[1].args.p_request_id);
  assert.equal('p_cash_box_id' in calls[0].args,false);
  assert.equal(await p.evaluate(()=>window.__fmv2.records.size),1);
 });
 await scenario('quick-enrollment-recovery','view=quick&fail=1',async p=>{
  const d=p.getByRole('dialog');await d.locator('input[type=checkbox]').check();
  await wait(p,'select option[value="m2"]');
  await d.locator('select').last().selectOption('m2');await d.locator('input[type=number]').last().fill('50');
  await d.locator('button[type=submit]').click();
  await p.getByRole('button',{name:'Retry payment',exact:true}).waitFor();
  await p.getByRole('button',{name:'Retry payment',exact:true}).click();
  await p.waitForFunction(()=>document.querySelector('[data-testid=saved]')?.textContent==='1');
  assert.equal((await rpcCalls(p,'rbac_enroll_student_v2')).length,1);
  const calls=await rpcCalls(p,'rbac_record_payment_v3');assert.equal(calls.length,2);assert.equal(calls[0].args.p_request_id,calls[1].args.p_request_id);
  assert.equal(await p.evaluate(()=>window.__fmv2.records.size),1);
 });
 await scenario('receipt-custom-name','view=receipt&lang=ar',async p=>{
  await p.getByText('أورانج كاش المصري',{exact:true}).waitFor();
  assert.equal(await p.getByText('أورانج نقدًا المصري',{exact:true}).count(),0);
 });
 await scenario('safe-removal-ui','view=boxes',async p=>{
  await p.getByRole('heading',{name:'Fixture wallet',exact:true}).waitFor();
  assert.equal(await p.locator('button[title="Permanently delete cash box"]').count(),1);
  await p.locator('button[title="Permanently delete cash box"]').click();
  await p.getByRole('dialog').getByRole('button',{name:'Delete permanently',exact:true}).click();
  await p.getByRole('heading',{name:'Archived fixture',exact:true}).waitFor({state:'detached'});
  const card=p.locator('article').filter({has:p.getByRole('heading',{name:'Fixture wallet',exact:true})});
  await card.getByRole('button',{name:'Edit',exact:true}).click();
  await p.getByRole('dialog').locator('input[type=checkbox]').uncheck();
  await p.getByRole('dialog').locator('button[type=submit]').click();
  await card.getByRole('button',{name:'Delete permanently',exact:true}).click();
  await p.getByRole('dialog').getByRole('button',{name:'Delete permanently',exact:true}).click();
  await p.getByRole('heading',{name:'Fixture wallet',exact:true}).waitFor({state:'detached'});
  assert.equal((await rpcCalls(p,'rbac_fmv2_delete_cash_box')).length,1);
  assert.equal((await rpcCalls(p,'rbac_fmv2_delete_method')).length,1);
 });
 await scenario('payment-reload-recovery','view=payment&fail=1',async p=>{
  await wait(p,'select option[value="m2"]');
  const d=p.getByRole('dialog');await d.locator('select').last().selectOption('m2');
  await d.locator('input[type=number]').fill('100');await d.locator('button[type=submit]').click();
  await p.getByText(/Synthetic lost confirmation/).waitFor();
  const token=await p.evaluate(()=>sessionStorage.getItem('fmv2.pending-payment.v1'));
  assert.match(token,/^[0-9a-f-]{36}$/i);
  await p.reload();
  await p.getByRole('heading',{name:'Review previous payment request'}).waitFor();
  await p.getByRole('button',{name:'Check and seal unrecorded request'}).click();
  await p.getByText('Previous payment is already recorded. Do not record it again.',{exact:true}).waitFor();
  assert.equal((await rpcCalls(p,'rbac_record_payment_v3')).length,0);
  assert.equal(await p.evaluate(()=>sessionStorage.getItem('fmv2.pending-payment.v1')),null);
  await p.getByRole('button',{name:'Reviewed',exact:true}).click();
 });
 await scenario('quick-reload-seal','view=quick',async p=>{
  await p.evaluate(()=>sessionStorage.setItem('fmv2.pending-payment.v1',crypto.randomUUID()));
  await p.reload();
  await p.getByRole('heading',{name:'Review previous payment request'}).waitFor();
  await p.getByRole('button',{name:'Check and seal unrecorded request'}).click();
  await p.getByText(/Previous payment was not recorded and its request is sealed/).waitFor();
  assert.equal((await rpcCalls(p,'rbac_record_payment_v3')).length,0);
  assert.equal((await rpcCalls(p,'rbac_enroll_student_v2')).length,0);
  assert.equal(await p.evaluate(()=>sessionStorage.getItem('fmv2.pending-payment.v1')),null);
  await p.getByRole('button',{name:'Reviewed',exact:true}).click();
 });
 console.log('FMV2 BROWSER PASS '+passed+'/15');
}finally{await browser.close();}
