param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('CRM_Ascencio','erp_inventory_check_20261007')]
    [string]$TargetDatabase
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$taskPgBin = 'C:\Program Files\PostgreSQL\18\bin'
$taskCrmLine = Get-Content (Join-Path (Split-Path $taskRoot -Parent) 'Backend-Ascencio\.env') | Where-Object { $_ -match '^CRM_DATABASE_URL=' } | Select-Object -First 1
if (-not $taskCrmLine) { throw 'No se encontró la conexión CRM.' }
$taskCrmUri = [uri]($taskCrmLine -replace '^CRM_DATABASE_URL=', '')
if ($taskCrmUri.AbsolutePath -ne '/CRM_Ascencio') { throw 'La conexión no corresponde a la base principal esperada.' }
$taskUser = [uri]::UnescapeDataString(($taskCrmUri.UserInfo -split ':',2)[0])
$taskPort = if ($taskCrmUri.Port -gt 0) { $taskCrmUri.Port } else { 5432 }
$taskPgArgs = @('-h',$taskCrmUri.Host,'-p',"$taskPort",'-U',$taskUser,'-d',$TargetDatabase,'-X','-v','ON_ERROR_STOP=1')
$taskPreviousPassword = $env:PGPASSWORD
$env:PGPASSWORD = [uri]::UnescapeDataString(($taskCrmUri.UserInfo -split ':',2)[1])
function SqlLiteral([string]$Value) { return "'" + $Value.Replace("'","''") + "'" }
try {
    $taskIdentity = & "$taskPgBin\psql.exe" @taskPgArgs -tAc 'SELECT current_database()'
    if ($LASTEXITCODE -ne 0 -or $taskIdentity.Trim() -ne $TargetDatabase) { throw 'No se pudo confirmar la base de destino.' }
    $taskBefore = & "$taskPgBin\psql.exe" @taskPgArgs -tAc "SELECT json_build_object('clientes',(SELECT count(*) FROM clientes),'compras',(SELECT count(*) FROM compras),'lotes',(SELECT count(*) FROM lotes),'movimientos',(SELECT count(*) FROM movimientos_inventario))"
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo comprobar el estado inicial.' }
    if ($TargetDatabase -eq 'CRM_Ascencio') {
        $taskBackup = Join-Path $taskRoot ('bin\erp-before-yarn-catalog-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.dump')
        if (Test-Path -LiteralPath $taskBackup) { throw 'El respaldo ya existe; no se sobrescribe.' }
        & "$taskPgBin\pg_dump.exe" -h $taskCrmUri.Host -p $taskPort -U $taskUser -d $TargetDatabase -Fc --file=$taskBackup
        if ($LASTEXITCODE -ne 0 -or (Get-Item -LiteralPath $taskBackup).Length -eq 0) { throw 'Respaldo incompleto; no se carga nada.' }
        & "$taskPgBin\pg_restore.exe" --list $taskBackup | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'El respaldo no es legible; no se carga nada.' }
        Write-Output "Respaldo creado: $taskBackup"
    }
    $taskSource = Get-Content (Join-Path $taskRoot 'inventario_migration.go') -Raw
    $taskDDLBlock = [regex]::Match($taskSource,'(?s)statements := \[\]string\{(.*?)\r?\n    \}').Groups[1].Value
    $taskDDLs = [regex]::Matches($taskDDLBlock,'`([^`]+)`')
    if ($taskDDLs.Count -ne 8) { throw 'La migración de esquema cambió; revisar antes de ejecutar.' }
    $taskStatements = [System.Collections.Generic.List[string]]::new()
    $taskStatements.Add("BEGIN; SET LOCAL lock_timeout='15s'; SET LOCAL statement_timeout='120s';")
    foreach ($taskDDL in $taskDDLs) { $taskStatements.Add($taskDDL.Groups[1].Value + ';') }
    $taskStatements.Add('DO $seed$ BEGIN IF NOT EXISTS (SELECT 1 FROM erp_datos_cargados WHERE version=''hilos-20261007'') THEN')
    $taskStatements.Add(@'
INSERT INTO monedas(codigo,nombre) VALUES ('PEN','Sol peruano'),('USD','Dólar estadounidense'),('EUR','Euro') ON CONFLICT DO NOTHING;
INSERT INTO unidades_medida(codigo,nombre) VALUES ('KG','Kilogramo'),('G','Gramo'),('M','Metro'),('UNIDAD','Unidad'),('PIEZA','Pieza') ON CONFLICT DO NOTHING;
INSERT INTO paises(codigo_iso2,nombre) VALUES ('PE','Perú'),('US','Estados Unidos'),('CA','Canadá'),('MX','México'),('AR','Argentina'),('CL','Chile'),('CO','Colombia'),('BO','Bolivia'),('EC','Ecuador'),('BR','Brasil'),('UY','Uruguay'),('PY','Paraguay'),('VE','Venezuela'),('CR','Costa Rica'),('PA','Panamá'),('ES','España'),('IT','Italia'),('FR','Francia'),('PL','Polonia'),('DE','Alemania'),('GB','Reino Unido'),('AU','Australia'),('JP','Japón') ON CONFLICT DO NOTHING;
INSERT INTO areas(codigo_area,nombre) VALUES ('ADM','Administración'),('OPR','Producción'),('CAL','Control de calidad'),('COM','Comercial y ventas'),('LOG','Logística y almacén') ON CONFLICT DO NOTHING;
INSERT INTO cargos(codigo_cargo,nombre) VALUES ('ADM','Encargado de administración'),('TEJ','Tejedor'),('CAL','Encargado de calidad'),('VEN','Asesor de ventas'),('ALM','Encargado de almacén') ON CONFLICT DO NOTHING;
INSERT INTO ubicaciones_inventario(codigo_ubicacion,nombre,descripcion) VALUES ('MP-PRINCIPAL','Almacén de materia prima','Ubicación inicial; las existencias se registran al recibir compras') ON CONFLICT DO NOTHING;
INSERT INTO proveedores(codigo_proveedor,razon_social_nombres,ruc_documento,tipo_proveedor,estado,fecha_registro,moneda_codigo) VALUES ('PRV-INCA','INCA TOPS S.A.','20100199743','MATERIA_PRIMA','ACTIVO',current_date,'USD'),('PRV-MICHELL','MICHELL Y CIA S.A.','20100192650','MATERIA_PRIMA','ACTIVO',current_date,'USD') ON CONFLICT(ruc_documento) DO NOTHING;
UPDATE proveedores SET moneda_codigo='USD',tipo_proveedor='MATERIA_PRIMA' WHERE ruc_documento IN ('20100199743','20100192650');
INSERT INTO proveedor_datos_fiscales(codigo_proveedor,nombre_comercial,tipo_contribuyente,estado_contribuyente,condicion_contribuyente,fecha_inscripcion,inicio_actividades,actividad_principal,comercio_exterior,fuente,principal_materia_prima)
SELECT p.codigo_proveedor,s.nombre,'SOCIEDAD ANONIMA','ACTIVO','HABIDO','1993-01-18'::date,s.inicio::date,s.actividad,s.comercio,'Datos proporcionados por el usuario el 07/10/2026; no verificados automáticamente en SUNAT',true
FROM proveedores p JOIN (VALUES ('20100199743','INCA TOPS','1968-11-01','1311 - PREPARACIÓN E HILATURA DE FIBRAS TEXTILES','EXPORTADOR'),('20100192650','MICHELL Y CIA S.A.','1983-05-24','1399 - FABRICACIÓN DE OTROS PRODUCTOS TEXTILES N.C.P.','IMPORTADOR/EXPORTADOR')) s(ruc,nombre,inicio,actividad,comercio) ON s.ruc=p.ruc_documento ON CONFLICT DO NOTHING;
INSERT INTO proveedor_direcciones(codigo_proveedor,direccion,ciudad,pais_codigo,es_principal)
SELECT p.codigo_proveedor,s.direccion,'Arequipa','PE',1 FROM proveedores p JOIN (VALUES ('20100199743','AV. MIGUEL FORGA NRO. 348 Z.I. PARQUE INDUSTRIAL, AREQUIPA'),('20100192650','AV. JUAN DE LA TORRE NRO. 101 (SAN LÁZARO), AREQUIPA')) s(ruc,direccion) ON s.ruc=p.ruc_documento WHERE NOT EXISTS(SELECT 1 FROM proveedor_direcciones d WHERE d.codigo_proveedor=p.codigo_proveedor AND d.es_principal=1);
INSERT INTO materias_primas(codigo_materia,nombre,unidad_base) VALUES ('ALPACA','Alpaca','KG'),('BABY_ALPACA','Baby Alpaca','KG'),('MEZCLA','Mezcla','KG'),('OTRO','Otro','KG') ON CONFLICT DO NOTHING;
'@)
    $taskYarns = @(Get-Content (Join-Path $taskRoot 'data\yarn-catalog-20261007.json') -Raw | ConvertFrom-Json)
    if ($taskYarns.Count -ne 29) { throw 'Se esperaban 29 hilos comerciales.' }
    $taskCodes = [System.Collections.Generic.List[string]]::new()
    for ($taskI=0; $taskI -lt $taskYarns.Count; $taskI++) {
        $taskYarn = $taskYarns[$taskI]
        $taskRuc = switch ($taskYarn.supplier) { 'INCA' {'20100199743'} 'MICHELL' {'20100192650'} default {throw 'Proveedor desconocido'} }
        $taskFiberSum = ($taskYarn.fibers | Measure-Object -Property percent -Sum).Sum
        if ([math]::Abs($taskFiberSum-100) -gt 0.001) { throw "Composición inválida: $($taskYarn.name)" }
        $taskFiberJson = ConvertTo-Json -InputObject @($taskYarn.fibers) -Depth 8 -Compress
        $taskMeasures = @($taskYarn.measures)
        for ($taskJ=0; $taskJ -lt $taskMeasures.Count; $taskJ++) {
            $taskMeasure = $taskMeasures[$taskJ]
            $taskCode = 'HIL-{0}-{1:00}-{2:00}' -f $taskYarn.supplier,($taskI+1),($taskJ+1)
            $taskCodes.Add((SqlLiteral $taskCode))
            $taskDisplay = "$($taskYarn.supplier) · $($taskYarn.name) · $($taskMeasure.original)"
            $taskStatements.Add("INSERT INTO materias_primas(codigo_materia,nombre,unidad_base) VALUES ($(SqlLiteral $taskCode),$(SqlLiteral $taskDisplay),'KG') ON CONFLICT DO NOTHING;")
            $taskValues = @($taskYarn.name,$taskYarn.original,$taskYarn.composition,$taskFiberJson,$taskMeasure.original,$taskMeasure.normalized,'catalogo_consolidado_inca_tops_michell_normalizado.xlsx · Productos y Medidas; Inca Tops contrastado con catalogo_inca_tops_composiciones_medidas.xlsx') | ForEach-Object { SqlLiteral $_ }
            $taskStatements.Add("INSERT INTO hilos_catalogo(codigo_hilo,codigo_proveedor,nombre,composicion_original,composicion,fibras,medida_original,medida,fuente) SELECT $(SqlLiteral $taskCode),codigo_proveedor,$($taskValues -join ',') FROM proveedores WHERE ruc_documento=$(SqlLiteral $taskRuc) ON CONFLICT DO NOTHING;")
        }
    }
    if ($taskCodes.Count -ne 35) { throw 'Se esperaban 35 variantes.' }
    $taskStatements.Add("IF (SELECT count(*) FROM hilos_catalogo WHERE codigo_hilo IN ($($taskCodes -join ','))) <> 35 THEN RAISE EXCEPTION 'Importación incompleta'; END IF;")
    $taskStatements.Add("INSERT INTO erp_datos_cargados(version) VALUES ('hilos-20261007'); END IF; END; `$seed`$;")
    $taskStatements.Add('COMMIT;')
    $taskStatements -join "`n" | & "$taskPgBin\psql.exe" @taskPgArgs -q
    if ($LASTEXITCODE -ne 0) { throw 'Falló la carga; la transacción fue revertida.' }
    $taskAfter = & "$taskPgBin\psql.exe" @taskPgArgs -tAc "SELECT json_build_object('clientes',(SELECT count(*) FROM clientes),'compras',(SELECT count(*) FROM compras),'lotes',(SELECT count(*) FROM lotes),'movimientos',(SELECT count(*) FROM movimientos_inventario))"
    if ($LASTEXITCODE -ne 0) { throw 'La carga terminó, pero falta verificar los conteos finales.' }
    Write-Output "Destino: $TargetDatabase"
    Write-Output "Antes: $taskBefore"
    Write-Output "Después: $taskAfter"
    & "$taskPgBin\psql.exe" @taskPgArgs -c "SELECT (SELECT count(DISTINCT (codigo_proveedor,nombre)) FROM hilos_catalogo) AS hilos_comerciales,(SELECT count(*) FROM hilos_catalogo) AS variantes,(SELECT count(*) FROM areas) AS areas,(SELECT count(*) FROM cargos) AS cargos; SELECT razon_social_nombres,ruc_documento,moneda_codigo FROM proveedores WHERE ruc_documento IN ('20100199743','20100192650') ORDER BY ruc_documento;"
    if ($LASTEXITCODE -ne 0) { throw 'No se pudieron verificar los datos cargados.' }
} finally { $env:PGPASSWORD = $taskPreviousPassword }
