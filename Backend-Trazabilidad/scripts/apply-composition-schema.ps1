param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('CRM_Ascencio','erp_inventory_check_20261007')]
    [string]$TargetDatabase
)
$ErrorActionPreference='Stop'
$taskRoot=Split-Path $PSScriptRoot -Parent
$taskPgBin='C:\Program Files\PostgreSQL\18\bin'
$taskLine=Get-Content (Join-Path (Split-Path $taskRoot -Parent) 'Backend-Ascencio\.env') | Where-Object {$_ -match '^CRM_DATABASE_URL='} | Select-Object -First 1
if(-not $taskLine){throw 'Falta la conexión CRM.'}
$taskUri=[uri]($taskLine -replace '^CRM_DATABASE_URL=','')
if($taskUri.AbsolutePath -ne '/CRM_Ascencio'){throw 'Destino principal inesperado.'}
$taskUser=[uri]::UnescapeDataString(($taskUri.UserInfo -split ':',2)[0])
$taskPort=if($taskUri.Port -gt 0){$taskUri.Port}else{5432}
$taskArgs=@('-h',$taskUri.Host,'-p',"$taskPort",'-U',$taskUser,'-d',$TargetDatabase,'-X','-v','ON_ERROR_STOP=1')
$taskPrevious=$env:PGPASSWORD
$env:PGPASSWORD=[uri]::UnescapeDataString(($taskUri.UserInfo -split ':',2)[1])
try {
    $taskDb=& "$taskPgBin\psql.exe" @taskArgs -tAc 'SELECT current_database()'
    if($LASTEXITCODE -ne 0 -or $taskDb.Trim() -ne $TargetDatabase){throw 'No se pudo verificar la base.'}
    if($TargetDatabase -eq 'CRM_Ascencio'){
        $taskBackup=Join-Path $taskRoot ('bin\erp-before-composition-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.dump')
        if(Test-Path -LiteralPath $taskBackup){throw 'El respaldo ya existe.'}
        & "$taskPgBin\pg_dump.exe" -h $taskUri.Host -p $taskPort -U $taskUser -d $TargetDatabase -Fc --file=$taskBackup
        if($LASTEXITCODE -ne 0 -or (Get-Item -LiteralPath $taskBackup).Length -eq 0){throw 'Falló el respaldo.'}
        & "$taskPgBin\pg_restore.exe" --list $taskBackup | Out-Null
        if($LASTEXITCODE -ne 0){throw 'Respaldo ilegible.'}
        Write-Output "Respaldo: $taskBackup"
    }
    $taskSource=Get-Content (Join-Path $taskRoot 'productos_composicion.go') -Raw
    $taskMatch=[regex]::Match($taskSource,'(?s)const garmentCompositionDDL = `([^`]+)`')
    if(-not $taskMatch.Success){throw 'No se encontró la migración.'}
    $taskSQL="BEGIN; SET LOCAL lock_timeout='15s'; "+$taskMatch.Groups[1].Value+"; COMMIT;"
    $taskSQL | & "$taskPgBin\psql.exe" @taskArgs -q
    if($LASTEXITCODE -ne 0){throw 'La migración fue revertida.'}
    & "$taskPgBin\psql.exe" @taskArgs -c "SELECT current_database() AS destino,to_regclass('public.producto_fibras_calculadas') AS tabla,(SELECT count(*) FROM producto_fibras_calculadas) AS composiciones_guardadas;"
    if($LASTEXITCODE -ne 0){throw 'Falta verificar la nueva tabla.'}
} finally {$env:PGPASSWORD=$taskPrevious}
