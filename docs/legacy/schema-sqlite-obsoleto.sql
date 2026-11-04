PRAGMA foreign_keys = ON;

-- =========================================================
-- BDD NORMALIZADA (3FN) - TRAZABILIDAD / OPERACIONES
-- Basada en los 7 formatos maestros entregados por el usuario.
-- Motor objetivo de este archivo: SQLite 3.
-- =========================================================

BEGIN TRANSACTION;

-- -------------------------
-- Catálogos comunes
-- -------------------------
CREATE TABLE monedas (
    codigo TEXT PRIMARY KEY,
    nombre TEXT NOT NULL
);

CREATE TABLE unidades_medida (
    codigo TEXT PRIMARY KEY,
    nombre TEXT NOT NULL
);

CREATE TABLE paises (
    codigo_iso2 TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE familias_producto (
    codigo TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

-- -------------------------
-- RR.HH.: áreas, cargos, roles y trabajadores
-- -------------------------
CREATE TABLE areas (
    codigo_area TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE cargos (
    codigo_cargo TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE roles (
    codigo_rol TEXT PRIMARY KEY,
    codigo_cargo TEXT NOT NULL,
    codigo_area TEXT NOT NULL,
    reporta_a_rol TEXT,
    nivel INTEGER,
    descripcion TEXT,
    FOREIGN KEY (codigo_cargo) REFERENCES cargos(codigo_cargo),
    FOREIGN KEY (codigo_area) REFERENCES areas(codigo_area),
    FOREIGN KEY (reporta_a_rol) REFERENCES roles(codigo_rol)
);

CREATE TABLE trabajadores (
    codigo_trabajador TEXT PRIMARY KEY,
    nombres TEXT NOT NULL,
    apellidos TEXT NOT NULL,
    tipo_vinculo TEXT,
    fecha_ingreso DATE,
    estado_actual TEXT NOT NULL CHECK (estado_actual IN ('TRABAJA','NO_TRABAJA')),
    correo_canal_interno TEXT,
    sueldo_mensual NUMERIC(12,2) CHECK (sueldo_mensual >= 0),
    moneda_sueldo TEXT NOT NULL DEFAULT 'PEN' CHECK (moneda_sueldo IN ('PEN','USD'))
);

CREATE TABLE trabajador_roles (
    codigo_trabajador TEXT NOT NULL,
    codigo_rol TEXT NOT NULL,
    fecha_desde DATE NOT NULL,
    fecha_hasta DATE,
    es_principal INTEGER NOT NULL DEFAULT 0 CHECK (es_principal IN (0,1)),
    PRIMARY KEY (codigo_trabajador, codigo_rol, fecha_desde),
    FOREIGN KEY (codigo_trabajador) REFERENCES trabajadores(codigo_trabajador),
    FOREIGN KEY (codigo_rol) REFERENCES roles(codigo_rol)
);

CREATE UNIQUE INDEX ux_trabajador_rol_principal_activo
ON trabajador_roles(codigo_trabajador)
WHERE es_principal = 1 AND fecha_hasta IS NULL;

CREATE TABLE responsabilidades (
    id_responsabilidad INTEGER PRIMARY KEY,
    descripcion TEXT NOT NULL UNIQUE
);

CREATE TABLE rol_responsabilidades (
    codigo_rol TEXT NOT NULL,
    id_responsabilidad INTEGER NOT NULL,
    PRIMARY KEY (codigo_rol, id_responsabilidad),
    FOREIGN KEY (codigo_rol) REFERENCES roles(codigo_rol),
    FOREIGN KEY (id_responsabilidad) REFERENCES responsabilidades(id_responsabilidad)
);

CREATE TABLE tipos_documento_operativo (
    codigo_tipo_documento TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE rol_documentos (
    codigo_rol TEXT NOT NULL,
    codigo_tipo_documento TEXT NOT NULL,
    accion TEXT NOT NULL CHECK (accion IN ('GENERA','VALIDA')),
    PRIMARY KEY (codigo_rol, codigo_tipo_documento, accion),
    FOREIGN KEY (codigo_rol) REFERENCES roles(codigo_rol),
    FOREIGN KEY (codigo_tipo_documento) REFERENCES tipos_documento_operativo(codigo_tipo_documento)
);

CREATE TABLE rol_reemplazos (
    codigo_rol TEXT NOT NULL,
    codigo_trabajador_reemplazo TEXT NOT NULL,
    prioridad INTEGER NOT NULL DEFAULT 1,
    PRIMARY KEY (codigo_rol, codigo_trabajador_reemplazo),
    FOREIGN KEY (codigo_rol) REFERENCES roles(codigo_rol),
    FOREIGN KEY (codigo_trabajador_reemplazo) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE asistencias (
    id_asistencia INTEGER PRIMARY KEY,
    codigo_trabajador TEXT NOT NULL,
    fecha DATE NOT NULL,
    hora_entrada TIME,
    hora_salida TIME,
    estado TEXT,
    observaciones TEXT,
    UNIQUE (codigo_trabajador, fecha),
    FOREIGN KEY (codigo_trabajador) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE permisos_laborales (
    id_permiso INTEGER PRIMARY KEY,
    codigo_trabajador TEXT NOT NULL,
    tipo_permiso TEXT NOT NULL,
    fecha_inicio DATETIME NOT NULL,
    fecha_fin DATETIME NOT NULL,
    motivo TEXT,
    estado TEXT NOT NULL CHECK (estado IN ('SOLICITADO','APROBADO','RECHAZADO','CANCELADO')),
    aprobado_por TEXT,
    FOREIGN KEY (codigo_trabajador) REFERENCES trabajadores(codigo_trabajador),
    FOREIGN KEY (aprobado_por) REFERENCES trabajadores(codigo_trabajador),
    CHECK (fecha_fin >= fecha_inicio)
);

-- -------------------------
-- Proveedores
-- -------------------------
CREATE TABLE proveedores (
    codigo_proveedor TEXT PRIMARY KEY,
    razon_social_nombres TEXT NOT NULL,
    ruc_documento TEXT UNIQUE,
    tipo_proveedor TEXT NOT NULL CHECK (tipo_proveedor IN ('MATERIA_PRIMA','INSUMO','SERVICIO','EMPAQUE','TRANSPORTE','OTRO')),
    estado TEXT NOT NULL CHECK (estado IN ('ACTIVO','INACTIVO','EN_EVALUACION')),
    fecha_registro DATE,
    moneda_codigo TEXT,
    condiciones_compra TEXT,
    plazo_entrega_dias INTEGER,
    forma_pago_pactada TEXT,
    incoterm TEXT,
    nivel_criticidad TEXT CHECK (nivel_criticidad IN ('ALTO','MEDIO','BAJO')),
    observaciones TEXT,
    FOREIGN KEY (moneda_codigo) REFERENCES monedas(codigo)
);

CREATE TABLE proveedor_contactos (
    id_contacto INTEGER PRIMARY KEY,
    codigo_proveedor TEXT NOT NULL,
    nombre TEXT NOT NULL,
    telefono TEXT,
    correo TEXT,
    es_principal INTEGER NOT NULL DEFAULT 0 CHECK (es_principal IN (0,1)),
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor)
);

CREATE UNIQUE INDEX ux_proveedor_contacto_principal
ON proveedor_contactos(codigo_proveedor)
WHERE es_principal = 1;

CREATE TABLE proveedor_direcciones (
    id_direccion INTEGER PRIMARY KEY,
    codigo_proveedor TEXT NOT NULL,
    direccion TEXT,
    ciudad TEXT,
    pais_codigo TEXT,
    es_principal INTEGER NOT NULL DEFAULT 0 CHECK (es_principal IN (0,1)),
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor),
    FOREIGN KEY (pais_codigo) REFERENCES paises(codigo_iso2)
);

CREATE TABLE certificados (
    id_certificado INTEGER PRIMARY KEY,
    nombre TEXT NOT NULL,
    tipo_documento TEXT NOT NULL DEFAULT 'CERTIFICADO' CHECK (tipo_documento IN ('CERTIFICADO','HABILITANTE','OTRO')),
    organismo_emisor TEXT,
    descripcion TEXT
);

CREATE TABLE proveedor_certificados (
    id_proveedor_certificado INTEGER PRIMARY KEY,
    codigo_proveedor TEXT NOT NULL,
    id_certificado INTEGER NOT NULL,
    numero_certificado TEXT,
    fecha_emision DATE,
    fecha_vencimiento DATE,
    ubicacion_documento TEXT,
    UNIQUE (codigo_proveedor, id_certificado, numero_certificado),
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor),
    FOREIGN KEY (id_certificado) REFERENCES certificados(id_certificado)
);

-- -------------------------
-- Clientes
-- -------------------------
CREATE TABLE clientes (
    codigo_cliente TEXT PRIMARY KEY,
    razon_social TEXT NOT NULL,
    nombre_comercial TEXT,
    ruc_tax_id TEXT UNIQUE,
    tipo_cliente TEXT NOT NULL CHECK (tipo_cliente IN ('DISTRIBUIDOR','BOUTIQUE','BROKER','EMPRESA','CONSUMIDOR','OTRO')),
    estado TEXT NOT NULL CHECK (estado IN ('ACTIVO','INACTIVO','PROSPECTO')),
    mercado_pais_destino TEXT,
    moneda_habitual TEXT,
    condicion_pago TEXT,
    incoterm_habitual TEXT,
    canal_venta TEXT CHECK (canal_venta IN ('DIRECTO','BROKER','FERIA','DIGITAL','OTRO')),
    requisitos_particulares TEXT,
    responsable_comercial_interno TEXT,
    fecha_registro DATE,
    observaciones TEXT,
    FOREIGN KEY (mercado_pais_destino) REFERENCES paises(codigo_iso2),
    FOREIGN KEY (moneda_habitual) REFERENCES monedas(codigo),
    FOREIGN KEY (responsable_comercial_interno) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE cliente_contactos (
    id_contacto INTEGER PRIMARY KEY,
    codigo_cliente TEXT NOT NULL,
    nombre TEXT NOT NULL,
    correo TEXT,
    telefono TEXT,
    es_principal INTEGER NOT NULL DEFAULT 0 CHECK (es_principal IN (0,1)),
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente)
);

CREATE UNIQUE INDEX ux_cliente_contacto_principal
ON cliente_contactos(codigo_cliente)
WHERE es_principal = 1;

CREATE TABLE cliente_direcciones (
    id_direccion INTEGER PRIMARY KEY,
    codigo_cliente TEXT NOT NULL,
    tipo_direccion TEXT NOT NULL CHECK (tipo_direccion IN ('PRINCIPAL','FACTURACION','ENTREGA','OTRA')),
    direccion TEXT,
    ciudad TEXT,
    pais_codigo TEXT,
    es_vigente INTEGER NOT NULL DEFAULT 1 CHECK (es_vigente IN (0,1)),
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente),
    FOREIGN KEY (pais_codigo) REFERENCES paises(codigo_iso2)
);

CREATE TABLE cliente_fechas_importantes (
    id_fecha INTEGER PRIMARY KEY,
    codigo_cliente TEXT NOT NULL,
    tipo_evento TEXT NOT NULL CHECK (tipo_evento IN ('ANIVERSARIO','CUMPLEANOS','OTRO')),
    fecha DATE NOT NULL,
    descripcion TEXT,
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente)
);

-- -------------------------
-- Productos y ficha técnica
-- -------------------------
CREATE TABLE materias_primas (
    codigo_materia TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE,
    unidad_base TEXT,
    FOREIGN KEY (unidad_base) REFERENCES unidades_medida(codigo)
);

CREATE TABLE productos (
    codigo_producto TEXT PRIMARY KEY,
    nombre_comercial TEXT NOT NULL,
    familia_codigo TEXT,
    coleccion_temporada TEXT,
    estado TEXT NOT NULL CHECK (estado IN ('ACTIVO','DESCONTINUADO','DESARROLLO')),
    unidad_inventario TEXT NOT NULL,
    sku_interno TEXT UNIQUE,
    fecha_alta DATE,
    responsable_catalogo TEXT,
    FOREIGN KEY (familia_codigo) REFERENCES familias_producto(codigo),
    FOREIGN KEY (unidad_inventario) REFERENCES unidades_medida(codigo),
    FOREIGN KEY (responsable_catalogo) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE producto_composicion (
    codigo_producto TEXT NOT NULL,
    codigo_materia TEXT NOT NULL,
    porcentaje REAL NOT NULL CHECK (porcentaje >= 0 AND porcentaje <= 100),
    es_principal INTEGER NOT NULL DEFAULT 0 CHECK (es_principal IN (0,1)),
    PRIMARY KEY (codigo_producto, codigo_materia),
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto),
    FOREIGN KEY (codigo_materia) REFERENCES materias_primas(codigo_materia)
);

CREATE TABLE producto_ficha_tecnica (
    codigo_producto TEXT PRIMARY KEY,
    titulo_calibre_hilo TEXT,
    tejido_estructura TEXT,
    color_variante TEXT,
    dimensiones_medidas TEXT,
    peso_referencial REAL,
    unidad_peso TEXT,
    acabados TEXT,
    empaque TEXT,
    especificaciones_calidad TEXT,
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto),
    FOREIGN KEY (unidad_peso) REFERENCES unidades_medida(codigo)
);

CREATE TABLE producto_codigos_cliente (
    codigo_producto TEXT NOT NULL,
    codigo_cliente TEXT NOT NULL,
    codigo_externo_cliente TEXT NOT NULL,
    PRIMARY KEY (codigo_producto, codigo_cliente),
    UNIQUE (codigo_cliente, codigo_externo_cliente),
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto),
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente)
);

CREATE TABLE producto_documentos (
    id_documento INTEGER PRIMARY KEY,
    codigo_producto TEXT NOT NULL,
    tipo_documento TEXT NOT NULL CHECK (tipo_documento IN ('FICHA_TECNICA','FOTOGRAFIA','DOCUMENTO_CALIDAD','OTRO')),
    codigo_version TEXT,
    ubicacion_referencia TEXT,
    fecha_registro DATE,
    motivo_cambio TEXT,
    observaciones TEXT,
    responsable TEXT,
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto),
    FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE proveedor_productos (
    codigo_proveedor TEXT NOT NULL,
    codigo_producto TEXT NOT NULL,
    observaciones TEXT,
    PRIMARY KEY (codigo_proveedor, codigo_producto),
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor),
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto)
);

CREATE TABLE cliente_productos_interes (
    codigo_cliente TEXT NOT NULL,
    codigo_producto TEXT NOT NULL,
    observaciones TEXT,
    PRIMARY KEY (codigo_cliente, codigo_producto),
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente),
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto)
);

-- -------------------------
-- Compras / abastecimiento
-- -------------------------
CREATE TABLE compras (
    codigo_compra TEXT PRIMARY KEY,
    codigo_proveedor TEXT NOT NULL,
    fecha_compra DATE,
    moneda_codigo TEXT,
    estado TEXT,
    observaciones TEXT,
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor),
    FOREIGN KEY (moneda_codigo) REFERENCES monedas(codigo)
);

-- -------------------------
-- Inventario, lotes y trazabilidad
-- -------------------------
CREATE TABLE ubicaciones_inventario (
    codigo_ubicacion TEXT PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE,
    descripcion TEXT
);

CREATE TABLE lotes (
    codigo_lote TEXT PRIMARY KEY,
    tipo_lote TEXT NOT NULL CHECK (tipo_lote IN ('PRODUCTO_TERMINADO','MATERIA_PRIMA')),
    codigo_producto TEXT,
    codigo_materia TEXT,
    fecha_produccion_recepcion DATETIME,
    cantidad_inicial REAL NOT NULL CHECK (cantidad_inicial >= 0),
    unidad_codigo TEXT NOT NULL,
    estado TEXT NOT NULL CHECK (estado IN ('DISPONIBLE','RESERVADO','DESPACHADO','CUARENTENA','BLOQUEADO')),
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto),
    FOREIGN KEY (codigo_materia) REFERENCES materias_primas(codigo_materia),
    FOREIGN KEY (unidad_codigo) REFERENCES unidades_medida(codigo),
    CHECK (
        (tipo_lote = 'PRODUCTO_TERMINADO' AND codigo_producto IS NOT NULL AND codigo_materia IS NULL)
        OR
        (tipo_lote = 'MATERIA_PRIMA' AND codigo_producto IS NULL AND codigo_materia IS NOT NULL)
    )
);

CREATE TABLE lote_proveedores (
    codigo_lote TEXT NOT NULL,
    codigo_proveedor TEXT NOT NULL,
    PRIMARY KEY (codigo_lote, codigo_proveedor),
    FOREIGN KEY (codigo_lote) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor)
);

CREATE TABLE lote_relaciones (
    lote_destino TEXT NOT NULL,
    lote_origen TEXT NOT NULL,
    cantidad_usada REAL,
    unidad_codigo TEXT,
    PRIMARY KEY (lote_destino, lote_origen),
    FOREIGN KEY (lote_destino) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (lote_origen) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (unidad_codigo) REFERENCES unidades_medida(codigo),
    CHECK (lote_destino <> lote_origen)
);

CREATE TABLE inventario_saldos_iniciales (
    codigo_lote TEXT NOT NULL,
    codigo_ubicacion TEXT NOT NULL,
    cantidad_inicial REAL NOT NULL CHECK (cantidad_inicial >= 0),
    unidad_codigo TEXT NOT NULL,
    PRIMARY KEY (codigo_lote, codigo_ubicacion),
    FOREIGN KEY (codigo_lote) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (codigo_ubicacion) REFERENCES ubicaciones_inventario(codigo_ubicacion),
    FOREIGN KEY (unidad_codigo) REFERENCES unidades_medida(codigo)
);

CREATE TABLE movimientos_inventario (
    id_movimiento INTEGER PRIMARY KEY,
    fecha_hora DATETIME NOT NULL,
    tipo_movimiento TEXT NOT NULL,
    sentido TEXT NOT NULL CHECK (sentido IN ('ENTRADA','SALIDA')),
    codigo_lote TEXT NOT NULL,
    codigo_ubicacion TEXT NOT NULL,
    cantidad REAL NOT NULL CHECK (cantidad > 0),
    unidad_codigo TEXT NOT NULL,
    responsable TEXT,
    referencia TEXT,
    FOREIGN KEY (codigo_lote) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (codigo_ubicacion) REFERENCES ubicaciones_inventario(codigo_ubicacion),
    FOREIGN KEY (unidad_codigo) REFERENCES unidades_medida(codigo),
    FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE abastecimientos (
    id_abastecimiento INTEGER PRIMARY KEY,
    fecha DATE NOT NULL,
    codigo_proveedor TEXT NOT NULL,
    lote_origen TEXT,
    cantidad REAL NOT NULL CHECK (cantidad > 0),
    unidad_codigo TEXT NOT NULL,
    codigo_compra TEXT,
    estado TEXT,
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor),
    FOREIGN KEY (lote_origen) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (unidad_codigo) REFERENCES unidades_medida(codigo),
    FOREIGN KEY (codigo_compra) REFERENCES compras(codigo_compra)
);

-- -------------------------
-- Pedidos y reservas
-- -------------------------
CREATE TABLE pedidos (
    codigo_pedido TEXT PRIMARY KEY,
    fecha_hora_recepcion DATETIME NOT NULL,
    codigo_cliente TEXT NOT NULL,
    canal_ingreso TEXT NOT NULL CHECK (canal_ingreso IN ('CORREO','WHATSAPP','WEB','FERIA','BROKER','OTRO')),
    vendedor_responsable TEXT,
    moneda_codigo TEXT NOT NULL,
    condicion_pago TEXT,
    incoterm TEXT,
    fecha_entrega_prevista DATE,
    estado TEXT NOT NULL CHECK (estado IN ('COTIZADO','CONFIRMADO','EN_PRODUCCION','PREPARACION','DESPACHADO','ENTREGADO','CERRADO','CANCELADO')),
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente),
    FOREIGN KEY (vendedor_responsable) REFERENCES trabajadores(codigo_trabajador),
    FOREIGN KEY (moneda_codigo) REFERENCES monedas(codigo)
);

CREATE TABLE pedido_detalle (
    codigo_pedido TEXT NOT NULL,
    item INTEGER NOT NULL,
    codigo_producto TEXT NOT NULL,
    descripcion TEXT,
    cantidad REAL NOT NULL CHECK (cantidad > 0),
    unidad_codigo TEXT NOT NULL,
    precio_unitario REAL NOT NULL CHECK (precio_unitario >= 0),
    PRIMARY KEY (codigo_pedido, item),
    FOREIGN KEY (codigo_pedido) REFERENCES pedidos(codigo_pedido),
    FOREIGN KEY (codigo_producto) REFERENCES productos(codigo_producto),
    FOREIGN KEY (unidad_codigo) REFERENCES unidades_medida(codigo)
);

CREATE TABLE reservas_inventario (
    codigo_reserva TEXT PRIMARY KEY,
    codigo_pedido TEXT NOT NULL,
    item INTEGER NOT NULL,
    codigo_lote TEXT NOT NULL,
    codigo_ubicacion TEXT NOT NULL,
    cantidad REAL NOT NULL CHECK (cantidad > 0),
    estado TEXT NOT NULL CHECK (estado IN ('RESERVADA','LIBERADA','CONSUMIDA','CANCELADA')),
    FOREIGN KEY (codigo_pedido, item) REFERENCES pedido_detalle(codigo_pedido, item),
    FOREIGN KEY (codigo_lote) REFERENCES lotes(codigo_lote),
    FOREIGN KEY (codigo_ubicacion) REFERENCES ubicaciones_inventario(codigo_ubicacion)
);

CREATE TABLE despachos (
    codigo_despacho TEXT PRIMARY KEY,
    codigo_pedido TEXT NOT NULL,
    tipo_documento_comercial TEXT CHECK (tipo_documento_comercial IN ('COTIZACION','PROFORMA','FACTURA','OTRO')),
    numero_documento_comercial TEXT,
    guia_documento_despacho TEXT,
    transportista_agente TEXT,
    fecha_despacho DATETIME,
    fecha_entrega DATETIME,
    destino TEXT,
    pais_destino TEXT,
    conformidad_entrega TEXT CHECK (conformidad_entrega IN ('SI','NO','PENDIENTE')),
    responsable_cierre TEXT,
    FOREIGN KEY (codigo_pedido) REFERENCES pedidos(codigo_pedido),
    FOREIGN KEY (pais_destino) REFERENCES paises(codigo_iso2),
    FOREIGN KEY (responsable_cierre) REFERENCES trabajadores(codigo_trabajador)
);

-- -------------------------
-- Comprobantes y aplicación de pagos
-- -------------------------
CREATE TABLE comprobantes_pago (
    codigo_pago TEXT PRIMARY KEY,
    tipo_documento TEXT NOT NULL CHECK (tipo_documento IN ('FACTURA','BOLETA','RECIBO','NOTA_CREDITO','NOTA_DEBITO','VOUCHER','OTRO')),
    serie TEXT,
    numero TEXT,
    fecha_emision DATE,
    fecha_pago DATE,
    codigo_cliente TEXT,
    codigo_proveedor TEXT,
    rol_contraparte TEXT NOT NULL CHECK (rol_contraparte IN ('EMISOR','RECEPTOR')),
    estado TEXT NOT NULL CHECK (estado IN ('EMITIDO','PAGADO','PARCIAL','ANULADO','CONCILIADO')),
    concepto TEXT,
    base_imponible REAL CHECK (base_imponible >= 0),
    impuestos REAL CHECK (impuestos >= 0),
    monto_total REAL NOT NULL CHECK (monto_total >= 0),
    moneda_codigo TEXT NOT NULL,
    tipo_cambio REAL CHECK (tipo_cambio > 0),
    medio_pago TEXT CHECK (medio_pago IN ('TRANSFERENCIA','TARJETA','EFECTIVO','DEPOSITO','YAPE','OTRO')),
    cuenta_referencia_bancaria TEXT,
    responsable_registro TEXT,
    fecha_compra DATE,
    FOREIGN KEY (codigo_cliente) REFERENCES clientes(codigo_cliente),
    FOREIGN KEY (codigo_proveedor) REFERENCES proveedores(codigo_proveedor),
    FOREIGN KEY (moneda_codigo) REFERENCES monedas(codigo),
    FOREIGN KEY (responsable_registro) REFERENCES trabajadores(codigo_trabajador),
    CHECK (
        (codigo_cliente IS NOT NULL AND codigo_proveedor IS NULL)
        OR
        (codigo_cliente IS NULL AND codigo_proveedor IS NOT NULL)
    )
);

CREATE UNIQUE INDEX ux_comprobante_serie_numero
ON comprobantes_pago(tipo_documento, serie, numero)
WHERE serie IS NOT NULL AND numero IS NOT NULL;

CREATE TABLE aplicaciones_pago (
    id_aplicacion INTEGER PRIMARY KEY,
    codigo_pago TEXT NOT NULL,
    codigo_pedido TEXT,
    codigo_compra TEXT,
    monto_aplicado REAL NOT NULL CHECK (monto_aplicado > 0),
    fecha DATE NOT NULL,
    conciliado_por TEXT,
    FOREIGN KEY (codigo_pago) REFERENCES comprobantes_pago(codigo_pago),
    FOREIGN KEY (codigo_pedido) REFERENCES pedidos(codigo_pedido),
    FOREIGN KEY (codigo_compra) REFERENCES compras(codigo_compra),
    FOREIGN KEY (conciliado_por) REFERENCES trabajadores(codigo_trabajador),
    CHECK (
        (codigo_pedido IS NOT NULL AND codigo_compra IS NULL)
        OR
        (codigo_pedido IS NULL AND codigo_compra IS NOT NULL)
    )
);

-- -------------------------
-- Incidencias de registro (transversal)
-- -------------------------
CREATE TABLE incidencias_registro (
    id_incidencia INTEGER PRIMARY KEY,
    modulo TEXT NOT NULL CHECK (modulo IN ('PROVEEDOR','CLIENTE','PRODUCTO','PEDIDO','PAGO','INVENTARIO','RRHH')),
    codigo_registro TEXT NOT NULL,
    fecha DATETIME NOT NULL,
    descripcion TEXT NOT NULL,
    accion_realizada TEXT,
    responsable TEXT,
    estado TEXT,
    FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador)
);

-- -------------------------
-- Reportes de incidentes (accidentes / eventos / observaciones)
-- -------------------------
CREATE TABLE reportes_incidentes (
    id_incidente INTEGER PRIMARY KEY,
    codigo_incidente TEXT NOT NULL UNIQUE,
    modulo TEXT NOT NULL DEFAULT 'SEGURIDAD',
    tipo_incidente TEXT NOT NULL DEFAULT 'OBSERVADO',
    fecha_incidente DATETIME NOT NULL DEFAULT (datetime('now','localtime')),
    descripcion TEXT NOT NULL,
    accion_realizada TEXT,
    responsable TEXT,
    estado TEXT NOT NULL DEFAULT 'OBSERVADO',
    FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador)
);

-- -------------------------
-- Control documental de los 7 formatos maestros
-- -------------------------
CREATE TABLE documentos_maestros (
    codigo_formato TEXT PRIMARY KEY,
    nombre TEXT NOT NULL,
    version_actual TEXT NOT NULL,
    fecha_vigencia DATE,
    responsable TEXT,
    FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador)
);

CREATE TABLE documento_cambios (
    id_cambio INTEGER PRIMARY KEY,
    codigo_formato TEXT NOT NULL,
    version TEXT NOT NULL,
    fecha DATE NOT NULL,
    descripcion_cambio TEXT NOT NULL,
    responsable TEXT,
    aprobo TEXT,
    FOREIGN KEY (codigo_formato) REFERENCES documentos_maestros(codigo_formato),
    FOREIGN KEY (responsable) REFERENCES trabajadores(codigo_trabajador),
    FOREIGN KEY (aprobo) REFERENCES trabajadores(codigo_trabajador)
);

-- -------------------------
-- Vistas para datos derivados (evitan redundancia)
-- -------------------------
CREATE VIEW vw_pedido_detalle AS
SELECT
    d.codigo_pedido,
    d.item,
    d.codigo_producto,
    p.nombre_comercial AS producto,
    d.descripcion,
    d.cantidad,
    d.unidad_codigo,
    d.precio_unitario,
    ROUND(d.cantidad * d.precio_unitario, 2) AS subtotal
FROM pedido_detalle d
JOIN productos p ON p.codigo_producto = d.codigo_producto;

CREATE VIEW vw_comprobantes_saldo AS
SELECT
    c.codigo_pago,
    c.monto_total,
    COALESCE(SUM(a.monto_aplicado), 0) AS monto_aplicado,
    ROUND(c.monto_total - COALESCE(SUM(a.monto_aplicado), 0), 2) AS saldo
FROM comprobantes_pago c
LEFT JOIN aplicaciones_pago a ON a.codigo_pago = c.codigo_pago
GROUP BY c.codigo_pago, c.monto_total;

CREATE VIEW vw_existencias AS
WITH movimientos AS (
    SELECT
        codigo_lote,
        codigo_ubicacion,
        SUM(CASE WHEN sentido = 'ENTRADA' THEN cantidad ELSE 0 END) AS entradas,
        SUM(CASE WHEN sentido = 'SALIDA' THEN cantidad ELSE 0 END) AS salidas
    FROM movimientos_inventario
    GROUP BY codigo_lote, codigo_ubicacion
)
SELECT
    si.codigo_lote,
    l.codigo_producto,
    l.codigo_materia,
    si.codigo_ubicacion,
    si.cantidad_inicial AS stock_inicial,
    COALESCE(m.entradas, 0) AS entradas,
    COALESCE(m.salidas, 0) AS salidas,
    si.cantidad_inicial + COALESCE(m.entradas, 0) - COALESCE(m.salidas, 0) AS stock_actual,
    si.unidad_codigo AS unidad,
    l.estado
FROM inventario_saldos_iniciales si
JOIN lotes l ON l.codigo_lote = si.codigo_lote
LEFT JOIN movimientos m
    ON m.codigo_lote = si.codigo_lote
   AND m.codigo_ubicacion = si.codigo_ubicacion;

CREATE VIEW vw_maestro_trabajadores AS
SELECT
    t.codigo_trabajador,
    t.nombres,
    t.apellidos,
    r.codigo_rol,
    c.nombre AS cargo,
    a.nombre AS area,
    t.tipo_vinculo,
    t.fecha_ingreso,
    t.estado_actual,
    t.correo_canal_interno
FROM trabajadores t
LEFT JOIN trabajador_roles tr
    ON tr.codigo_trabajador = t.codigo_trabajador
   AND tr.es_principal = 1
   AND tr.fecha_hasta IS NULL
LEFT JOIN roles r ON r.codigo_rol = tr.codigo_rol
LEFT JOIN cargos c ON c.codigo_cargo = r.codigo_cargo
LEFT JOIN areas a ON a.codigo_area = r.codigo_area;

CREATE VIEW vw_trazabilidad_lotes AS
SELECT
    lf.codigo_lote AS lote_final,
    lf.codigo_producto,
    lo.codigo_lote AS lote_origen,
    lo.codigo_materia,
    lr.cantidad_usada,
    lr.unidad_codigo,
    lp.codigo_proveedor
FROM lote_relaciones lr
JOIN lotes lf ON lf.codigo_lote = lr.lote_destino
JOIN lotes lo ON lo.codigo_lote = lr.lote_origen
LEFT JOIN lote_proveedores lp ON lp.codigo_lote = lo.codigo_lote;

CREATE VIEW vw_historial_cliente_pedidos AS
SELECT
    p.codigo_cliente,
    DATE(p.fecha_hora_recepcion) AS fecha,
    p.codigo_pedido,
    d.codigo_producto,
    pr.nombre_comercial AS producto,
    d.cantidad,
    des.pais_destino AS codigo_pais,
    GROUP_CONCAT(DISTINCT ap.codigo_pago) AS codigos_pago,
    p.estado
FROM pedidos p
JOIN pedido_detalle d ON d.codigo_pedido = p.codigo_pedido
JOIN productos pr ON pr.codigo_producto = d.codigo_producto
LEFT JOIN despachos des ON des.codigo_pedido = p.codigo_pedido
LEFT JOIN aplicaciones_pago ap ON ap.codigo_pedido = p.codigo_pedido
GROUP BY p.codigo_cliente, DATE(p.fecha_hora_recepcion), p.codigo_pedido,
         d.item, d.codigo_producto, pr.nombre_comercial, d.cantidad,
         des.pais_destino, p.estado;

CREATE VIEW vw_lote_destinos AS
SELECT DISTINCT
    r.codigo_lote,
    r.codigo_pedido,
    p.codigo_cliente,
    c.razon_social AS cliente,
    p.estado AS estado_pedido
FROM reservas_inventario r
JOIN pedidos p ON p.codigo_pedido = r.codigo_pedido
JOIN clientes c ON c.codigo_cliente = p.codigo_cliente;

CREATE VIEW vw_lote_ubicaciones_actuales AS
SELECT
    codigo_lote,
    codigo_ubicacion,
    stock_actual,
    unidad,
    estado
FROM vw_existencias
WHERE stock_actual > 0;

-- -------------------------
-- Datos de catálogo tomados directamente de los formatos
-- -------------------------
INSERT INTO monedas(codigo, nombre) VALUES
('PEN','Sol peruano'),
('USD','Dólar estadounidense'),
('OTRO','Otra moneda');

INSERT INTO unidades_medida(codigo, nombre) VALUES
('UNIDAD','Unidad'),
('PIEZA','Pieza'),
('KG','Kilogramo'),
('OTRO','Otra unidad');

INSERT INTO familias_producto(codigo, nombre) VALUES
('PASHMINAS','Pashminas'),
('RUANAS','Ruanas'),
('ACCESORIOS','Accesorios'),
('OTRO','Otro');

INSERT INTO materias_primas(codigo_materia, nombre, unidad_base) VALUES
('ALPACA','Alpaca','KG'),
('BABY_ALPACA','Baby Alpaca','KG'),
('MEZCLA','Mezcla','KG'),
('OTRO','Otro','KG');

INSERT INTO documentos_maestros(codigo_formato, nombre, version_actual) VALUES
('TRZ-PRO-001','Formato maestro de proveedores','1.0'),
('TRZ-CLI-001','Formato maestro de clientes','1.0'),
('TRZ-PRD-001','Formato maestro de productos terminados','1.0'),
('TRZ-PED-001','Formato de gestión de pedidos','1.0'),
('TRZ-PAG-001','Formato de comprobantes de pago','1.0'),
('TRZ-INV-001','Formato de control de inventario y lotes','1.0'),
('TRZ-RRHH-001','Formato de personal, cargos y roles','1.0');

COMMIT;
