param([switch]$Restart,[switch]$Monolith)
if(-not $Monolith){
 & (Join-Path $PSScriptRoot 'start-soa.ps1') -Restart:$Restart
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
$taskGo=(Get-Command go -ErrorAction Stop).Source
$taskNodeCommand=Get-Command node -ErrorAction SilentlyContinue
$taskNode=if($taskNodeCommand){$taskNodeCommand.Source}else{Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe'}
if(-not(Test-Path -LiteralPath $taskNode)){throw 'Instala Node.js para iniciar el frontend.'}
$taskRuntime=Join-Path $taskRoot '.local-runtime'
New-Item -ItemType Directory -Path $taskRuntime -Force | Out-Null
if($Restart){
 foreach($taskPort in @(3000,5000,8080)){
  $taskListeners=Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue
  foreach($taskListener in $taskListeners){
   $taskProcess=Get-CimInstance Win32_Process -Filter "ProcessId=$($taskListener.OwningProcess)"
   $taskOwned=($taskProcess.ExecutablePath -and $taskProcess.ExecutablePath.StartsWith($taskRoot+'\',[StringComparison]::OrdinalIgnoreCase)) -or ($taskProcess.CommandLine -and $taskProcess.CommandLine.Contains($taskRoot+'\'))
   if(-not $taskOwned){throw "El puerto $taskPort pertenece a otro programa. No se cerró."}
   Stop-Process -Id $taskListener.OwningProcess -ErrorAction Stop
  }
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
foreach($taskKey in @('PORT','DATABASE_URL','ERP_BIND_HOST','ELECTRONICA_PUBLISH_URL','ELECTRONICA_PUBLISH_TOKEN')){$taskPrevious[$taskKey]=[Environment]::GetEnvironmentVariable($taskKey)}
try{
 Push-Location (Join-Path $taskRoot 'Backend-Ascencio')
 try{if(-not(Get-NetTCPConnection -State Listen -LocalPort 8080 -ErrorAction SilentlyContinue)){& $taskGo build -o (Join-Path $taskRuntime 'ecommerce.exe') ./cmd/api;if($LASTEXITCODE -ne 0){throw 'No se pudo compilar la API.'}}}finally{Pop-Location}
 $env:PORT='8080'
 Start-LocalService 'ecommerce' 8080 (Join-Path $taskRoot 'Backend-Ascencio') (Join-Path $taskRuntime 'ecommerce.exe') @('-env',$taskEnv)
 Push-Location (Join-Path $taskRoot 'Backend-Trazabilidad')
 try{if(-not(Get-NetTCPConnection -State Listen -LocalPort 5000 -ErrorAction SilentlyContinue)){& $taskGo build -o (Join-Path $taskRuntime 'erp.exe') .;if($LASTEXITCODE -ne 0){throw 'No se pudo compilar el ERP.'}}}finally{Pop-Location}
 $env:DATABASE_URL=$taskValues.CRM_DATABASE_URL;$env:PORT='5000';$env:ERP_BIND_HOST='127.0.0.1';$env:ELECTRONICA_PUBLISH_URL='http://127.0.0.1:8080/api/v1/admin/products';$env:ELECTRONICA_PUBLISH_TOKEN=$taskValues.PUBLISH_TOKEN
 Start-LocalService 'erp' 5000 (Join-Path $taskRoot 'Backend-Trazabilidad') (Join-Path $taskRuntime 'erp.exe') @()
 $env:PORT='3000'
 Start-LocalService 'frontend' 3000 (Join-Path $taskRoot 'Frontend') $taskNode @((Join-Path $taskRoot 'Frontend\node_modules\next\dist\bin\next'),'dev','--hostname','127.0.0.1','--port','3000')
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
Write-Output 'Son servidores locales, no instaladores. Los binarios temporales solo permiten a Windows ejecutar Go.'
