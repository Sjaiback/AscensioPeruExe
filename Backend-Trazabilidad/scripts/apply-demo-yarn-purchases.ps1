param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('CRM_Ascencio','erp_inventory_check_20261007')]
    [string]$TargetDatabase
)
$ErrorActionPreference='Stop'
$taskRoot=Split-Path $PSScriptRoot -Parent
$taskPgBin='C:\Program Files\PostgreSQL\18\bin'
$taskLine=Get-Content (Join-Path (Split-Path $taskRoot -Parent) 'Backend-Ascencio\.env') | Where-Object {$_ -match '^CRM_DATABASE_URL='} | Select-Object -First 1
if (-not $taskLine) {throw 'No se encontró la conexión CRM.'}
$taskUri=[uri]($taskLine -replace '^CRM_DATABASE_URL=','')
if ($taskUri.AbsolutePath -ne '/CRM_Ascencio') {throw 'La conexión no corresponde a la base principal esperada.'}
$taskUser=[uri]::UnescapeDataString(($taskUri.UserInfo -split ':',2)[0])
$taskPort=if($taskUri.Port -gt 0){$taskUri.Port}else{5432}
$taskArgs=@('-h',$taskUri.Host,'-p',"$taskPort",'-U',$taskUser,'-d',$TargetDatabase,'-X','-v','ON_ERROR_STOP=1')
$taskPreviousPassword=$env:PGPASSWORD
$env:PGPASSWORD=[uri]::UnescapeDataString(($taskUri.UserInfo -split ':',2)[1])
try {
    $taskIdentity=& "$taskPgBin\psql.exe" @taskArgs -tAc 'SELECT current_database()'
    if ($LASTEXITCODE -ne 0 -or $taskIdentity.Trim() -ne $TargetDatabase) {throw 'No se pudo confirmar el destino.'}
    if($TargetDatabase -eq 'CRM_Ascencio') {
        $taskBackup=Join-Path $taskRoot ('bin\erp-before-demo-purchases-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.dump')
        if(Test-Path -LiteralPath $taskBackup){throw 'El respaldo ya existe.'}
        & "$taskPgBin\pg_dump.exe" -h $taskUri.Host -p $taskPort -U $taskUser -d $TargetDatabase -Fc --file=$taskBackup
        if($LASTEXITCODE -ne 0 -or (Get-Item -LiteralPath $taskBackup).Length -eq 0){throw 'Falló el respaldo; no se registran simulaciones.'}
        & "$taskPgBin\pg_restore.exe" --list $taskBackup | Out-Null
        if($LASTEXITCODE -ne 0){throw 'El respaldo no es legible.'}
        Write-Output "Respaldo: $taskBackup"
    }
    & "$taskPgBin\psql.exe" @taskArgs -q -f (Join-Path $taskRoot 'data\demo-yarn-purchases-20261007.sql')
    if($LASTEXITCODE -ne 0){throw 'La simulación falló; la transacción fue revertida.'}
    Write-Output "Destino: $TargetDatabase"
    & "$taskPgBin\psql.exe" @taskArgs -c "SELECT p.razon_social_nombres,h.nombre,h.medida,d.color,e.stock_actual AS kg,d.precio_kg AS usd_por_kg FROM lotes l JOIN hilos_catalogo h ON h.codigo_hilo=l.codigo_materia JOIN proveedores p ON p.codigo_proveedor=h.codigo_proveedor JOIN hilo_lote_detalle d ON d.codigo_lote=l.codigo_lote JOIN vw_existencias e ON e.codigo_lote=l.codigo_lote WHERE l.codigo_lote LIKE 'LOT-DEMO-MP-20261007-%' ORDER BY l.codigo_lote; SELECT count(DISTINCT c.codigo_compra) AS compras_simuladas,sum(cd.cantidad_kg*cd.precio_kg) AS subtotal_demo_usd FROM compras c JOIN compra_materias_detalle cd ON cd.codigo_compra=c.codigo_compra WHERE c.codigo_compra LIKE 'COMP-DEMO-MP-20261007-%';"
    if($LASTEXITCODE -ne 0){throw 'No se pudo verificar el inventario de demostración.'}
} finally {$env:PGPASSWORD=$taskPreviousPassword}
