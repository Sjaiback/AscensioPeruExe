# Non-mutating smoke checks. No credentials or customer records are printed.
$ErrorActionPreference='Stop'
$taskBase='http://127.0.0.1:5000'
$taskHealth=Invoke-RestMethod "$taskBase/soa/health" -TimeoutSec 10
if(@($taskHealth.services.PSObject.Properties | Where-Object {-not $_.Value}).Count){throw 'Hay servicios no disponibles'}
if($taskHealth.database_isolation -ne $false){throw 'El estado debe identificar explícitamente la persistencia compartida'}
# El ERP exige sesión: el smoke test entra como el administrador local.
$taskAdminPath=Join-Path (Split-Path $PSScriptRoot -Parent) '.local-runtime\soa\erp-admin-password.txt'
if(-not(Test-Path -LiteralPath $taskAdminPath)){throw 'No existe la contraseña del administrador. Ejecuta start-local.ps1 primero.'}
$taskAdminPassword=(Get-Content -LiteralPath $taskAdminPath -Raw).Trim()
$taskSession=New-Object Microsoft.PowerShell.Commands.WebRequestSession
$taskLogin=Invoke-WebRequest "$taskBase/login" -Method Post -WebSession $taskSession -Headers @{Referer="$taskBase/login"} -Body @{usuario='admin';contrasena=$taskAdminPassword;next='/'} -UseBasicParsing -TimeoutSec 10
if($taskLogin.StatusCode -ne 200){throw 'No se pudo iniciar sesión en el ERP'}
Write-Output 'OK login del ERP con sesión firmada'
$taskRoutes=[ordered]@{
 '/clientes'='crm';'/productos'='catalogo';'/inventario'='inventario';'/compras'='compras';'/pedidos'='pedidos';'/pagos'='pagos';'/trabajadores'='personal'
 '/api/soa/v1/crm/clientes'='crm';'/api/soa/v1/catalogo/productos'='catalogo';'/api/soa/v1/inventario/existencias'='inventario';'/api/soa/v1/compras/compras'='compras';'/api/soa/v1/pedidos/pedidos'='pedidos';'/api/soa/v1/pagos/comprobantes'='pagos';'/api/soa/v1/personal/trabajadores'='personal'
}
foreach($taskPath in $taskRoutes.Keys){
 $taskResponse=Invoke-WebRequest ($taskBase+$taskPath) -WebSession $taskSession -UseBasicParsing -TimeoutSec 10
 if(($taskResponse.Headers['X-SOA-Service'] -join '') -ne $taskRoutes[$taskPath]){throw "Dominio incorrecto: $taskPath"}
 if(-not $taskResponse.Headers['X-Request-ID']){throw "Sin correlación: $taskPath"}
 if($taskPath.StartsWith('/api/soa/')){
  $taskPayload=$taskResponse.Content | ConvertFrom-Json
  if($null -eq $taskPayload.data -or $taskPayload.limit -ne 100 -or $taskPayload.offset -ne 0){throw "Contrato inválido: $taskPath"}
 }
 Write-Output "OK 200 $taskPath -> $($taskRoutes[$taskPath])"
}
$taskSpec=Invoke-RestMethod "$taskBase/soa/openapi.json"
if($taskSpec.openapi -ne '3.1.0'){throw 'Versión de contrato inesperada'}
foreach($taskCase in @(
 @{Url="$taskBase/api/soa/v1/crm/clientes?limit=0";Status=400},
 @{Url="$taskBase/api/soa/v1/inventario/trazabilidad/SOA-NO-EXISTE";Status=404},
 @{Url='http://127.0.0.1:5101/clientes';Status=401}
 @{Url="$taskBase/api/soa/v1/crm/referencias/clientes";Status=401}
)){
 $taskStatus=0
 try{Invoke-WebRequest $taskCase.Url -UseBasicParsing -ErrorAction Stop | Out-Null}catch{if($_.Exception.Response){$taskStatus=[int]$_.Exception.Response.StatusCode}else{throw}}
 if($taskStatus -ne $taskCase.Status){throw "Se esperaba $($taskCase.Status), recibido $taskStatus"}
 Write-Output "OK rechazo $taskStatus"
}
$taskWeb=Invoke-WebRequest 'http://127.0.0.1:3000/backend-api/products' -UseBasicParsing -TimeoutSec 20
if(-not $taskWeb.Headers['X-Request-ID']){throw 'El proxy de la tienda no está pasando por el ESB; reinicia con start-soa.ps1 -Restart'}
Write-Output 'OK web -> ESB -> comercio. Sin escrituras ni operaciones de negocio.'
$taskForm=Invoke-WebRequest "$taskBase/pedidos/nuevo" -WebSession $taskSession -UseBasicParsing -TimeoutSec 15
if($taskForm.StatusCode -ne 200){throw 'No se pudo cargar el formulario de pedidos con referencias por servicios'}
foreach($taskPath in @('/api/soa/v1/crm/referencias/clientes','/api/soa/v1/pedidos/referencias/historial-cliente','/api/soa/v1/inventario/commands/recepciones')){
 if(-not $taskSpec.paths.PSObject.Properties[$taskPath]){throw "Contrato ausente: $taskPath"}
}
Write-Output 'OK referencias privadas y contratos de recepción. La persistencia ERP sigue compartida.'
