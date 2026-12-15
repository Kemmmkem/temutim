param([ValidateSet('plan','provision','admin')][string]$Mode='plan')
$ErrorActionPreference='Stop'
if($Mode -eq 'plan'){node (Join-Path $PSScriptRoot 'demo_seed.mjs') plan;exit $LASTEXITCODE}
if($Mode -eq 'admin'){
 Write-Host 'Target: proyek TemuTim aktif. Membuat SATU admin demo dengan hak admin penuh.'
}else{
 Write-Host 'Target: proyek Supabase TemuTim cbuhcfezsheyixdlzffn. Membuat 23 akun SIMULASI baru.'
}
Write-Host 'Key hanya digunakan lokal dan tidak disimpan. Jangan kirim key ke chat.'
$demoKey=Read-Host 'Masukkan service-role/secret key proyek yang sekarang' -AsSecureString
$demoPassword=Read-Host 'Tentukan password demo minimal 12 karakter' -AsSecureString
$keyPointer=[IntPtr]::Zero;$passwordPointer=[IntPtr]::Zero
try{
 $keyPointer=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($demoKey)
 $passwordPointer=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($demoPassword)
 $env:TEMUTIM_SERVICE_ROLE_KEY=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($keyPointer)
 $env:TEMUTIM_DEMO_PASSWORD=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
 if($Mode -eq 'admin'){
  node (Join-Path $PSScriptRoot 'demo_admin.mjs')
 }else{
  node (Join-Path $PSScriptRoot 'demo_seed.mjs') provision
 }
 $demoExit=$LASTEXITCODE
}finally{
 Remove-Item Env:TEMUTIM_SERVICE_ROLE_KEY -ErrorAction SilentlyContinue
 Remove-Item Env:TEMUTIM_DEMO_PASSWORD -ErrorAction SilentlyContinue
 if($keyPointer -ne [IntPtr]::Zero){[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($keyPointer)}
 if($passwordPointer -ne [IntPtr]::Zero){[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)}
}
exit $demoExit
