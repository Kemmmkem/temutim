const {test, before, beforeEach, after} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, getDoc, setDoc, updateDoc, collection, getDocs, query, where, writeBatch, runTransaction, Timestamp, serverTimestamp} = require('firebase/firestore');
let env;
const projectId = 'demo-temutim-invitations';
const date = (s) => Timestamp.fromDate(new Date(s));
const start = date('2098-01-01T00:00:00Z'), end = date('2098-02-01T00:00:00Z');
const activityPath = 'lecturerAccounts/lecturer/activities/activity';
const activity = {schemaVersion:3,type:'scientific',title:'Kajian',description:'Penelitian',studentCount:1,roles:[{title:'Penulis',quantity:1,skillIds:['penulisan']}],startDate:start,endDate:end,hoursPerWeek:4,workMode:'Daring',revision:1,createdAt:date('2026-01-01'),updatedAt:date('2026-01-01')};
const directory = (name='Mahasiswa') => ({schemaVersion:1,fullName:name,programStudyId:'pgsd',skillIds:['penulisan'],experience:'Menulis',active:true,activityTypes:['scientific'],startDate:start,endDate:end,hoursPerWeek:8,workModes:['Daring']});
const auth = (uid) => env.authenticatedContext(uid,{email:`${uid}@upi.edu`,email_verified:true}).firestore();
const invite = (studentUid='student', extra={}) => ({schemaVersion:1,lecturerUid:'lecturer',studentUid,lecturerName:'Dosen',studentName:'Mahasiswa',activityId:'activity',activityRevision:1,roleIndex:0,message:'Mari bergabung',activitySnapshot:activity,status:'pending',createdAt:serverTimestamp(),updatedAt:serverTimestamp(),...extra});
before(async()=>{ env=await initializeTestEnvironment({projectId,firestore:{host:'127.0.0.1',port:8187,rules:readFileSync('firestore.rules','utf8')}}); });
beforeEach(async()=>{await env.clearFirestore(); await env.withSecurityRulesDisabled(async ctx=>{const db=ctx.firestore(); for(const uid of ['student','other']) {await setDoc(doc(db,'users',uid),{fullName:'Mahasiswa',programStudyId:'pgsd'});await setDoc(doc(db,'studentDirectory',uid),directory());} await setDoc(doc(db,'lecturerAccounts/lecturer'),{schemaVersion:1,role:'dosen',fullName:'Dosen',nip:'198001012005011001',email:'lecturer@upi.edu',createdAt:date('2026-01-01')});await setDoc(doc(db,activityPath),activity); }); });
after(async()=>{if(env)await env.cleanup();});
const canonical=(studentUid='student')=>[ 'lecturer', 'activity', studentUid ].map(s=>s.length+':'+s).join('');
async function send(db,id,studentUid='student',extra={}) {id=canonical(studentUid);const batch=writeBatch(db);batch.set(doc(db,'lecturerInvitations',id),invite(studentUid,extra));batch.set(doc(db,`${activityPath}/invitationKeys/${studentUid}`),{invitationId:id});return batch.commit();}
async function accept(db,id,studentUid='student',position=0,partial=false,extra=false) {
  id=canonical(studentUid); return runTransaction(db,async tx=>{
    const row=await tx.get(doc(db,'lecturerInvitations',id));
    const roster=await tx.get(doc(db,`${activityPath}/roster/state`));
    const slot=await tx.get(doc(db,`${activityPath}/slots/0-${position}`));
    const member=await tx.get(doc(db,`${activityPath}/members/${studentUid}`));
    if(row.data().status!=='pending'||slot.exists()||member.exists()) throw Error('full or already decided');
    tx.update(row.ref,{status:'accepted',updatedAt:serverTimestamp()});
    if(!partial){const m={invitationId:id,studentUid,studentName:'Mahasiswa',roleIndex:0,position,joinedAt:serverTimestamp()};tx.set(doc(db,`${activityPath}/members/${studentUid}`),m);tx.set(slot.ref,m);tx.set(roster.ref,{acceptedCount:(roster.data()?.acceptedCount??0)+1,activityRevision:1,lastInvitationId:id});if(extra)tx.set(doc(db,`${activityPath}/slots/0-1`),{...m,position:1});}
  });
}
test('directory requires consent query and contains no private profile fields',async()=>{
  await assertSucceeds(getDocs(query(collection(auth('lecturer'),'studentDirectory'),where('active','==',true))));
  await assertFails(getDocs(collection(auth('student'),'studentDirectory')));
  await assertFails(getDoc(doc(auth('lecturer'),'users/student')));
  await assertFails(setDoc(doc(auth('student'),'studentDirectory/student'),{...directory(),nim:'1234567'}));
  await assertFails(setDoc(doc(auth('lecturer'),'studentDirectory/lecturer'),directory()));
  await assertSucceeds(updateDoc(doc(auth('student'),'studentDirectory/student'),{active:false}));
  await assertFails(send(auth('lecturer'),'invite'));
});
test('lecturer cannot create a student profile and change role through direct Firestore writes',async()=>{
  const profile={schemaVersion:1,fullName:'Dosen',nim:'1234567',programStudyId:'pgsd',skillIds:['penulisan'],interestIds:['karya-ilmiah'],experience:'',portfolio:null,createdAt:serverTimestamp(),updatedAt:serverTimestamp()};
  await assertFails(setDoc(doc(auth('lecturer'),'users/lecturer'),profile));
  await assertSucceeds(setDoc(doc(auth('fresh'),'users/fresh'),{...profile,fullName:'Mahasiswa'}));
});
test('current profile schema accepts expanded taxonomy and optional certificate',async()=>{
  const profile={schemaVersion:1,fullName:'Mahasiswa',nim:'2303727',programStudyId:'bisnis-digital',skillIds:['frontend'],interestIds:['business-plan'],experience:'',certificate:null,portfolio:null,createdAt:serverTimestamp(),updatedAt:serverTimestamp()};
  await assertSucceeds(setDoc(doc(auth('current-profile'),'users/current-profile'),profile));
  await assertFails(setDoc(doc(auth('invalid-profile'),'users/invalid-profile'),{...profile,nim:'2303728',skillIds:['skill-tidak-resmi']}));
});
test('only genuine lecturer and matching opted-in candidate can send',async()=>{
  await assertFails(send(auth('student'),'fake','other'));
  await assertFails(send(auth('lecturer'),'fake','student',{lecturerName:'Other'}));
  await assertFails(send(auth('lecturer'),'fake','student',{activitySnapshot:{...activity,title:'Tampered'}}));
  await assertSucceeds(send(auth('lecturer'),'invite'));
  await assertFails(send(auth('lecturer'),'duplicate'));
  await assertSucceeds(getDoc(doc(auth('student'),'lecturerInvitations/'+canonical())));
  await assertFails(getDoc(doc(auth('other'),'lecturerInvitations/'+canonical())));
  await assertFails(getDocs(collection(auth('student'),'lecturerInvitations')));
  await assertSucceeds(getDocs(query(collection(auth('student'),'lecturerInvitations'),where('studentUid','==','student'))));
});
test('rejection is terminal and no standalone membership or partial acceptance can be forged',async()=>{
  await send(auth('lecturer'),'invite');
  await assertFails(accept(auth('student'),'invite','student',0,true));
  await assertFails(setDoc(doc(auth('student'),`${activityPath}/members/student`),{invitationId:canonical(),studentUid:'student',studentName:'Mahasiswa',roleIndex:0,position:0,joinedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(auth('lecturer'),'lecturerInvitations/'+canonical()),{status:'accepted',updatedAt:serverTimestamp()}));
  await assertSucceeds(updateDoc(doc(auth('student'),'lecturerInvitations/'+canonical()),{status:'rejected',updatedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(auth('student'),'lecturerInvitations/'+canonical()),{status:'accepted',updatedAt:serverTimestamp()}));
});
test('acceptance atomically fills one bounded position and locks activity edits',async()=>{
  await send(auth('lecturer'),'invite');
  await assertFails(accept(auth('student'),'invite','student',1));
  await assertSucceeds(accept(auth('student'),'invite'));
  const snapshot=await getDoc(doc(auth('student'),'lecturerInvitations/'+canonical()));assert.equal(snapshot.data().status,'accepted');
  await assertFails(updateDoc(doc(auth('lecturer'),activityPath),{title:'New',revision:2,updatedAt:serverTimestamp()}));
});
test('activity revision change blocks stale acceptance',async()=>{
  await send(auth('lecturer'),'invite');
  await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),activityPath),{revision:2}));
  await assertFails(accept(auth('student'),'invite'));
});
test('one accepted invitation cannot forge an additional occupied slot',async()=>{
  await send(auth('lecturer'),'invite');
  await assertFails(accept(auth('student'),'invite','student',0,false,true));
});
test('valid unfilled activity edits and creates still work with full existing rules',async()=>{
  await assertSucceeds(updateDoc(doc(auth('lecturer'),activityPath),{title:'Revised',revision:2,updatedAt:serverTimestamp()}));
  await assertSucceeds(setDoc(doc(auth('lecturer'),'lecturerAccounts/lecturer/activities/new'),{...activity,createdAt:serverTimestamp(),updatedAt:serverTimestamp()}));
});
test('two concurrent students accepting the last position cannot both succeed',async()=>{
  await send(auth('lecturer'),'one'); await send(auth('lecturer'),'two','other');
  const results=await Promise.allSettled([accept(auth('student'),'one'),accept(auth('other'),'two','other')]);
  assert.equal(results.filter(r=>r.status==='fulfilled').length,1);
  await env.withSecurityRulesDisabled(async ctx=>{const rows=await getDocs(collection(ctx.firestore(),`${activityPath}/members`));assert.equal(rows.size,1);const roster=await getDoc(doc(ctx.firestore(),`${activityPath}/roster/state`));assert.equal(roster.data().acceptedCount,1);});
});
