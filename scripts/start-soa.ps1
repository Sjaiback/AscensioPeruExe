param([switch]$Restart)
$ErrorActionPreference='Stop'
$taskRoot=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskRuntime=Join-Path $taskRoot '.local-runtime\soa'
New-Item -ItemType Directory -Path $taskRuntime -Force | Out-Null
$taskValues=@{}
Get-Content -LiteralPath (Join-Path $taskRoot 'Backend-Ascencio\.env') | ForEach-Object {
 if($_ -match '^([A-Z_]+)=(.*)$'){$taskValues[$matches[1]]=$matches[2].Trim().Trim('"').Trim("'")}
}
if(-not $taskValues.CRM_DATABASE_URL){throw 'Falta CRM_DATABASE_URL en la configuración privada.'}
$taskTokenPath=Join-Path $taskRuntime 'internal-token.txt'
if(-not(Test-Path -LiteralPath $taskTokenPath)){
 $taskBytes=New-Object byte[] 32
 [Security.Cryptography.RandomNumberGenerator]::Fill($taskBytes)
 [IO.File]::WriteAllText($taskTokenPath,[Convert]::ToBase64String($taskBytes))
}
$taskToken=[IO.File]::ReadAllText($taskTokenPath).Trim()
if($taskToken.Length -lt 32){throw 'Token SOA local inválido.'}
$taskServices=[ordered]@{portal=5100;crm=5101;catalogo=5102;inventario=5103;compras=5104;pedidos=5105;pagos=5106;personal=5107}
function Get-TaskListener($taskPort){@(Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue)}
function Assert-TaskOwned($taskPort){
 foreach($taskListener in (Get-TaskListener $taskPort)){
  $taskProc=Get-CimInstance Win32_Process -Filter "ProcessId=$($taskListener.OwningProcess)"
  $taskOwned=($taskProc.ExecutablePath -and $taskProc.ExecutablePath.StartsWith($taskRoot+'\',[StringComparison]::OrdinalIgnoreCase)) -or ($taskProc.CommandLine -and $taskProc.CommandLine.Contains($taskRoot+'\Frontend\node_modules\next\'))
  if(-not $taskOwned){
   throw "Puerto $taskPort ocupado por un proceso ajeno. No se cerró."
  }
 }
}
function Wait-TaskURL($taskUrl,$taskHeaders=@{}){
 $taskDeadline=[DateTime]::UtcNow.AddSeconds(40)
 do{
  try{$taskResponse=Invoke-WebRequest -Uri $taskUrl -Headers $taskHeaders -UseBasicParsing -TimeoutSec 4;if($taskResponse.StatusCode -eq 200){return}}catch{}
  Start-Sleep -Milliseconds 400
 }while([DateTime]::UtcNow -lt $taskDeadline)
 throw "No respondió $taskUrl. Revisa .local-runtime/soa."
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
try{& $taskGo test ./...;if($LASTEXITCODE -ne 0){throw 'Pruebas ERP fallaron'};& $taskGo build -o $taskBinary .;if($LASTEXITCODE -ne 0){throw 'Compilación SOA falló'}}finally{Pop-Location}
if($Restart){
 foreach($taskPort in $taskServices.Values){foreach($taskListener in (Get-TaskListener $taskPort)){Stop-Process -Id $taskListener.OwningProcess}}
}elseif(@($taskServices.Values | Where-Object {(Get-TaskListener $_).Count}).Count){throw 'Hay servicios SOA parciales; usa -Restart para reemplazar solo los procesos de este proyecto.'}
$taskKeys=@('DATABASE_URL','PORT','ERP_BIND_HOST','SOA_SERVICE','SOA_INTERNAL_TOKEN','SOA_ESB_URL','ELECTRONICA_PUBLISH_URL','ELECTRONICA_PUBLISH_TOKEN','BACKEND_INTERNAL_URL','NEXT_PUBLIC_BACKEND_URL')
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
 foreach($taskName in $taskServices.Keys){
  $env:SOA_SERVICE=$taskName;$env:PORT=[string]$taskServices[$taskName]
  $taskStarted+=Start-TaskProcess $taskName $taskBinary (Join-Path $taskRoot 'Backend-Trazabilidad')
  Wait-TaskURL "http://127.0.0.1:$($taskServices[$taskName])/internal/health" @{'X-SOA-Token'=$taskToken}
 }
 # Replace the monolithic ERP listener only after all domain processes are healthy.
 foreach($taskListener in (Get-TaskListener 5000)){Assert-TaskOwned 5000;Stop-Process -Id $taskListener.OwningProcess}
 $env:SOA_SERVICE='esb';$env:PORT='5000';$env:DATABASE_URL=$null
 $taskStarted+=Start-TaskProcess 'esb' $taskBinary (Join-Path $taskRoot 'Backend-Trazabilidad')
 Wait-TaskURL 'http://127.0.0.1:5000/soa/health'
 # A previously running Next server may still target commerce directly.
 # Restart this project's frontend so its rewrites always use the ESB.
 foreach($taskListener in (Get-TaskListener 3000)){Assert-TaskOwned 3000;Stop-Process -Id $taskListener.OwningProcess}
 $env:BACKEND_INTERNAL_URL='http://127.0.0.1:5000';$env:NEXT_PUBLIC_BACKEND_URL='http://localhost:5000'
 # The storefront only needs the bus address, never backend database/M2M secrets.
 $env:DATABASE_URL=$null;$env:SOA_INTERNAL_TOKEN=$null;$env:SOA_SERVICE=$null
 $env:ELECTRONICA_PUBLISH_TOKEN=$null;$env:ELECTRONICA_PUBLISH_URL=$null
 if(-not(Get-TaskListener 3000).Count){
  $taskNode=(Get-Command node -ErrorAction Stop).Source
  $taskStarted+=Start-TaskProcess 'frontend' $taskNode (Join-Path $taskRoot 'Frontend') @((Join-Path $taskRoot 'Frontend\node_modules\next\dist\bin\next'),'dev','--hostname','127.0.0.1','--port','3000')
 }
 Wait-TaskURL 'http://127.0.0.1:3000/es'
}catch{
 Write-Warning 'Arranque SOA incompleto. Se conservan los procesos iniciados para diagnóstico; no se modificaron datos de negocio.'
 throw
}finally{foreach($taskKey in $taskKeys){[Environment]::SetEnvironmentVariable($taskKey,$taskPrevious[$taskKey])}}
Write-Output 'SOA local: ERP/ESB http://localhost:5000 · Web http://localhost:3000/es'
Write-Output 'Estado http://localhost:5000/soa/health · Contratos http://localhost:5000/soa/openapi.json'
Write-Output 'Separación por procesos; base ERP compartida temporalmente. El ESB no tiene conexión de base de datos.'
