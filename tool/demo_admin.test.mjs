import test from 'node:test';
import assert from 'node:assert/strict';
import {provisionAdmin,adminRoleSql} from './demo_admin.mjs';
const batch='ttdemo_20261212_84e06e',id='99000000-0000-4000-8000-000000000001';
const user={id,email:`${batch}.admin@upi.edu`,email_confirmed_at:'2026-12-12T00:00:00Z',app_metadata:{temutim_demo_batch:batch,temutim_demo_admin:true,simulated:true}};
const reply=(body,status=200)=>({ok:status<300,status,json:async()=>body});
const defaults={batch,key:'fake-test-key',password:'test-password-123456'};
test('creates only one marked user and verifies exact role without persisting secrets',async()=>{
 const saved=[],calls=[];const responses=[reply(user),reply(user),reply([{user_id:id,role:'admin'}]),reply([{user_id:id,role:'admin'}])];
 const result=await provisionAdmin({...defaults,save:async m=>saved.push(structuredClone(m)),request:async(url,args)=>{calls.push({url,args});return responses.shift();}});
 assert.equal(result.state,'verified-admin');assert.equal(calls.length,4);assert.equal(JSON.parse(calls[2].args.body).user_id,id);
 assert.ok(saved.every(m=>!JSON.stringify(m).includes(defaults.password)&&!JSON.stringify(m).includes(defaults.key)));
});
test('refuses existing email conflict without updating any role',async()=>{
 let count=0;await assert.rejects(provisionAdmin({...defaults,save:async()=>{},request:async()=>{count++;return reply({},422);}}),/Tidak mengambil alih/);assert.equal(count,1);
});
test('refuses marker mismatch before privilege change',async()=>{
 let count=0;const manifest={project:'https://cbuhcfezsheyixdlzffn.supabase.co',batch,email:user.email,id,state:'created'};
 await assert.rejects(provisionAdmin({...defaults,manifest,save:async()=>{},request:async()=>{count++;return reply({...user,app_metadata:{}});}}),/Hak admin TIDAK diubah/);assert.equal(count,1);
});
test('uncertain previous creation cannot be retried or adopted',async()=>{
 await assert.rejects(provisionAdmin({...defaults,manifest:{project:'https://cbuhcfezsheyixdlzffn.supabase.co',batch,email:user.email,id:null,state:'creating'},save:async()=>{},request:async()=>{throw Error('must not call server');}}),/sebelumnya belum pasti/);
});
test('SQL fallback targets only the exact confirmed marked admin and keeps security policies',()=>{
 const s=adminRoleSql({project:'https://cbuhcfezsheyixdlzffn.supabase.co',batch,id,email:user.email});
 assert.match(s,/email_confirmed_at IS NOT NULL/);assert.match(s,/temutim_demo_admin/);assert.match(s,/temutim_demo_batch/);
 assert.match(s,new RegExp(id));assert.doesNotMatch(s,/ALTER TABLE|GRANT|DROP POLICY|INSERT INTO auth/i);
 assert.throws(()=>adminRoleSql({project:'https://cbuhcfezsheyixdlzffn.supabase.co',batch,id,email:'original-admin@upi.edu'}));
});
