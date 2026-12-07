param([switch]$Restart,[switch]$Monolith,[switch]$ResetAdmin,[switch]$Secure,[switch]$Sandbox,[switch]$SkipTests)
if(-not $Monolith){
	& (Join-Path $PSScriptRoot 'start-soa.ps1') -Restart:$Restart -ResetAdmin:$ResetAdmin -Secure:$Secure -Sandbox:$Sandbox -SkipTests:$SkipTests
 return
}
$ErrorActionPreference='Stop'
$taskRoot=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskEnv=Join-Path $taskRoot 'Backend-Ascencio\.env'
if(-not (Test-Path -LiteralPath $taskEnv)){throw 'Configura Backend-Ascencio/.env (archivo privado).'}
$taskValues=@{}
Get-Content -LiteralPath $taskEnv | ForEach-Object {
 if($_ -match '^([A-Z_]+)=(.*)$'){$taskValues[$matches[1]]=$matches[2].Trim().Trim('"').Trim("'")}
}
if(-not $taskValues.CRM_DATABASE_URL){throw 'Falta CRM_DATABASE_URL para conectar web y ERP.'}
if(-not $taskValues.SESSION_SECRET -or $taskValues.SESSION_SECRET.Length -lt 32){throw 'Falta SESSION_SECRET (mínimo 32 caracteres) en Backend-Ascencio/.env.'}
$taskGo=(Get-Command go -ErrorAction Stop).Source
$taskNodeCommand=Get-Command node -ErrorAction SilentlyContinue
$taskNode=if($taskNodeCommand){$taskNodeCommand.Source}else{Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe'}
if(-not(Test-Path -LiteralPath $taskNode)){throw 'Instala Node.js para iniciar el frontend.'}
$taskRuntime=Join-Path $taskRoot '.local-runtime'
New-Item -ItemType Directory -Path $taskRuntime -Force | Out-Null
$taskAdminDir=Join-Path $taskRuntime 'soa'
New-Item -ItemType Directory -Path $taskAdminDir -Force | Out-Null
$taskAdminPath=Join-Path $taskAdminDir 'erp-admin-password.txt'
function New-TaskAdminPassword {
 $taskBytes=New-Object byte[] 12
 $taskRng=[Security.Cryptography.RandomNumberGenerator]::Create()
 $taskRng.GetBytes($taskBytes);$taskRng.Dispose()
 return [Convert]::ToBase64String($taskBytes).TrimEnd('=').Replace('+','-').Replace('/','_')
}
$taskAdminCreated=$false
$taskSandbox=-not $Secure
if($taskSandbox){
 [IO.File]::WriteAllText($taskAdminPath,'admin')
 $taskAdminPassword='admin'
 $ResetAdmin=$true
 $taskAdminCreated=$true
}else{
 if(-not(Test-Path -LiteralPath $taskAdminPath)){
  [IO.File]::WriteAllText($taskAdminPath,(New-TaskAdminPassword))
  $taskAdminCreated=$true
 }
 $taskAdminPassword=[IO.File]::ReadAllText($taskAdminPath).Trim()
 if($taskAdminPassword -eq 'admin'){
  $taskAdminPassword=New-TaskAdminPassword
  [IO.File]::WriteAllText($taskAdminPath,$taskAdminPassword)
  $ResetAdmin=$true
  $taskAdminCreated=$true
 }
 if($taskAdminPassword.Length -lt 10){throw 'La contraseña local del ERP es inválida. Borra .local-runtime/soa/erp-admin-password.txt y vuelve a iniciar.'}
}
if($Restart){
 foreach($taskPort in @(3000,5000,8080)){
  $taskListeners=Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue
  foreach($taskListener in $taskListeners){
   $taskProcess=Get-CimInstance Win32_Process -Filter "ProcessId=$($taskListener.OwningProcess)"
   $taskOwned=($taskProcess.ExecutablePath -and $taskProcess.ExecutablePath.StartsWith($taskRoot+'\',[StringComparison]::OrdinalIgnoreCase)) -or ($taskProcess.CommandLine -and $taskProcess.CommandLine.Contains($taskRoot+'\'))
   if(-not $taskOwned){throw "El puerto $taskPort pertenece a otro programa. No se cerró."}
   Stop-Process -Id $taskListener.OwningProcess -ErrorAction Stop
  }
  $taskDeadline=[DateTime]::UtcNow.AddSeconds(10)
  while((Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue) -and [DateTime]::UtcNow -lt $taskDeadline){Start-Sleep -Milliseconds 200}
  if(Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue){throw "El puerto $taskPort no se liberó. Revisa qué proceso lo está usando."}
 }
}
function Start-LocalService($taskName,$taskPort,$taskDir,$taskFile,$taskArgs){
 if(Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue){Write-Output "$taskName ya escucha en $taskPort";return}
 $taskLaunch=@{FilePath=$taskFile;WorkingDirectory=$taskDir;WindowStyle='Hidden';RedirectStandardOutput=(Join-Path $taskRuntime "$taskName-out.log");RedirectStandardError=(Join-Path $taskRuntime "$taskName-error.log");PassThru=$true}
 if($taskArgs.Count){$taskLaunch.ArgumentList=$taskArgs}
 $taskProcess=Start-Process @taskLaunch
 Write-Output "$taskName iniciado (PID $($taskProcess.Id), puerto $taskPort)."
}
$taskPrevious=@{}
foreach($taskKey in @('PORT','DATABASE_URL','ERP_BIND_HOST','ELECTRONICA_PUBLISH_URL','ELECTRONICA_PUBLISH_TOKEN','SESSION_SECRET','ERP_ADMIN_USER','ERP_ADMIN_PASSWORD','ERP_RESET_ADMIN','ERP_ALLOW_WEAK_LOCAL_PASSWORD')){$taskPrevious[$taskKey]=[Environment]::GetEnvironmentVariable($taskKey)}
try{
 Push-Location (Join-Path $taskRoot 'Backend-Ascencio')
 try{if(-not(Get-NetTCPConnection -State Listen -LocalPort 8080 -ErrorAction SilentlyContinue)){& $taskGo build -o (Join-Path $taskRuntime 'ecommerce.exe') ./cmd/api;if($LASTEXITCODE -ne 0){throw 'No se pudo compilar la API.'}}}finally{Pop-Location}
 $env:PORT='8080'
 Start-LocalService 'ecommerce' 8080 (Join-Path $taskRoot 'Backend-Ascencio') (Join-Path $taskRuntime 'ecommerce.exe') @('-env',$taskEnv)
 Push-Location (Join-Path $taskRoot 'Backend-Trazabilidad')
 try{if(-not(Get-NetTCPConnection -State Listen -LocalPort 5000 -ErrorAction SilentlyContinue)){& $taskGo build -o (Join-Path $taskRuntime 'erp.exe') .;if($LASTEXITCODE -ne 0){throw 'No se pudo compilar el ERP.'}}}finally{Pop-Location}
 $env:DATABASE_URL=$taskValues.CRM_DATABASE_URL;$env:PORT='5000';$env:ERP_BIND_HOST='127.0.0.1';$env:ELECTRONICA_PUBLISH_URL='http://127.0.0.1:8080/api/v1/admin/products';$env:ELECTRONICA_PUBLISH_TOKEN=$taskValues.PUBLISH_TOKEN
 $env:SESSION_SECRET=$taskValues.SESSION_SECRET
 $env:ERP_ADMIN_USER='admin';$env:ERP_ADMIN_PASSWORD=$taskAdminPassword
 if($ResetAdmin){$env:ERP_RESET_ADMIN='true'}else{$env:ERP_RESET_ADMIN=$null}
 if($taskSandbox){$env:ERP_ALLOW_WEAK_LOCAL_PASSWORD='true'}else{$env:ERP_ALLOW_WEAK_LOCAL_PASSWORD=$null}
 Start-LocalService 'erp' 5000 (Join-Path $taskRoot 'Backend-Trazabilidad') (Join-Path $taskRuntime 'erp.exe') @()
 $env:PORT='3000'
 Start-LocalService 'frontend' 3000 (Join-Path $taskRoot 'Frontend') $taskNode @((Join-Path $taskRoot 'Frontend\node_modules\next\dist\bin\next'),'dev','--webpack','--hostname','127.0.0.1','--port','3000')
}finally{foreach($taskKey in $taskPrevious.Keys){[Environment]::SetEnvironmentVariable($taskKey,$taskPrevious[$taskKey])}}
foreach($taskURL in @('http://127.0.0.1:8080/api/v1/products','http://127.0.0.1:5000/','http://127.0.0.1:3000/es')){
 $taskDeadline=[DateTime]::UtcNow.AddSeconds(30)
 $taskReady=$false
 do{
  try{$taskResponse=Invoke-WebRequest -Uri $taskURL -UseBasicParsing -TimeoutSec 2;if($taskResponse.StatusCode -eq 200){$taskReady=$true;break}}catch{}
  Start-Sleep -Milliseconds 500
 }while([DateTime]::UtcNow -lt $taskDeadline)
 if(-not $taskReady){throw "No respondió $taskURL. Revisa los registros de .local-runtime."}
 Write-Output "Verificado: $taskURL"
}
Write-Output 'Web http://localhost:3000/es · ERP http://localhost:5000 · API http://localhost:8080'
if($taskSandbox){
 Write-Output 'ERP acceso: usuario admin · contraseña admin (modo local; usa -Secure para una clave fuerte)'
}elseif($taskAdminCreated -or $ResetAdmin){
 Write-Output "ERP acceso: usuario admin · contraseña $taskAdminPassword"
}else{
 Write-Output 'ERP acceso: usuario admin · contraseña en .local-runtime\soa\erp-admin-password.txt (o la que hayas definido en el ERP)'
}
Write-Output 'Son servidores locales, no instaladores. Los binarios temporales solo permiten a Windows ejecutar Go.'
