import test from 'node:test';
import assert from 'node:assert/strict';
import {makePlan,buildData,buildSql,cleanupSql} from './demo_seed.mjs';
const plan=makePlan(new Date('2026-12-12T12:00:00Z'),'ttdemo_20261212_abcdef');
plan.accounts.forEach((a,i)=>a.id=`99000000-0000-4000-8000-${String(i+1).padStart(12,'0')}`);
const d=buildData(plan);
test('all synthetic accounts and rows are marked; catalogs and counts match',()=>{
 assert.equal(plan.accounts.length,23);assert.equal(d.profiles.length,20);assert.equal(d.activities.length,12);
 assert.equal(d.comps.length,15);assert.equal(d.readiness.filter(x=>x.active).length,16);
 assert.ok(plan.accounts.every(a=>a.name.startsWith('[DEMO]')&&a.email.startsWith(plan.batch)));
 assert.equal(new Set(d.profiles.map(x=>x.nim)).size,20);
 assert.ok(d.profiles.every(p=>/^\d{5,20}$/.test(p.nim)&&p.skill_ids.length<=6&&p.interest_ids.length<=4));
});
test('accepted invitations alone create memberships with correct foreign keys and capacity',()=>{
 for(const m of d.teamMembers){const i=d.teamInv.find(x=>x.id===m.invitation_id);assert.equal(i.status,'accepted');assert.equal(m.user_id,i.recipient_user_id);}
 for(const m of d.memberships){const i=d.faculty.find(x=>x.id===m.invitation_id);assert.equal(i.status,'accepted');assert.equal(m.student_user_id,i.student_user_id);}
 assert.equal(d.teamMembers.length,6);assert.equal(d.memberships.length,12);
 for(const a of d.activities)assert.ok(d.memberships.filter(m=>m.activity_id===a.id).length<=a.student_count);
 for(const n of d.needs)assert.ok(d.teamMembers.filter(m=>m.team_need_id===n.id).length<=n.additional_members);
});
test('monthly history and 30/90-day competition windows contain different synthetic samples',()=>{
 assert.equal(new Set(d.activities.map(a=>a.created_at.slice(0,7))).size,6);
 const now=+new Date(plan.createdAt),within=days=>d.comps.filter(c=>now-new Date(c.created_at)<=days*86400000).length;
 assert.equal(within(30),6);assert.equal(within(90),9);
});
test('SQL keeps transaction guards; does not insert Auth rows or alter policies',()=>{
 const s=buildSql(plan,d);assert.match(s,/BEGIN;/);assert.match(s,/COMMIT;/);assert.match(s,/temutim_demo_batch/);
 assert.doesNotMatch(s,/INSERT INTO auth\.|ALTER TABLE|DROP POLICY|DELETE FROM/i);
 assert.match(cleanupSql(plan,d),/Ada pengguna asli berinteraksi/);
 assert.doesNotMatch(cleanupSql(plan,d),/DELETE FROM auth/i);
});
test('snapshot JSON dates and role allocation satisfy application contract',()=>{
 for(const i of d.faculty){const a=i.activity_snapshot;assert.equal(a.schemaVersion,3);assert.match(a.startDate,/^\d{4}-\d{2}-\d{2}$/);assert.equal(a.roles.reduce((sum,r)=>sum+r.quantity,0),a.studentCount);assert.ok(a.createdAt<=a.updatedAt);}
 assert.ok(plan.accounts.filter(a=>a.role==='lecturer').every((_,i)=>/^\d{18}$/.test('9999'+plan.createdAt.slice(0,10).replaceAll('-','')+String(i+1).padStart(6,'0'))));
});
