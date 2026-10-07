$ErrorActionPreference = 'Stop'
$taskRoot = 'D:\AscencioPeruProyecto'
$taskPgBin = 'C:\Program Files\PostgreSQL\18\bin'
$taskEnv = Get-Content "$taskRoot\Backend-Ascencio\.env"
$taskCrmLine = $taskEnv | Where-Object { $_ -match '^CRM_DATABASE_URL=' } | Select-Object -First 1
$taskCrmDsn = $taskCrmLine -replace '^CRM_DATABASE_URL=', ''
$taskCrmUri = [uri]$taskCrmDsn
$env:PGPASSWORD = [uri]::UnescapeDataString(($taskCrmUri.UserInfo -split ':',2)[1])
try {
    $taskExists = & "$taskPgBin\psql.exe" -h localhost -U postgres -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='erp_inventory_check_20261007'"
    if ($taskExists -eq '1') { throw 'La base de prueba ya existe; no se sobrescribe.' }
    & "$taskPgBin\pg_dump.exe" -h localhost -U postgres -d CRM_Ascencio --schema-only --schema=public --file="$taskRoot\Backend-Trazabilidad\bin\inventory-check-schema.sql"
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo extraer el esquema.' }
    & "$taskPgBin\psql.exe" -h localhost -U postgres -d postgres -v ON_ERROR_STOP=1 -c 'CREATE DATABASE erp_inventory_check_20261007'
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo crear la base de prueba.' }
    & "$taskPgBin\psql.exe" -h localhost -U postgres -d erp_inventory_check_20261007 -v ON_ERROR_STOP=1 -c 'DROP SCHEMA public'
    & "$taskPgBin\psql.exe" -h localhost -U postgres -d erp_inventory_check_20261007 -v ON_ERROR_STOP=1 -q -f "$taskRoot\Backend-Trazabilidad\bin\inventory-check-schema.sql"
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo cargar el esquema.' }
    $env:DATABASE_URL = $taskCrmDsn -replace '/CRM_Ascencio', '/erp_inventory_check_20261007'
    $env:PORT='5001'
    $taskServer = Start-Process -FilePath "$taskRoot\Backend-Trazabilidad\bin\trazabilidad-inventario-v2.exe" -WorkingDirectory "$taskRoot\Backend-Trazabilidad" -WindowStyle Hidden -RedirectStandardOutput "$taskRoot\Backend-Trazabilidad\bin\inventory-check.stdout.log" -RedirectStandardError "$taskRoot\Backend-Trazabilidad\bin\inventory-check.stderr.log" -PassThru
    Write-Output "Servidor de prueba PID $($taskServer.Id), puerto 5001. Base aislada, sin datos de clientes."
} finally { Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue; Remove-Item Env:DATABASE_URL -ErrorAction SilentlyContinue; Remove-Item Env:PORT -ErrorAction SilentlyContinue }
