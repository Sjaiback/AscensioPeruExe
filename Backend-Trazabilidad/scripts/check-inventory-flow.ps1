$ErrorActionPreference='Stop'
$taskPg='C:\Program Files\PostgreSQL\18\bin\psql.exe'
$taskCrmLine=Get-Content 'D:\AscencioPeruProyecto\Backend-Ascencio\.env' | Where-Object {$_ -match '^CRM_DATABASE_URL='} | Select-Object -First 1
$taskUri=[uri]($taskCrmLine -replace '^CRM_DATABASE_URL=','')
$env:PGPASSWORD=[uri]::UnescapeDataString(($taskUri.UserInfo -split ':',2)[1])
function TaskQuery([string]$sql) { $result=& $taskPg -h localhost -U postgres -d erp_inventory_check_20261007 -v ON_ERROR_STOP=1 -tAc $sql; if($LASTEXITCODE -ne 0){throw 'SQL de prueba falló'}; return ($result -join "`n").Trim() }
function TaskAssert([bool]$ok,[string]$message) {if(-not $ok){throw $message};Write-Output "PASS: $message"}
function TaskPost([string]$path,[hashtable]$body) { $null=Invoke-WebRequest -Uri ('http://localhost:5001'+$path) -Method Post -Body $body }
try {
    TaskAssert ((TaskQuery 'SELECT count(*) FROM hilos_catalogo') -eq '35') '35 variantes importadas sin duplicados'
    TaskAssert ((TaskQuery 'SELECT count(DISTINCT (codigo_proveedor,nombre)) FROM hilos_catalogo') -eq '29') '29 hilos comerciales'
    TaskAssert ((TaskQuery 'SELECT count(*) FROM lotes') -eq '0') 'Importación no inventa existencias'
    TaskPost '/compras/nuevo' @{codigo_compra='TEST-MP-1';codigo_proveedor='PRV-INCA';fecha_compra='2026-10-07';moneda_codigo='USD';estado='PENDIENTE';observaciones='Solo prueba en base aislada'}
    TaskPost '/compras/TEST-MP-1/materias' @{codigo_hilo='HIL-MICHELL-17-01';cantidad_kg='10';precio_kg='25'}
    TaskAssert ((TaskQuery 'SELECT count(*) FROM compra_materias_detalle') -eq '0') 'Rechaza un hilo de otro proveedor'
    TaskPost '/compras/TEST-MP-1/materias' @{codigo_hilo='HIL-INCA-01-01';cantidad_kg='NaN';precio_kg='25'}
    TaskPost '/compras/TEST-MP-1/materias' @{codigo_hilo='HIL-INCA-01-01';cantidad_kg='0.0001';precio_kg='25'}
    TaskAssert ((TaskQuery 'SELECT count(*) FROM compra_materias_detalle') -eq '0') 'Rechaza cantidades no finitas y precisión inválida'
    TaskPost '/compras/TEST-MP-1/materias' @{codigo_hilo='HIL-INCA-01-01';cantidad_kg='10';precio_kg='25'}
    TaskAssert ((TaskQuery 'SELECT count(*) FROM compra_materias_detalle') -eq '1') 'Añade 10 kg al detalle'
    TaskAssert ((TaskQuery 'SELECT count(*) FROM lotes') -eq '0') 'Añadir compra no aumenta inventario'
    $taskLine=TaskQuery "SELECT id FROM compra_materias_detalle WHERE codigo_compra='TEST-MP-1'"
    $taskToken=[guid]::NewGuid().ToString('N')
    $taskReception=@{cantidad_kg='6.5';recepcion_token=$taskToken;codigo_ubicacion='MP-PRINCIPAL';color='Natural';lote_proveedor='PRUEBA-ORIGEN'}
    TaskPost "/compras/TEST-MP-1/recibir/$taskLine" $taskReception
    TaskAssert ((TaskQuery "SELECT sum(stock_actual) FROM vw_existencias") -eq '6.5') 'Recepción parcial crea stock real de 6.5 kg'
    TaskPost "/compras/TEST-MP-1/recibir/$taskLine" $taskReception
    TaskAssert ((TaskQuery 'SELECT count(*) FROM lotes') -eq '1') 'Doble envío no duplica recepción ni lote'
    TaskAssert ((TaskQuery "SELECT estado FROM compras WHERE codigo_compra='TEST-MP-1'") -eq 'EN_ABASTECIMIENTO') 'Recepción parcial mantiene compra en abastecimiento'
    TaskPost "/compras/TEST-MP-1/recibir/$taskLine" @{cantidad_kg='4';recepcion_token=[guid]::NewGuid().ToString('N');codigo_ubicacion='MP-PRINCIPAL'}
    TaskAssert ((TaskQuery 'SELECT count(*) FROM lotes') -eq '1') 'Rechaza recepción mayor a lo pendiente'
    TaskPost "/compras/TEST-MP-1/recibir/$taskLine" @{cantidad_kg='3.5';recepcion_token=[guid]::NewGuid().ToString('N');codigo_ubicacion='MP-PRINCIPAL'}
    TaskAssert ((TaskQuery 'SELECT sum(stock_actual) FROM vw_existencias') -eq '10') 'Completa recepción sin duplicar saldo inicial'
    TaskAssert ((TaskQuery "SELECT estado FROM compras WHERE codigo_compra='TEST-MP-1'") -eq 'RECIBIDA') 'Compra recibida cuando se completa la cantidad'
    $taskLot='LOT-MP-'+$taskToken
    TaskPost "/inventario/lotes/$taskLot/salida" @{cantidad_kg='2';codigo_ubicacion='MP-PRINCIPAL';referencia='Producción de prueba'}
    TaskAssert ((TaskQuery 'SELECT sum(stock_actual) FROM vw_existencias') -eq '8') 'Consumo descuenta 2 kg'
    TaskPost "/inventario/lotes/$taskLot/salida" @{cantidad_kg='9';codigo_ubicacion='MP-PRINCIPAL';referencia='Salida inválida'}
    TaskAssert ((TaskQuery 'SELECT sum(stock_actual) FROM vw_existencias') -eq '8') 'Impide inventario negativo'
    TaskPost '/compras/TEST-MP-1/editar' @{codigo_proveedor='PRV-MICHELL';fecha_compra='2026-10-07';moneda_codigo='PEN';estado='RECIBIDA'}
    TaskAssert ((TaskQuery "SELECT codigo_proveedor||':'||moneda_codigo FROM compras WHERE codigo_compra='TEST-MP-1'") -eq 'PRV-INCA:USD') 'Protege proveedor y moneda con detalle registrado'
    foreach($taskPath in @('/inventario','/inventario/HIL-INCA-01-01','/compras/TEST-MP-1/materias','/compras/TEST-MP-1',('/lotes/'+$taskLot))) {
        TaskAssert ((Invoke-WebRequest ('http://localhost:5001'+$taskPath)).StatusCode -eq 200) "Pantalla $taskPath renderiza"
    }
} finally {Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue}
