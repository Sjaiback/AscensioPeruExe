param([switch]$Restart,[switch]$ResetAdmin,[switch]$Secure,[switch]$Sandbox,[switch]$SkipTests)
$ErrorActionPreference='Stop'
$taskRoot=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskRuntime=Join-Path $taskRoot '.local-runtime\soa'
New-Item -ItemType Directory -Path $taskRuntime -Force | Out-Null
$taskValues=@{}
Get-Content -LiteralPath (Join-Path $taskRoot 'Backend-Ascencio\.env') | ForEach-Object {
 if($_ -match '^([A-Z_]+)=(.*)$'){$taskValues[$matches[1]]=$matches[2].Trim().Trim('"').Trim("'")}
}
if(-not $taskValues.CRM_DATABASE_URL){throw 'Falta CRM_DATABASE_URL en la configuración privada.'}
if(-not $taskValues.SESSION_SECRET -or $taskValues.SESSION_SECRET.Length -lt 32){throw 'Falta SESSION_SECRET (mínimo 32 caracteres) en Backend-Ascencio/.env.'}
$taskTokenPath=Join-Path $taskRuntime 'internal-token.txt'
if(-not(Test-Path -LiteralPath $taskTokenPath)){
 $taskBytes=New-Object byte[] 32
 $taskRng=[Security.Cryptography.RandomNumberGenerator]::Create()
 $taskRng.GetBytes($taskBytes);$taskRng.Dispose()
 [IO.File]::WriteAllText($taskTokenPath,[Convert]::ToBase64String($taskBytes))
}
$taskToken=[IO.File]::ReadAllText($taskTokenPath).Trim()
if($taskToken.Length -lt 32){throw 'Token SOA local inválido.'}
# Credenciales del administrador para el entorno local. Por defecto se usa
# admin/admin para pruebas; -Secure genera y conserva una contraseña fuerte.
$taskAdminPath=Join-Path $taskRuntime 'erp-admin-password.txt'
function New-TaskAdminPassword {
 $taskBytes=New-Object byte[] 12
 $taskRng=[Security.Cryptography.RandomNumberGenerator]::Create()
 $taskRng.GetBytes($taskBytes);$taskRng.Dispose()
 return [Convert]::ToBase64String($taskBytes).TrimEnd('=').Replace('+','-').Replace('/','_')
}
$taskAdminCreated=$false
$taskSandbox=-not $Secure
if($taskSandbox){
 # Modo local por defecto: credencial fija admin/admin. Solo tiene sentido con
 # el servidor atado a 127.0.0.1, como hace este script.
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
  # Al pasar a -Secure se genera una clave fuerte y se reemplaza el hash.
  $taskAdminPassword=New-TaskAdminPassword
  [IO.File]::WriteAllText($taskAdminPath,$taskAdminPassword)
  $ResetAdmin=$true
  $taskAdminCreated=$true
 }
 if($taskAdminPassword.Length -lt 10){throw 'La contraseña local del ERP es inválida. Borra .local-runtime/soa/erp-admin-password.txt y vuelve a iniciar.'}
}
$taskServices=[ordered]@{portal=5100;crm=5101;catalogo=5102;inventario=5103;compras=5104;pedidos=5105;pagos=5106;personal=5107;orquestador=5108}
function Get-TaskListener($taskPort){@(Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue)}
# Un proceso puede desaparecer entre la consulta del puerto y la del proceso
# (Next reinicia sus hijos). Se considera propio si vive en el proyecto o si es
# hijo de un proceso del proyecto.
function Test-TaskProcessOwned($taskProc){
 if(-not $taskProc){return $true}
 if($taskProc.ExecutablePath -and $taskProc.ExecutablePath.StartsWith($taskRoot+'\',[StringComparison]::OrdinalIgnoreCase)){return $true}
 if($taskProc.CommandLine -and $taskProc.CommandLine.Contains($taskRoot+'\')){return $true}
 if($taskProc.ParentProcessId){
  $taskParent=Get-CimInstance Win32_Process -Filter "ProcessId=$($taskProc.ParentProcessId)" -ErrorAction SilentlyContinue
  if($taskParent){
   if($taskParent.ExecutablePath -and $taskParent.ExecutablePath.StartsWith($taskRoot+'\',[StringComparison]::OrdinalIgnoreCase)){return $true}
   if($taskParent.CommandLine -and $taskParent.CommandLine.Contains($taskRoot+'\')){return $true}
  }
 }
 return $false
}
function Assert-TaskOwned($taskPort){
 foreach($taskListener in (Get-TaskListener $taskPort)){
  $taskProc=Get-CimInstance Win32_Process -Filter "ProcessId=$($taskListener.OwningProcess)" -ErrorAction SilentlyContinue
  if(-not(Test-TaskProcessOwned $taskProc)){
   throw "Puerto $taskPort ocupado por un proceso ajeno. No se cerró."
  }
 }
}
# Next deja un proceso padre que relanza al hijo que escucha. Hay que cerrar
# ambos o el puerto 3000 vuelve a ocuparse al instante.
function Stop-TaskFrontend {
 foreach($taskPass in 1..2){
  foreach($taskProc in (Get-CimInstance Win32_Process -Filter "Name='node.exe'" -ErrorAction SilentlyContinue)){
   if(-not($taskProc.CommandLine -and $taskProc.CommandLine.Contains((Join-Path $taskRoot 'Frontend\node_modules\next')))){continue}
   Stop-Process -Id $taskProc.ProcessId -ErrorAction SilentlyContinue
  }
  Start-Sleep -Milliseconds 300
 }
}
function Wait-TaskURL($taskUrl,$taskHeaders=@{},$taskTimeoutSeconds=40){
 $taskDeadline=[DateTime]::UtcNow.AddSeconds($taskTimeoutSeconds)
 do{
  try{$taskResponse=Invoke-WebRequest -Uri $taskUrl -Headers $taskHeaders -UseBasicParsing -TimeoutSec 4;if($taskResponse.StatusCode -eq 200){return}}catch{}
  Start-Sleep -Milliseconds 400
 }while([DateTime]::UtcNow -lt $taskDeadline)
 throw "No respondió $taskUrl. Revisa .local-runtime/soa."
}
# En Windows el puerto tarda en liberarse tras Stop-Process. Si se arranca el
# reemplazo demasiado pronto, el nuevo proceso muere por "address in use" y el
# health check termina respondiendo por el proceso viejo.
function Wait-TaskPortFree($taskPort,$taskTimeoutSeconds=10){
 $taskDeadline=[DateTime]::UtcNow.AddSeconds($taskTimeoutSeconds)
 while((Get-TaskListener $taskPort).Count -and [DateTime]::UtcNow -lt $taskDeadline){Start-Sleep -Milliseconds 200}
 if((Get-TaskListener $taskPort).Count){throw "El puerto $taskPort no se liberó. Revisa qué proceso lo está usando."}
}
foreach($taskPort in @($taskServices.Values)+@(5000,3000)){Assert-TaskOwned $taskPort}
if((Get-TaskListener 5000).Count -and -not $Restart){
 try{
  $taskExisting=Invoke-RestMethod 'http://127.0.0.1:5000/soa/services' -TimeoutSec 3
  if($taskExisting.architecture -like 'SOA*'){Wait-TaskURL 'http://127.0.0.1:5000/soa/health';Write-Output 'SOA ya está activa. Usa -Restart para recompilar.';return}
 }catch{}
}
$taskGo=(Get-Command go -ErrorAction Stop).Source
$taskBinary=Join-Path $taskRuntime ('erp-soa-'+[DateTime]::UtcNow.ToString('yyyyMMddHHmmssfff')+'.exe')
Push-Location (Join-Path $taskRoot 'Backend-Trazabilidad')
try{if(-not $SkipTests){& $taskGo test ./...;if($LASTEXITCODE -ne 0){throw 'Pruebas ERP fallaron'}};& $taskGo build -o $taskBinary .;if($LASTEXITCODE -ne 0){throw 'Compilación SOA falló'}}finally{Pop-Location}
if($Restart){
 foreach($taskPort in $taskServices.Values){foreach($taskListener in (Get-TaskListener $taskPort)){Stop-Process -Id $taskListener.OwningProcess}}
 foreach($taskPort in $taskServices.Values){Wait-TaskPortFree $taskPort}
}elseif(@($taskServices.Values | Where-Object {(Get-TaskListener $_).Count}).Count){throw 'Hay servicios SOA parciales; usa -Restart para reemplazar solo los procesos de este proyecto.'}
$taskKeys=@('DATABASE_URL','PORT','ERP_BIND_HOST','SOA_SERVICE','SOA_INTERNAL_TOKEN','SOA_ESB_URL','ELECTRONICA_PUBLISH_URL','ELECTRONICA_PUBLISH_TOKEN','BACKEND_INTERNAL_URL','NEXT_PUBLIC_BACKEND_URL','SESSION_SECRET','ERP_ADMIN_USER','ERP_ADMIN_PASSWORD','ERP_RESET_ADMIN','ERP_ALLOW_WEAK_LOCAL_PASSWORD','PIPER_BIN','PIPER_MODEL','EDGE_TTS_BIN','EDGE_TTS_VOICE','GEMINI_API_KEY','GEMINI_MODEL','DNIRUC_TOKEN','DNIRUC_BASE')
$taskPrevious=@{};foreach($taskKey in $taskKeys){$taskPrevious[$taskKey]=[Environment]::GetEnvironmentVariable($taskKey)}
$taskStarted=@()
function Start-TaskProcess($taskName,$taskFile,$taskDir,$taskArgs=@()){
 $taskOptions=@{FilePath=$taskFile;WorkingDirectory=$taskDir;WindowStyle='Hidden';PassThru=$true;RedirectStandardOutput=(Join-Path $taskRuntime "$taskName-out.log");RedirectStandardError=(Join-Path $taskRuntime "$taskName-error.log")}
 if($taskArgs.Count){$taskOptions.ArgumentList=$taskArgs}
 $taskProc=Start-Process @taskOptions
 Write-Host "$taskName iniciado (PID $($taskProc.Id))."
 return $taskProc
}
try{
 # Commerce stays on its own database. Its existing SQL integration is explicitly transitional.
 if($Restart){
  foreach($taskListener in (Get-TaskListener 8080)){
   Assert-TaskOwned 8080
   Stop-Process -Id $taskListener.OwningProcess
  }
  Wait-TaskPortFree 8080
 }
 if(-not(Get-TaskListener 8080).Count){
  $taskCommerce=Join-Path $taskRuntime 'commerce.exe'
  Push-Location (Join-Path $taskRoot 'Backend-Ascencio')
  try{& $taskGo build -o $taskCommerce ./cmd/api;if($LASTEXITCODE -ne 0){throw 'No compiló comercio'}}finally{Pop-Location}
  $env:PORT='8080'
  $taskStarted+=Start-TaskProcess 'comercio' $taskCommerce (Join-Path $taskRoot 'Backend-Ascencio') @('-env',(Join-Path $taskRoot 'Backend-Ascencio\.env'))
 }
 Wait-TaskURL 'http://127.0.0.1:8080/api/v1/products'
 $env:DATABASE_URL=$taskValues.CRM_DATABASE_URL
 $env:ERP_BIND_HOST='127.0.0.1';$env:SOA_INTERNAL_TOKEN=$taskToken
 $env:SOA_ESB_URL='http://127.0.0.1:5000'
 $env:ELECTRONICA_PUBLISH_URL='http://127.0.0.1:5000/api/v1/admin/products'
 $env:ELECTRONICA_PUBLISH_TOKEN=$taskValues.PUBLISH_TOKEN
 $env:SESSION_SECRET=$taskValues.SESSION_SECRET
 $env:ERP_ADMIN_USER='admin';$env:ERP_ADMIN_PASSWORD=$taskAdminPassword
 if($ResetAdmin){$env:ERP_RESET_ADMIN='true'}else{$env:ERP_RESET_ADMIN=$null}
 if($taskSandbox){$env:ERP_ALLOW_WEAK_LOCAL_PASSWORD='true'}else{$env:ERP_ALLOW_WEAK_LOCAL_PASSWORD=$null}
 $env:PIPER_BIN=Join-Path $env:APPDATA 'Python\Python312\Scripts\piper.exe'
 $env:PIPER_MODEL=Join-Path $taskRoot '.local-runtime\piper\es_MX-ald-medium.onnx'
 $env:EDGE_TTS_BIN=Join-Path $env:APPDATA 'Python\Python312\Scripts\edge-tts.exe'
 $env:EDGE_TTS_VOICE='es-MX-JorgeNeural'
 $env:GEMINI_API_KEY=$taskValues.GEMINI_API_KEY
 $env:GEMINI_MODEL='gemini-3.5-flash-lite'
 foreach($taskName in $taskServices.Keys){
  $env:SOA_SERVICE=$taskName;$env:PORT=[string]$taskServices[$taskName]
  $env:DNIRUC_TOKEN=$null;$env:DNIRUC_BASE=$null
  if($taskName -eq 'compras'){$env:DNIRUC_TOKEN=$taskValues.DNIRUC_TOKEN;$env:DNIRUC_BASE=$taskValues.DNIRUC_BASE}
  $taskStarted+=Start-TaskProcess $taskName $taskBinary (Join-Path $taskRoot 'Backend-Trazabilidad')
  Wait-TaskURL "http://127.0.0.1:$($taskServices[$taskName])/internal/health" @{'X-SOA-Token'=$taskToken}
 }
 # Replace the monolithic ERP listener only after all domain processes are healthy.
 foreach($taskListener in (Get-TaskListener 5000)){Assert-TaskOwned 5000;Stop-Process -Id $taskListener.OwningProcess}
 Wait-TaskPortFree 5000
 $env:SOA_SERVICE='esb';$env:PORT='5000';$env:DATABASE_URL=$null
 $taskStarted+=Start-TaskProcess 'esb' $taskBinary (Join-Path $taskRoot 'Backend-Trazabilidad')
 Wait-TaskURL 'http://127.0.0.1:5000/soa/health'
 # A previously running Next server may still target commerce directly.
 # Restart this project's frontend so its rewrites always use the ESB.
 foreach($taskListener in (Get-TaskListener 3000)){Assert-TaskOwned 3000}
 Stop-TaskFrontend
 Wait-TaskPortFree 3000
 $env:BACKEND_INTERNAL_URL='http://127.0.0.1:5000';$env:NEXT_PUBLIC_BACKEND_URL='http://localhost:5000'
 # The storefront only needs the bus address, never backend database/M2M secrets.
 $env:DATABASE_URL=$null;$env:SOA_INTERNAL_TOKEN=$null;$env:SOA_SERVICE=$null
 $env:ELECTRONICA_PUBLISH_TOKEN=$null;$env:ELECTRONICA_PUBLISH_URL=$null
 $env:SESSION_SECRET=$null;$env:ERP_ADMIN_USER=$null;$env:ERP_ADMIN_PASSWORD=$null
 if(-not(Get-TaskListener 3000).Count){
  $taskNode=(Get-Command node -ErrorAction Stop).Source
  $taskStarted+=Start-TaskProcess 'frontend' $taskNode (Join-Path $taskRoot 'Frontend') @((Join-Path $taskRoot 'Frontend\node_modules\next\dist\bin\next'),'dev','--webpack','--hostname','127.0.0.1','--port','3000')
 }
 Wait-TaskURL 'http://127.0.0.1:3000/es' @{} 180
 foreach($taskProc in $taskStarted){if($taskProc.HasExited){throw 'Un servicio terminó durante el arranque. Revisa .local-runtime/soa.'}}
}catch{
 Write-Warning 'Arranque SOA incompleto. Se conservan los procesos iniciados para diagnóstico; no se modificaron datos de negocio.'
 throw
}finally{foreach($taskKey in $taskKeys){[Environment]::SetEnvironmentVariable($taskKey,$taskPrevious[$taskKey])}}
Write-Output 'SOA local: ERP/ESB http://localhost:5000 · Web http://localhost:3000/es'
Write-Output 'Estado http://localhost:5000/soa/health · Contratos http://localhost:5000/soa/openapi.json'
if($taskSandbox){
 Write-Output 'ERP acceso: usuario admin · contraseña admin (modo local; usa -Secure para una clave fuerte)'
}elseif($taskAdminCreated -or $ResetAdmin){
 Write-Output "ERP acceso: usuario admin · contraseña $taskAdminPassword (guardada en .local-runtime\soa\erp-admin-password.txt)"
}else{
 Write-Output 'ERP acceso: usuario admin · contraseña en .local-runtime\soa\erp-admin-password.txt (o la que hayas definido en el ERP)'
}
Write-Output 'Separación por procesos; base ERP compartida temporalmente. El ESB no tiene conexión de base de datos.'
