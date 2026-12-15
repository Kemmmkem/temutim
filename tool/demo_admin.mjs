import { readFile, writeFile } from 'node:fs/promises';
import { resolve, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { PROJECT } from './demo_seed.mjs';

export function adminRoleSql(account) {
  if(account.project!==PROJECT || !/^[a-f0-9-]{36}$/i.test(account.id??'') || !/^ttdemo_\d{8}_[a-f0-9]{6}$/.test(account.batch) || account.email!==`${account.batch}.admin@upi.edu`) throw Error('Identitas akun untuk SQL tidak valid.');
  return `BEGIN;
DO $guard$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM auth.users
    WHERE id = '${account.id}'::uuid
      AND email = '${account.email}'
      AND email_confirmed_at IS NOT NULL
      AND raw_app_meta_data->>'temutim_demo_batch' = '${account.batch}'
      AND raw_app_meta_data->>'temutim_demo_admin' = 'true'
      AND raw_app_meta_data->>'simulated' = 'true'
  ) THEN
    RAISE EXCEPTION 'Identitas admin demo tidak cocok; role tidak diubah.';
  END IF;
  INSERT INTO public.app_user_roles (user_id, role)
  VALUES ('${account.id}'::uuid, 'admin')
  ON CONFLICT (user_id) DO UPDATE SET role = EXCLUDED.role;
END;
$guard$;
COMMIT;
SELECT u.email, r.role
FROM public.app_user_roles r JOIN auth.users u ON u.id = r.user_id
WHERE r.user_id = '${account.id}'::uuid;
`;
}

/** Only a newly provisioned, server-marked account can receive the demo admin role. */
export async function provisionAdmin({batch,key,password,manifest=null,save,request=fetch}) {
  if(!/^ttdemo_\d{8}_[a-f0-9]{6}$/.test(batch)) throw Error('Batch demo tidak valid.');
  if(!key || !password || password.length<12) throw Error('Key administratif dan password minimal 12 karakter diperlukan.');
  const email=`${batch}.admin@upi.edu`;
  const name='[DEMO] Admin TemuTim';
  const headers={apikey:key,Authorization:`Bearer ${key}`,'Content-Type':'application/json'};
  if(manifest && (manifest.project!==PROJECT || manifest.email!==email || manifest.batch!==batch)) throw Error('Identitas manifest admin berbeda; berhenti.');
  let account=manifest;
  if(!account){
    // Save intent BEFORE creating the account. An uncertain request is never blindly retried.
    account={project:PROJECT,batch,email,name,state:'creating',id:null};
    await save(account);
    const result=await request(`${PROJECT}/auth/v1/admin/users`,{method:'POST',headers,body:JSON.stringify({email,password,email_confirm:true,user_metadata:{full_name:name},app_metadata:{temutim_demo_batch:batch,temutim_demo_admin:true,simulated:true}})});
    if(!result.ok) throw Error(`Pembuatan admin demo gagal (HTTP ${result.status}). Tidak mengambil alih akun yang sudah ada. Periksa Authentication sebelum mencoba lagi.`);
    const body=await result.json();const user=body.user??body;
    if(!user.id) throw Error('Respons pembuatan belum pasti; periksa Authentication, jangan membuat ulang.');
    account={...account,id:user.id,state:'created'};await save(account);
  }
  if(!account.id) throw Error('Percobaan sebelumnya belum pasti. Periksa Authentication; jangan hapus manifest atau mengambil alih email yang ada.');
  if(!/^[a-f0-9-]{36}$/i.test(account.id)) throw Error('UID manifest tidak valid.');
  const check=await request(`${PROJECT}/auth/v1/admin/users/${account.id}`,{headers});
  if(!check.ok) throw Error(`Akun demo tidak dapat diverifikasi (HTTP ${check.status}).`);
  const details=await check.json();const user=details.user??details;
  if(user.id!==account.id || user.email!==email || !user.email_confirmed_at || user.app_metadata?.temutim_demo_batch!==batch || user.app_metadata?.temutim_demo_admin!==true || user.app_metadata?.simulated!==true) throw Error('Marker/identitas akun tidak sesuai. Hak admin TIDAK diubah.');
  const role=await request(`${PROJECT}/rest/v1/app_user_roles?on_conflict=user_id`,{method:'POST',headers:{...headers,Prefer:'resolution=merge-duplicates,return=representation'},body:JSON.stringify({user_id:account.id,role:'admin'})});
  if(!role.ok) throw Error(`Akun dibuat, tetapi penyimpanan role ditolak (HTTP ${role.status}). Jalankan node tool/demo_admin.mjs sql, lalu jalankan work/temutim-demo/admin-role.sql di SQL Editor Supabase. Jangan buat ulang akun atau mengubah RLS.`);
  const written=await role.json();
  if(!Array.isArray(written)||written.length!==1||written[0].user_id!==account.id||written[0].role!=='admin') throw Error('Hasil penyimpanan role belum terverifikasi.');
  const verified=await request(`${PROJECT}/rest/v1/app_user_roles?user_id=eq.${account.id}&select=user_id,role`,{headers});
  if(!verified.ok) throw Error('Role tersimpan tetapi pemeriksaan ulang gagal. Jalankan kembali untuk verifikasi.');
  const rows=await verified.json();
  if(rows.length!==1||rows[0].user_id!==account.id||rows[0].role!=='admin') throw Error('Role admin belum terbaca pada pemeriksaan ulang.');
  account={...account,state:'verified-admin'};await save(account);
  return account;
}

async function main(){
  const dir=resolve('work/temutim-demo');
  const source=JSON.parse(await readFile(join(dir,'manifest.json'),'utf8'));
  if(source.project!==PROJECT) throw Error('Project manifest tidak cocok.');
  const path=join(dir,'admin-manifest.json');let manifest=null;
  try {manifest=JSON.parse(await readFile(path,'utf8'));} catch(e) {if(e.code!=='ENOENT')throw e;}
  if(process.argv[2]==='sql') {
    if(!manifest||manifest.batch!==source.batch)throw Error('Manifest admin belum tersedia atau batch berbeda.');
    await writeFile(join(dir,'admin-role.sql'),adminRoleSql(manifest));
    console.log('SQL untuk akun admin yang sudah dibuat: work/temutim-demo/admin-role.sql. Belum ada perubahan server.');return;
  }
  const account=await provisionAdmin({batch:source.batch,key:process.env.TEMUTIM_SERVICE_ROLE_KEY,password:process.env.TEMUTIM_DEMO_PASSWORD,manifest,save:async a=>writeFile(path,JSON.stringify(a,null,2))});
  await writeFile(join(dir,'admin-account.md'),`# Admin demo TemuTim\n\nEmail: ${account.email}\nRole server: admin (terverifikasi)\nPassword: yang dimasukkan pada saat pembuatan, tidak disimpan.\n\nAkun ini memiliki hak admin penuh di proyek aktif, bukan akses baca-saja.\n`);
  console.log('Admin demo berhasil dibuat dan role diverifikasi.');
  console.log('Email: '+account.email);
  console.log('Masuk melalui jalur Admin. Password tidak diubah ketika perintah diulang.');
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url))main().catch(e=>{console.error(e.message);process.exitCode=1;});
