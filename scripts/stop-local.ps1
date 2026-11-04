param([switch]$Quiet)
# Detiene únicamente los procesos de este proyecto. Nunca cierra otro programa
# que casualmente esté usando los mismos puertos.
$ErrorActionPreference='Stop'
$taskRoot=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskPorts=@(3000,5000,8080)+@(5100..5107)
$taskStopped=0

function Test-TaskOwned($taskProcess){
 if(-not $taskProcess){return $false}
 $taskExe=$taskProcess.ExecutablePath
 $taskCmd=$taskProcess.CommandLine
 if($taskExe -and $taskExe.StartsWith($taskRoot+'\',[StringComparison]::OrdinalIgnoreCase)){return $true}
 return [bool]($taskCmd -and $taskCmd.Contains($taskRoot+'\'))
}

foreach($taskPort in $taskPorts){
 foreach($taskListener in (Get-NetTCPConnection -State Listen -LocalPort $taskPort -ErrorAction SilentlyContinue)){
  $taskProcess=Get-CimInstance Win32_Process -Filter "ProcessId=$($taskListener.OwningProcess)" -ErrorAction SilentlyContinue
  if(-not(Test-TaskOwned $taskProcess)){
   if(-not $Quiet){Write-Warning "El puerto $taskPort pertenece a otro programa (PID $($taskListener.OwningProcess)); no se toca."}
   continue
  }
  Stop-Process -Id $taskListener.OwningProcess -ErrorAction Stop
  $taskStopped++
  if(-not $Quiet){Write-Output "Detenido $($taskProcess.Name) (PID $($taskListener.OwningProcess), puerto $taskPort)."}
 }
}

# Restos del frontend o de binarios temporales que ya no escuchan pero siguen vivos.
foreach($taskProcess in (Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)){
 if(-not(Test-TaskOwned $taskProcess)){continue}
 $taskLooksOurs=($taskProcess.ExecutablePath -and $taskProcess.ExecutablePath.StartsWith((Join-Path $taskRoot '.local-runtime')+'\',[StringComparison]::OrdinalIgnoreCase)) -or ($taskProcess.CommandLine -and $taskProcess.CommandLine.Contains((Join-Path $taskRoot 'Frontend\node_modules\next')))
 if(-not $taskLooksOurs){continue}
 try{Stop-Process -Id $taskProcess.ProcessId -ErrorAction Stop;$taskStopped++;if(-not $Quiet){Write-Output "Detenido proceso residual $($taskProcess.Name) (PID $($taskProcess.ProcessId))."}}catch{}
}

if($taskStopped -eq 0){
 if(-not $Quiet){Write-Output 'No había procesos de este proyecto en ejecución.'}
}else{
 if(-not $Quiet){Write-Output "Listo: $taskStopped proceso(s) detenido(s)."}
}
