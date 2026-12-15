/** TemuTim demo: plan offline, provision Auth via Admin API, generate transactional SQL.
 * No dependency, no key/password is saved. Never modifies an existing Auth user.
 */
import { randomUUID } from 'node:crypto';
import { mkdir, readFile, writeFile, access } from 'node:fs/promises';
import { resolve, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const PROJECT = 'https://cbuhcfezsheyixdlzffn.supabase.co';
const OUTPUT = resolve('work/temutim-demo');
const PROGRAMS = ['bisnis-digital','kewirausahaan','desain-produk-industri','pgsd','pgpaud'];
const SKILLS = [['analisis-bisnis','pitching','keuangan'],['pemasaran','copywriting','negosiasi'],['desain-ui-ux','desain-grafis','prototyping'],['riset','penulisan','analisis-data'],['pemrograman','frontend','basis-data']];
const INTERESTS = [['business-case','business-plan'],['business-plan','pkm'],['desain-ui-ux','inovasi-teknologi'],['karya-ilmiah','esai'],['hackathon','data-science']];
const NAMES = ['Aruna','Bagas','Citra','Damar','Elin','Faras','Gita','Hanan','Intan','Jovan','Kirana','Lintang','Mira','Nara','Olin','Pandu','Raisa','Satria','Tara','Wira'];
const DAY = 86400000;
const date = d => new Date(d).toISOString().slice(0,10);
const sql = x => x === null ? 'NULL' : typeof x === 'number' ? String(x) : typeof x === 'boolean' ? String(x) : `'${String(x).replaceAll("'","''")}'`;
const arr = a => 'ARRAY[' + a.map(sql).join(',') + ']::text[]';
const json = x => sql(JSON.stringify(x))+'::jsonb';
const uuid = () => randomUUID();

export function makePlan(now = new Date(), batch = 'ttdemo_'+date(now).replaceAll('-','')+'_'+randomUUID().slice(0,6)) {
  const base = new Date(now); base.setUTCHours(12,0,0,0);
  return { version:1, project:PROJECT, batch, simulated:true, createdAt:base.toISOString(),
    accounts:[...NAMES.map((name,i)=>({index:i,role:'student',name:`[DEMO] ${name}`,email:`${batch}.m${i+1}@upi.edu`,id:null})),
      ...['Nirmala','Pradipta','Sekar'].map((name,i)=>({index:20+i,role:'lecturer',name:`[DEMO] Dosen ${name}`,email:`${batch}.d${i+1}@upi.edu`,id:null}))]
  };
}

export function buildData(plan) {
  if(plan.accounts.length!==23 || plan.accounts.some(a=>!a.id)) throw Error('Manifest wajib berisi 23 UID akun demo.');
  if(new Set(plan.accounts.map(a=>a.id)).size!==23) throw Error('UID akun tidak unik.');
  const now=new Date(plan.createdAt), ago=n=>new Date(+now-n*DAY).toISOString(), future=n=>date(+now+n*DAY);
  const students=plan.accounts.filter(a=>a.role==='student');
  const lecturers=plan.accounts.filter(a=>a.role==='lecturer');
  const profiles=students.map((u,i)=>({user_id:u.id,full_name:u.name,nim:'990'+date(now).replaceAll('-','')+String(i+1).padStart(3,'0')+plan.batch.slice(-6).split('').map(c=>parseInt(c,16)%10).join(''),program_study_id:PROGRAMS[i%5],skill_ids:SKILLS[i%5],interest_ids:INTERESTS[i%5],experience:'DATA SIMULASI DEMO. Pengalaman proyek dan lomba contoh, bukan riwayat mahasiswa nyata.',created_at:ago(15+i*4),updated_at:ago(0)}));
  const readiness=profiles.map((p,i)=>({user_id:p.user_id,full_name:p.full_name,program_study_id:p.program_study_id,skill_ids:p.skill_ids,experience:p.experience,active:i<16,activity_types:i%3===0?['scientific','community']:[i%2?'scientific':'community'],start_date:date(+now-180*DAY),end_date:future(365),hours_per_week:12,work_modes:['Daring','Luring','Hybrid']}));
  const categories=['Bisnis','Teknologi','Karya ilmiah'];
  const comps=Array.from({length:15},(_,i)=>({id:`${plan.batch}_lomba_${i+1}`,schema_version:1,title:`[DEMO] ${['Business Case','Hackathon','Karya Ilmiah'][i%3]} ${i+1}`,organizer:'Penyelenggara Simulasi TemuTim',category:categories[i%3],level:i%2?'Nasional':'Kampus',description:'DATA SIMULASI untuk video demo TemuTim. Bukan pengumuman lomba nyata.',registration_url:'https://example.com/temutim-demo',registration_deadline:i<6?new Date(+now+(i+2)*DAY).toISOString():ago(5+i),event_start:i<6?new Date(+now+(i+20)*DAY).toISOString():ago(i+1),event_end:i<6?new Date(+now+(i+21)*DAY).toISOString():ago(i),status:i<6?'published':['draft','scheduled','ended','archived'][i%4],target_audience:['student'],created_at:ago([2,7,12,19,25,28,35,50,70,100,130,160,200,250,300][i]),updated_at:ago(0),publication_at:new Date(+now+DAY).toISOString(),published_at:i<6?ago(1):null}));
  const activities=Array.from({length:12},(_,i)=>{
    const created=new Date(Date.UTC(now.getUTCFullYear(),now.getUTCMonth()-Math.floor(i/2),5+i%2,12));
    return {id:`${plan.batch}_kegiatan_${i+1}`,lecturer_user_id:lecturers[i%3].id,schema_version:3,type:i%2?'community':'scientific',title:`[DEMO] ${i%2?'Pendampingan Literasi Digital':'Riset Kolaborasi Kampus'} ${i+1}`,description:'DATA SIMULASI: kebutuhan mahasiswa untuk demonstrasi kegiatan dosen.',student_count:3,roles:[{title:'Riset dan dokumentasi',quantity:3,skillIds:['riset','penulisan']}],start_date:future(14+i),end_date:future(45+i),hours_per_week:4,work_mode:'Daring',revision:1,created_at:created.toISOString(),updated_at:ago(0)};
  });
  const faculty=[],memberships=[];
  for(let i=0;i<activities.length;i++){
    const a=activities[i], lecturer=lecturers[i%3];
    for(let k=0;k<3;k++){
      const student=students[(i*3+k)%20],status=['accepted','pending','rejected'][k];
      const id=[lecturer.id,a.id,student.id].map(v=>`${v.length}:${v}`).join('');
      const snapshot={schemaVersion:3,type:a.type,title:a.title,description:a.description,studentCount:3,roles:a.roles,startDate:a.start_date,endDate:a.end_date,hoursPerWeek:4,workMode:'Daring',revision:1,createdAt:a.created_at,updatedAt:a.updated_at};
      faculty.push({id,lecturer_user_id:lecturer.id,student_user_id:student.id,lecturer_name:lecturer.name,student_name:student.name,activity_id:a.id,activity_revision:1,role_index:0,message:'[DEMO] Undangan simulasi; bukan undangan kegiatan nyata.',activity_snapshot:snapshot,status,created_at:ago(3),updated_at:ago(1)});
      if(status==='accepted') memberships.push({activity_id:a.id,student_user_id:student.id,invitation_id:id,student_name:student.name,role_index:0,position:0,joined_at:ago(1)});
    }
  }
  const needs=Array.from({length:6},(_,i)=>({id:uuid(),user_id:students[i].id,competition_id:comps[i].id,competition_category:categories[i%3],name:`[DEMO] Tim Kolaborasi ${i+1}`,creator_role:'Riset dan koordinasi',additional_members:3,needed_skills:['Riset','Pitching','Analisis data'],member_skills:{'Anggota 1':['Riset'],'Anggota 2':['Pitching'],'Anggota 3':['Analisis data']},revision:1,created_at:ago(7),updated_at:ago(0)}));
  const teamInv=[],teamMembers=[];
  for(let i=0;i<6;i++) for(let k=0;k<3;k++){
    const recipient=profiles[(i+6+k)%20],need=needs[i],status=['accepted','pending','rejected'][k],id=uuid();
    teamInv.push({id,team_need_id:need.id,sender_user_id:need.user_id,recipient_user_id:recipient.user_id,sender_name:students[i].name,recipient_name:recipient.full_name,recipient_program_study_id:recipient.program_study_id,team_name:need.name,competition_name:comps[i].title,needed_role:'Anggota tim',needed_skills:need.needed_skills,status,created_at:ago(4),updated_at:ago(status==='pending'?4:2),decided_at:status==='pending'?null:ago(2)});
    if(status==='accepted')teamMembers.push({team_need_id:need.id,user_id:recipient.user_id,invitation_id:id,full_name:recipient.full_name,program_study_id:recipient.program_study_id,joined_at:ago(2)});
  }
  return {profiles,readiness,comps,activities,faculty,memberships,needs,teamInv,teamMembers};
}

function insert(table,rows,jsonFields=[],arrayFields=[]) {
  if(!rows.length)return '';
  const columns=Object.keys(rows[0]);
  return `INSERT INTO public.${table} (${columns.join(',')}) VALUES\n`+rows.map(row=>'('+columns.map(k=>jsonFields.includes(k)?json(row[k]):arrayFields.includes(k)?arr(row[k]):sql(row[k])).join(',')+')').join(',\n')+';\n';
}

export function buildSql(plan,data=buildData(plan)) {
  const uids=plan.accounts.map(a=>a.id), batch=sql(plan.batch);
  let s=`-- DATA SIMULASI TEMUTIM. Batch ${plan.batch}.\n-- Tidak mengubah akun asli, RLS, constraint, atau fungsi aplikasi.\nBEGIN;\n`;
  s+=`DO $guard$ BEGIN\n IF (SELECT count(*) FROM auth.users WHERE id = ANY(${arr(uids)}::uuid[]) AND raw_app_meta_data->>'temutim_demo_batch' = ${batch}) <> 23 THEN RAISE EXCEPTION 'UID/marker akun demo tidak cocok'; END IF;\n IF EXISTS (SELECT 1 FROM public.student_profiles WHERE user_id = ANY(${arr(uids)}::uuid[])) OR EXISTS (SELECT 1 FROM public.lecturer_profiles WHERE user_id = ANY(${arr(uids)}::uuid[])) THEN RAISE EXCEPTION 'Batch sudah diisi: jangan jalankan seed dua kali'; END IF;\n IF NOT EXISTS (SELECT 1 FROM public.app_user_roles WHERE role='admin') THEN RAISE EXCEPTION 'Admin proyek belum tersedia'; END IF;\nEND $guard$;\n`;
  s+=`UPDATE public.app_user_roles SET role='lecturer' WHERE user_id = ANY(${arr(plan.accounts.filter(a=>a.role==='lecturer').map(a=>a.id))}::uuid[]);\n`;
  s+=insert('lecturer_profiles',plan.accounts.filter(a=>a.role==='lecturer').map((a,i)=>({user_id:a.id,full_name:a.name,nip:'9999'+plan.createdAt.slice(0,10).replaceAll('-','')+String(i+1).padStart(6,'0')})));
  s+=insert('student_profiles',data.profiles,[],['skill_ids','interest_ids']);
  s+=insert('student_readiness',data.readiness,[],['skill_ids','activity_types','work_modes']);
  // Admin is referenced only as the creator/editor of clearly marked synthetic competitions.
  const cr=data.comps.map(c=>({...c,creator_uid:'__ADMIN__',last_editor_uid:'__ADMIN__'}));
  s+=insert('competitions',cr,[],['target_audience']).replaceAll("'__ADMIN__'","(SELECT user_id FROM public.app_user_roles WHERE role='admin' ORDER BY user_id LIMIT 1)");
  s+=insert('team_needs',data.needs,['member_skills'],['needed_skills']);
  s+=insert('lecturer_activities',data.activities,['roles']);
  s+=insert('faculty_invitations',data.faculty,['activity_snapshot']);
  s+=insert('activity_memberships',data.memberships);
  s+=insert('team_invitations',data.teamInv,[],['needed_skills']);
  s+=insert('team_members',data.teamMembers);
  s+=`DO $check$ BEGIN\n IF (SELECT count(*) FROM public.student_profiles WHERE user_id=ANY(${arr(uids)}::uuid[])) <> 20 THEN RAISE EXCEPTION 'Jumlah profil demo salah'; END IF;\n IF EXISTS (SELECT 1 FROM public.team_members m JOIN public.team_invitations i ON i.id=m.invitation_id WHERE m.team_need_id=ANY(${arr(data.needs.map(x=>x.id))}::uuid[]) AND i.status<>'accepted') THEN RAISE EXCEPTION 'Membership tidak konsisten'; END IF;\nEND $check$;\nCOMMIT;\n`;
  s+=`SELECT 'DATA SIMULASI - ${plan.batch}' AS batch,\n (SELECT count(*) FROM public.student_profiles WHERE user_id=ANY(${arr(uids)}::uuid[])) AS profiles_demo,\n (SELECT count(*) FROM public.lecturer_activities WHERE id=ANY(${arr(data.activities.map(a=>a.id))})) AS activities_demo;\n`;
  return s;
}

export function cleanupSql(plan,data){
  const ids=arr(plan.accounts.map(a=>a.id))+'::uuid[]',needs=arr(data.needs.map(n=>n.id))+'::uuid[]',acts=arr(data.activities.map(a=>a.id)),comps=arr(data.comps.map(c=>c.id));
  return `-- REVIEW SEBELUM RUN. Menghapus HANYA data publik batch ${plan.batch}; akun Auth dipertahankan.\nBEGIN;\nDO $guard$ BEGIN\n IF (SELECT count(*) FROM auth.users WHERE id=ANY(${ids}) AND raw_app_meta_data->>'temutim_demo_batch'=${sql(plan.batch)})<>23 THEN RAISE EXCEPTION 'Marker akun demo berubah: cleanup dibatalkan'; END IF;\n IF EXISTS(SELECT 1 FROM public.team_needs WHERE competition_id=ANY(${comps}) AND NOT (user_id=ANY(${ids}))) OR EXISTS(SELECT 1 FROM public.team_invitations WHERE team_need_id=ANY(${needs}) AND (NOT(sender_user_id=ANY(${ids})) OR NOT(recipient_user_id=ANY(${ids})))) OR EXISTS(SELECT 1 FROM public.faculty_invitations WHERE activity_id=ANY(${acts}) AND NOT(student_user_id=ANY(${ids}))) THEN RAISE EXCEPTION 'Ada pengguna asli berinteraksi: cleanup otomatis ditolak'; END IF;\nEND $guard$;\nDELETE FROM public.team_members WHERE team_need_id=ANY(${needs});\nDELETE FROM public.team_invitations WHERE team_need_id=ANY(${needs});\nDELETE FROM public.team_needs WHERE id=ANY(${needs});\nDELETE FROM public.activity_memberships WHERE activity_id=ANY(${acts});\nDELETE FROM public.faculty_invitations WHERE activity_id=ANY(${acts});\nDELETE FROM public.lecturer_activities WHERE id=ANY(${acts});\nDELETE FROM public.competitions WHERE id=ANY(${comps});\nDELETE FROM public.student_readiness WHERE user_id=ANY(${ids});\nDELETE FROM public.student_profiles WHERE user_id=ANY(${ids});\n-- Jangan hapus akun Auth lewat SQL. Gunakan Authentication setelah review terpisah.\nCOMMIT;\n`;
}

async function saveOutputs(plan){
  const data=buildData(plan);await writeFile(join(OUTPUT,'seed.sql'),buildSql(plan,data));await writeFile(join(OUTPUT,'cleanup.sql'),cleanupSql(plan,data));
  await writeFile(join(OUTPUT,'expected-demo.json'),JSON.stringify({batch:plan.batch,simulated:true,profiles:20,lecturers:3,activeReadiness:16,competitions:15,lecturerActivities:12,requestedLecturerPositions:36,filledLecturerPositions:12,teamNeeds:6,teamMembers:6,invitations:{accepted:18,pending:18,rejected:18},note:'Delta batch saja. Dashboard proyek = data asli + simulasi; bukan hasil operasional nyata.'},null,2));
  await writeFile(join(OUTPUT,'accounts.md'),'# Akun demo '+plan.batch+'\n\nPassword tidak disimpan. Gunakan password yang dimasukkan saat provisioning.\n\n'+plan.accounts.map(a=>`- ${a.role}: ${a.name} — ${a.email}`).join('\n'));
}

async function main(){
  const command=process.argv[2]??'plan';await mkdir(OUTPUT,{recursive:true});
  if(command==='plan'){
    const p=makePlan();await writeFile(join(OUTPUT,'plan.json'),JSON.stringify(p,null,2));
    console.log('Rencana: 20 mahasiswa, 3 dosen, 15 lomba, 12 kegiatan, 54 undangan. Belum ada penulisan server.');return;
  }
  if(command!=='provision')throw Error('Gunakan plan atau provision.');
  const key=process.env.TEMUTIM_SERVICE_ROLE_KEY,password=process.env.TEMUTIM_DEMO_PASSWORD;
  if(!key||!password||password.length<12)throw Error('Isi key admin lokal dan password demo minimal 12 karakter melalui tool/demo_seed.ps1.');
  const manifestPath=join(OUTPUT,'manifest.json');let p;
  try{await access(manifestPath);p=JSON.parse(await readFile(manifestPath,'utf8'));}catch{p=JSON.parse(await readFile(join(OUTPUT,'plan.json'),'utf8'));await writeFile(manifestPath,JSON.stringify(p,null,2));}
  if(p.project!==PROJECT||!/^ttdemo_[0-9]{8}_[a-f0-9]{6}$/.test(p.batch))throw Error('Project/batch tidak cocok.');
  for(const account of p.accounts){
    if(account.id)continue;
    const response=await fetch(PROJECT+'/auth/v1/admin/users',{method:'POST',headers:{apikey:key,Authorization:'Bearer '+key,'Content-Type':'application/json'},body:JSON.stringify({email:account.email,password,email_confirm:true,user_metadata:{full_name:account.name},app_metadata:{temutim_demo_batch:p.batch,simulated:true}})});
    const body=await response.json();if(!response.ok)throw Error(`Pembuatan ${account.name} gagal (HTTP ${response.status}); berhenti tanpa mengubah akun yang sudah ada. Periksa dashboard Auth. Jangan hapus manifest untuk mencoba ulang.`);
    const user=body.user??body;if(!user.id)throw Error('Respons Auth tidak memuat UID; hentikan dan periksa dashboard.');
    account.id=user.id;await writeFile(manifestPath,JSON.stringify(p,null,2));console.log('Dibuat: '+account.name);
  }
  await saveOutputs(p);console.log('Akun Auth dibuat tanpa email keluar. Jalankan work/temutim-demo/seed.sql di SQL Editor proyek ini. Data publik BELUM dipasang oleh skrip Node.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){main().catch(e=>{console.error(e.message);process.exitCode=1;});}
