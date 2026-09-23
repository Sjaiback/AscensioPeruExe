--
-- PostgreSQL database dump
--

\restrict YPvIgdeQE1aHYytKcT4kcYn3oFmZzyGJ71DH3fwkefVPNc7hg1gfjkB7HLikXh1

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: abastecimientos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.abastecimientos (
    id_abastecimiento integer NOT NULL,
    fecha date NOT NULL,
    codigo_proveedor text NOT NULL,
    lote_origen text,
    cantidad double precision,
    unidad_codigo text NOT NULL,
    codigo_compra text,
    estado text,
    CONSTRAINT abastecimientos_cantidad_check CHECK ((cantidad > (0)::double precision))
);


ALTER TABLE public.abastecimientos OWNER TO postgres;

--
-- Name: abastecimientos_id_abastecimiento_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.abastecimientos_id_abastecimiento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.abastecimientos_id_abastecimiento_seq OWNER TO postgres;

--
-- Name: abastecimientos_id_abastecimiento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.abastecimientos_id_abastecimiento_seq OWNED BY public.abastecimientos.id_abastecimiento;


--
-- Name: aplicaciones_pago; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.aplicaciones_pago (
    id_aplicacion integer NOT NULL,
    codigo_pago text NOT NULL,
    codigo_pedido text,
    codigo_compra text,
    monto_aplicado double precision,
    fecha date NOT NULL,
    conciliado_por text,
    CONSTRAINT aplicaciones_pago_check CHECK ((((codigo_pedido IS NOT NULL) AND (codigo_compra IS NULL)) OR ((codigo_pedido IS NULL) AND (codigo_compra IS NOT NULL)))),
    CONSTRAINT aplicaciones_pago_monto_aplicado_check CHECK ((monto_aplicado > (0)::double precision))
);


ALTER TABLE public.aplicaciones_pago OWNER TO postgres;

--
-- Name: aplicaciones_pago_id_aplicacion_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.aplicaciones_pago_id_aplicacion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.aplicaciones_pago_id_aplicacion_seq OWNER TO postgres;

--
-- Name: aplicaciones_pago_id_aplicacion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.aplicaciones_pago_id_aplicacion_seq OWNED BY public.aplicaciones_pago.id_aplicacion;


--
-- Name: areas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.areas (
    codigo_area text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.areas OWNER TO postgres;

--
-- Name: asistencias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.asistencias (
    id_asistencia integer NOT NULL,
    codigo_trabajador text NOT NULL,
    fecha date NOT NULL,
    hora_entrada time without time zone,
    hora_salida time without time zone,
    estado text,
    observaciones text
);


ALTER TABLE public.asistencias OWNER TO postgres;

--
-- Name: asistencias_id_asistencia_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.asistencias_id_asistencia_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.asistencias_id_asistencia_seq OWNER TO postgres;

--
-- Name: asistencias_id_asistencia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.asistencias_id_asistencia_seq OWNED BY public.asistencias.id_asistencia;


--
-- Name: cargos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cargos (
    codigo_cargo text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.cargos OWNER TO postgres;

--
-- Name: certificados; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.certificados (
    id_certificado integer NOT NULL,
    nombre text NOT NULL,
    tipo_documento text DEFAULT 'CERTIFICADO'::text NOT NULL,
    organismo_emisor text,
    descripcion text,
    CONSTRAINT certificados_tipo_documento_check CHECK ((tipo_documento = ANY (ARRAY['CERTIFICADO'::text, 'HABILITANTE'::text, 'OTRO'::text])))
);


ALTER TABLE public.certificados OWNER TO postgres;

--
-- Name: certificados_id_certificado_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.certificados_id_certificado_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.certificados_id_certificado_seq OWNER TO postgres;

--
-- Name: certificados_id_certificado_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.certificados_id_certificado_seq OWNED BY public.certificados.id_certificado;


--
-- Name: cliente_contactos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cliente_contactos (
    id_contacto integer NOT NULL,
    codigo_cliente text NOT NULL,
    nombre text NOT NULL,
    correo text,
    telefono text,
    es_principal integer DEFAULT 0,
    CONSTRAINT cliente_contactos_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1])))
);


ALTER TABLE public.cliente_contactos OWNER TO postgres;

--
-- Name: cliente_contactos_id_contacto_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cliente_contactos_id_contacto_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cliente_contactos_id_contacto_seq OWNER TO postgres;

--
-- Name: cliente_contactos_id_contacto_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cliente_contactos_id_contacto_seq OWNED BY public.cliente_contactos.id_contacto;


--
-- Name: cliente_direcciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cliente_direcciones (
    id_direccion integer NOT NULL,
    codigo_cliente text NOT NULL,
    tipo_direccion text NOT NULL,
    direccion text,
    ciudad text,
    pais_codigo text,
    es_vigente integer DEFAULT 1,
    CONSTRAINT cliente_direcciones_es_vigente_check CHECK ((es_vigente = ANY (ARRAY[0, 1]))),
    CONSTRAINT cliente_direcciones_tipo_direccion_check CHECK ((tipo_direccion = ANY (ARRAY['PRINCIPAL'::text, 'FACTURACION'::text, 'ENTREGA'::text, 'OTRA'::text])))
);


ALTER TABLE public.cliente_direcciones OWNER TO postgres;

--
-- Name: cliente_direcciones_id_direccion_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cliente_direcciones_id_direccion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cliente_direcciones_id_direccion_seq OWNER TO postgres;

--
-- Name: cliente_direcciones_id_direccion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cliente_direcciones_id_direccion_seq OWNED BY public.cliente_direcciones.id_direccion;


--
-- Name: cliente_fechas_importantes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cliente_fechas_importantes (
    id_fecha integer NOT NULL,
    codigo_cliente text NOT NULL,
    tipo_evento text NOT NULL,
    fecha date NOT NULL,
    descripcion text,
    CONSTRAINT cliente_fechas_importantes_tipo_evento_check CHECK ((tipo_evento = ANY (ARRAY['ANIVERSARIO'::text, 'CUMPLEANOS'::text, 'OTRO'::text])))
);


ALTER TABLE public.cliente_fechas_importantes OWNER TO postgres;

--
-- Name: cliente_fechas_importantes_id_fecha_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cliente_fechas_importantes_id_fecha_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cliente_fechas_importantes_id_fecha_seq OWNER TO postgres;

--
-- Name: cliente_fechas_importantes_id_fecha_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cliente_fechas_importantes_id_fecha_seq OWNED BY public.cliente_fechas_importantes.id_fecha;


--
-- Name: cliente_productos_interes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cliente_productos_interes (
    codigo_cliente text NOT NULL,
    codigo_producto text NOT NULL,
    observaciones text
);


ALTER TABLE public.cliente_productos_interes OWNER TO postgres;

--
-- Name: clientes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clientes (
    codigo_cliente text NOT NULL,
    razon_social text NOT NULL,
    nombre_comercial text,
    ruc_tax_id text,
    tipo_cliente text NOT NULL,
    estado text NOT NULL,
    mercado_pais_destino text,
    moneda_habitual text,
    condicion_pago text,
    incoterm_habitual text,
    canal_venta text,
    requisitos_particulares text,
    responsable_comercial_interno text,
    fecha_registro date,
    observaciones text,
    CONSTRAINT clientes_canal_venta_check CHECK ((canal_venta = ANY (ARRAY['DIRECTO'::text, 'BROKER'::text, 'FERIA'::text, 'DIGITAL'::text, 'OTRO'::text]))),
    CONSTRAINT clientes_estado_check CHECK ((estado = ANY (ARRAY['ACTIVO'::text, 'INACTIVO'::text, 'PROSPECTO'::text]))),
    CONSTRAINT clientes_tipo_cliente_check CHECK ((tipo_cliente = ANY (ARRAY['DISTRIBUIDOR'::text, 'BOUTIQUE'::text, 'BROKER'::text, 'EMPRESA'::text, 'CONSUMIDOR'::text, 'OTRO'::text])))
);


ALTER TABLE public.clientes OWNER TO postgres;

--
-- Name: compras; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.compras (
    codigo_compra text NOT NULL,
    codigo_proveedor text NOT NULL,
    fecha_compra date,
    moneda_codigo text,
    estado text,
    observaciones text
);


ALTER TABLE public.compras OWNER TO postgres;

--
-- Name: comprobantes_pago; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.comprobantes_pago (
    codigo_pago text NOT NULL,
    tipo_documento text NOT NULL,
    serie text,
    numero text,
    fecha_emision date,
    fecha_pago date,
    codigo_cliente text,
    codigo_proveedor text,
    rol_contraparte text NOT NULL,
    estado text NOT NULL,
    concepto text,
    base_imponible double precision,
    impuestos double precision,
    monto_total double precision,
    moneda_codigo text NOT NULL,
    tipo_cambio double precision,
    medio_pago text,
    cuenta_referencia_bancaria text,
    responsable_registro text,
    fecha_compra date,
    CONSTRAINT comprobantes_pago_base_imponible_check CHECK ((base_imponible >= (0)::double precision)),
    CONSTRAINT comprobantes_pago_check CHECK ((((codigo_cliente IS NOT NULL) AND (codigo_proveedor IS NULL)) OR ((codigo_cliente IS NULL) AND (codigo_proveedor IS NOT NULL)))),
    CONSTRAINT comprobantes_pago_estado_check CHECK ((estado = ANY (ARRAY['EMITIDO'::text, 'PAGADO'::text, 'PARCIAL'::text, 'ANULADO'::text, 'CONCILIADO'::text]))),
    CONSTRAINT comprobantes_pago_impuestos_check CHECK ((impuestos >= (0)::double precision)),
    CONSTRAINT comprobantes_pago_medio_pago_check CHECK ((medio_pago = ANY (ARRAY['TRANSFERENCIA'::text, 'TARJETA'::text, 'EFECTIVO'::text, 'DEPOSITO'::text, 'YAPE'::text, 'OTRO'::text]))),
    CONSTRAINT comprobantes_pago_monto_total_check CHECK ((monto_total >= (0)::double precision)),
    CONSTRAINT comprobantes_pago_rol_contraparte_check CHECK ((rol_contraparte = ANY (ARRAY['EMISOR'::text, 'RECEPTOR'::text]))),
    CONSTRAINT comprobantes_pago_tipo_cambio_check CHECK ((tipo_cambio > (0)::double precision)),
    CONSTRAINT comprobantes_pago_tipo_documento_check CHECK ((tipo_documento = ANY (ARRAY['FACTURA'::text, 'BOLETA'::text, 'RECIBO'::text, 'NOTA_CREDITO'::text, 'NOTA_DEBITO'::text, 'VOUCHER'::text, 'OTRO'::text])))
);


ALTER TABLE public.comprobantes_pago OWNER TO postgres;

--
-- Name: despachos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.despachos (
    codigo_despacho text NOT NULL,
    codigo_pedido text NOT NULL,
    tipo_documento_comercial text,
    numero_documento_comercial text,
    guia_documento_despacho text,
    transportista_agente text,
    fecha_despacho timestamp without time zone,
    fecha_entrega timestamp without time zone,
    destino text,
    pais_destino text,
    conformidad_entrega text,
    responsable_cierre text,
    CONSTRAINT despachos_conformidad_entrega_check CHECK ((conformidad_entrega = ANY (ARRAY['SI'::text, 'NO'::text, 'PENDIENTE'::text]))),
    CONSTRAINT despachos_tipo_documento_comercial_check CHECK ((tipo_documento_comercial = ANY (ARRAY['COTIZACION'::text, 'PROFORMA'::text, 'FACTURA'::text, 'OTRO'::text])))
);


ALTER TABLE public.despachos OWNER TO postgres;

--
-- Name: documento_cambios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.documento_cambios (
    id_cambio integer NOT NULL,
    codigo_formato text NOT NULL,
    version text NOT NULL,
    fecha date NOT NULL,
    descripcion_cambio text NOT NULL,
    responsable text,
    aprobo text
);


ALTER TABLE public.documento_cambios OWNER TO postgres;

--
-- Name: documento_cambios_id_cambio_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.documento_cambios_id_cambio_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.documento_cambios_id_cambio_seq OWNER TO postgres;

--
-- Name: documento_cambios_id_cambio_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.documento_cambios_id_cambio_seq OWNED BY public.documento_cambios.id_cambio;


--
-- Name: documentos_maestros; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.documentos_maestros (
    codigo_formato text NOT NULL,
    nombre text NOT NULL,
    version_actual text NOT NULL,
    fecha_vigencia date,
    responsable text
);


ALTER TABLE public.documentos_maestros OWNER TO postgres;

--
-- Name: familias_producto; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.familias_producto (
    codigo text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.familias_producto OWNER TO postgres;

--
-- Name: incidencias_registro; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.incidencias_registro (
    id_incidencia integer NOT NULL,
    modulo text NOT NULL,
    codigo_registro text NOT NULL,
    fecha timestamp without time zone NOT NULL,
    descripcion text NOT NULL,
    accion_realizada text,
    responsable text,
    estado text,
    CONSTRAINT incidencias_registro_modulo_check CHECK ((modulo = ANY (ARRAY['PROVEEDOR'::text, 'CLIENTE'::text, 'PRODUCTO'::text, 'PEDIDO'::text, 'PAGO'::text, 'INVENTARIO'::text, 'RRHH'::text])))
);


ALTER TABLE public.incidencias_registro OWNER TO postgres;

--
-- Name: incidencias_registro_id_incidencia_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.incidencias_registro_id_incidencia_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.incidencias_registro_id_incidencia_seq OWNER TO postgres;

--
-- Name: incidencias_registro_id_incidencia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.incidencias_registro_id_incidencia_seq OWNED BY public.incidencias_registro.id_incidencia;


--
-- Name: inventario_saldos_iniciales; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.inventario_saldos_iniciales (
    codigo_lote text NOT NULL,
    codigo_ubicacion text NOT NULL,
    cantidad_inicial double precision,
    unidad_codigo text NOT NULL,
    CONSTRAINT inventario_saldos_iniciales_cantidad_inicial_check CHECK ((cantidad_inicial >= (0)::double precision))
);


ALTER TABLE public.inventario_saldos_iniciales OWNER TO postgres;

--
-- Name: lote_proveedores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lote_proveedores (
    codigo_lote text NOT NULL,
    codigo_proveedor text NOT NULL
);


ALTER TABLE public.lote_proveedores OWNER TO postgres;

--
-- Name: lote_relaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lote_relaciones (
    lote_destino text NOT NULL,
    lote_origen text NOT NULL,
    cantidad_usada double precision,
    unidad_codigo text,
    CONSTRAINT lote_relaciones_check CHECK ((lote_destino <> lote_origen))
);


ALTER TABLE public.lote_relaciones OWNER TO postgres;

--
-- Name: lotes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lotes (
    codigo_lote text NOT NULL,
    tipo_lote text NOT NULL,
    codigo_producto text,
    codigo_materia text,
    fecha_produccion_recepcion timestamp without time zone,
    cantidad_inicial double precision,
    unidad_codigo text NOT NULL,
    estado text NOT NULL,
    CONSTRAINT lotes_cantidad_inicial_check CHECK ((cantidad_inicial >= (0)::double precision)),
    CONSTRAINT lotes_check CHECK ((((tipo_lote = 'PRODUCTO_TERMINADO'::text) AND (codigo_producto IS NOT NULL) AND (codigo_materia IS NULL)) OR ((tipo_lote = 'MATERIA_PRIMA'::text) AND (codigo_producto IS NULL) AND (codigo_materia IS NOT NULL)))),
    CONSTRAINT lotes_estado_check CHECK ((estado = ANY (ARRAY['DISPONIBLE'::text, 'RESERVADO'::text, 'DESPACHADO'::text, 'CUARENTENA'::text, 'BLOQUEADO'::text]))),
    CONSTRAINT lotes_tipo_lote_check CHECK ((tipo_lote = ANY (ARRAY['PRODUCTO_TERMINADO'::text, 'MATERIA_PRIMA'::text])))
);


ALTER TABLE public.lotes OWNER TO postgres;

--
-- Name: materias_primas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.materias_primas (
    codigo_materia text NOT NULL,
    nombre text NOT NULL,
    unidad_base text
);


ALTER TABLE public.materias_primas OWNER TO postgres;

--
-- Name: monedas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.monedas (
    codigo text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.monedas OWNER TO postgres;

--
-- Name: movimientos_inventario; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.movimientos_inventario (
    id_movimiento integer NOT NULL,
    fecha_hora timestamp without time zone NOT NULL,
    tipo_movimiento text NOT NULL,
    sentido text NOT NULL,
    codigo_lote text NOT NULL,
    codigo_ubicacion text NOT NULL,
    cantidad double precision,
    unidad_codigo text NOT NULL,
    responsable text,
    referencia text,
    CONSTRAINT movimientos_inventario_cantidad_check CHECK ((cantidad > (0)::double precision)),
    CONSTRAINT movimientos_inventario_sentido_check CHECK ((sentido = ANY (ARRAY['ENTRADA'::text, 'SALIDA'::text])))
);


ALTER TABLE public.movimientos_inventario OWNER TO postgres;

--
-- Name: movimientos_inventario_id_movimiento_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.movimientos_inventario_id_movimiento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.movimientos_inventario_id_movimiento_seq OWNER TO postgres;

--
-- Name: movimientos_inventario_id_movimiento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.movimientos_inventario_id_movimiento_seq OWNED BY public.movimientos_inventario.id_movimiento;


--
-- Name: paises; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.paises (
    codigo_iso2 text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.paises OWNER TO postgres;

--
-- Name: pedido_detalle; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedido_detalle (
    codigo_pedido text NOT NULL,
    item integer NOT NULL,
    codigo_producto text NOT NULL,
    descripcion text,
    cantidad double precision,
    unidad_codigo text NOT NULL,
    precio_unitario double precision,
    CONSTRAINT pedido_detalle_cantidad_check CHECK ((cantidad > (0)::double precision)),
    CONSTRAINT pedido_detalle_precio_unitario_check CHECK ((precio_unitario >= (0)::double precision))
);


ALTER TABLE public.pedido_detalle OWNER TO postgres;

--
-- Name: pedidos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.pedidos (
    codigo_pedido text NOT NULL,
    fecha_hora_recepcion timestamp without time zone NOT NULL,
    codigo_cliente text NOT NULL,
    canal_ingreso text NOT NULL,
    vendedor_responsable text,
    moneda_codigo text NOT NULL,
    condicion_pago text,
    incoterm text,
    fecha_entrega_prevista date,
    estado text NOT NULL,
    CONSTRAINT pedidos_canal_ingreso_check CHECK ((canal_ingreso = ANY (ARRAY['CORREO'::text, 'WHATSAPP'::text, 'WEB'::text, 'FERIA'::text, 'BROKER'::text, 'OTRO'::text]))),
    CONSTRAINT pedidos_estado_check CHECK ((estado = ANY (ARRAY['COTIZADO'::text, 'CONFIRMADO'::text, 'EN_PRODUCCION'::text, 'PREPARACION'::text, 'DESPACHADO'::text, 'ENTREGADO'::text, 'CERRADO'::text, 'CANCELADO'::text])))
);


ALTER TABLE public.pedidos OWNER TO postgres;

--
-- Name: permisos_laborales; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.permisos_laborales (
    id_permiso integer NOT NULL,
    codigo_trabajador text NOT NULL,
    tipo_permiso text NOT NULL,
    fecha_inicio timestamp without time zone NOT NULL,
    fecha_fin timestamp without time zone NOT NULL,
    motivo text,
    estado text NOT NULL,
    aprobado_por text,
    CONSTRAINT permisos_laborales_check CHECK ((fecha_fin >= fecha_inicio)),
    CONSTRAINT permisos_laborales_estado_check CHECK ((estado = ANY (ARRAY['SOLICITADO'::text, 'APROBADO'::text, 'RECHAZADO'::text, 'CANCELADO'::text])))
);


ALTER TABLE public.permisos_laborales OWNER TO postgres;

--
-- Name: permisos_laborales_id_permiso_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.permisos_laborales_id_permiso_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.permisos_laborales_id_permiso_seq OWNER TO postgres;

--
-- Name: permisos_laborales_id_permiso_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.permisos_laborales_id_permiso_seq OWNED BY public.permisos_laborales.id_permiso;


--
-- Name: producto_codigos_cliente; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.producto_codigos_cliente (
    codigo_producto text NOT NULL,
    codigo_cliente text NOT NULL,
    codigo_externo_cliente text NOT NULL
);


ALTER TABLE public.producto_codigos_cliente OWNER TO postgres;

--
-- Name: producto_composicion; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.producto_composicion (
    codigo_producto text NOT NULL,
    codigo_materia text NOT NULL,
    porcentaje double precision,
    es_principal integer DEFAULT 0,
    CONSTRAINT producto_composicion_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1]))),
    CONSTRAINT producto_composicion_porcentaje_check CHECK (((porcentaje >= (0)::double precision) AND (porcentaje <= (100)::double precision)))
);


ALTER TABLE public.producto_composicion OWNER TO postgres;

--
-- Name: producto_documentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.producto_documentos (
    id_documento integer NOT NULL,
    codigo_producto text NOT NULL,
    tipo_documento text NOT NULL,
    codigo_version text,
    ubicacion_referencia text,
    fecha_registro date,
    motivo_cambio text,
    observaciones text,
    responsable text,
    CONSTRAINT producto_documentos_tipo_documento_check CHECK ((tipo_documento = ANY (ARRAY['FICHA_TECNICA'::text, 'FOTOGRAFIA'::text, 'DOCUMENTO_CALIDAD'::text, 'OTRO'::text])))
);


ALTER TABLE public.producto_documentos OWNER TO postgres;

--
-- Name: producto_documentos_id_documento_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.producto_documentos_id_documento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.producto_documentos_id_documento_seq OWNER TO postgres;

--
-- Name: producto_documentos_id_documento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.producto_documentos_id_documento_seq OWNED BY public.producto_documentos.id_documento;


--
-- Name: producto_ficha_tecnica; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.producto_ficha_tecnica (
    codigo_producto text NOT NULL,
    titulo_calibre_hilo text,
    tejido_estructura text,
    color_variante text,
    dimensiones_medidas text,
    peso_referencial double precision,
    unidad_peso text,
    acabados text,
    empaque text,
    especificaciones_calidad text
);


ALTER TABLE public.producto_ficha_tecnica OWNER TO postgres;

--
-- Name: productos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.productos (
    codigo_producto text NOT NULL,
    nombre_comercial text NOT NULL,
    familia_codigo text,
    coleccion_temporada text,
    estado text NOT NULL,
    unidad_inventario text NOT NULL,
    sku_interno text,
    fecha_alta date,
    responsable_catalogo text,
    CONSTRAINT productos_estado_check CHECK ((estado = ANY (ARRAY['ACTIVO'::text, 'DESCONTINUADO'::text, 'DESARROLLO'::text])))
);


ALTER TABLE public.productos OWNER TO postgres;

--
-- Name: proveedor_certificados; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.proveedor_certificados (
    id_proveedor_certificado integer NOT NULL,
    codigo_proveedor text NOT NULL,
    id_certificado integer,
    numero_certificado text,
    fecha_emision date,
    fecha_vencimiento date,
    ubicacion_documento text
);


ALTER TABLE public.proveedor_certificados OWNER TO postgres;

--
-- Name: proveedor_certificados_id_proveedor_certificado_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.proveedor_certificados_id_proveedor_certificado_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.proveedor_certificados_id_proveedor_certificado_seq OWNER TO postgres;

--
-- Name: proveedor_certificados_id_proveedor_certificado_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.proveedor_certificados_id_proveedor_certificado_seq OWNED BY public.proveedor_certificados.id_proveedor_certificado;


--
-- Name: proveedor_contactos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.proveedor_contactos (
    id_contacto integer NOT NULL,
    codigo_proveedor text NOT NULL,
    nombre text NOT NULL,
    telefono text,
    correo text,
    es_principal integer DEFAULT 0,
    CONSTRAINT proveedor_contactos_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1])))
);


ALTER TABLE public.proveedor_contactos OWNER TO postgres;

--
-- Name: proveedor_contactos_id_contacto_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.proveedor_contactos_id_contacto_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.proveedor_contactos_id_contacto_seq OWNER TO postgres;

--
-- Name: proveedor_contactos_id_contacto_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.proveedor_contactos_id_contacto_seq OWNED BY public.proveedor_contactos.id_contacto;


--
-- Name: proveedor_direcciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.proveedor_direcciones (
    id_direccion integer NOT NULL,
    codigo_proveedor text NOT NULL,
    direccion text,
    ciudad text,
    pais_codigo text,
    es_principal integer DEFAULT 0,
    CONSTRAINT proveedor_direcciones_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1])))
);


ALTER TABLE public.proveedor_direcciones OWNER TO postgres;

--
-- Name: proveedor_direcciones_id_direccion_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.proveedor_direcciones_id_direccion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.proveedor_direcciones_id_direccion_seq OWNER TO postgres;

--
-- Name: proveedor_direcciones_id_direccion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.proveedor_direcciones_id_direccion_seq OWNED BY public.proveedor_direcciones.id_direccion;


--
-- Name: proveedor_productos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.proveedor_productos (
    codigo_proveedor text NOT NULL,
    codigo_producto text NOT NULL,
    observaciones text
);


ALTER TABLE public.proveedor_productos OWNER TO postgres;

--
-- Name: proveedores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.proveedores (
    codigo_proveedor text NOT NULL,
    razon_social_nombres text NOT NULL,
    ruc_documento text,
    tipo_proveedor text NOT NULL,
    estado text NOT NULL,
    fecha_registro date,
    moneda_codigo text,
    condiciones_compra text,
    plazo_entrega_dias integer,
    forma_pago_pactada text,
    incoterm text,
    nivel_criticidad text,
    observaciones text,
    CONSTRAINT proveedores_estado_check CHECK ((estado = ANY (ARRAY['ACTIVO'::text, 'INACTIVO'::text, 'EN_EVALUACION'::text]))),
    CONSTRAINT proveedores_nivel_criticidad_check CHECK ((nivel_criticidad = ANY (ARRAY['ALTO'::text, 'MEDIO'::text, 'BAJO'::text]))),
    CONSTRAINT proveedores_tipo_proveedor_check CHECK ((tipo_proveedor = ANY (ARRAY['MATERIA_PRIMA'::text, 'INSUMO'::text, 'SERVICIO'::text, 'EMPAQUE'::text, 'TRANSPORTE'::text, 'OTRO'::text])))
);


ALTER TABLE public.proveedores OWNER TO postgres;

--
-- Name: reportes_incidentes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reportes_incidentes (
    id_incidente integer NOT NULL,
    codigo_incidente text NOT NULL,
    modulo text DEFAULT 'SEGURIDAD'::text NOT NULL,
    tipo_incidente text DEFAULT 'OBSERVADO'::text NOT NULL,
    fecha_incidente timestamp without time zone DEFAULT now() NOT NULL,
    descripcion text NOT NULL,
    accion_realizada text,
    responsable text,
    estado text DEFAULT 'OBSERVADO'::text NOT NULL
);


ALTER TABLE public.reportes_incidentes OWNER TO postgres;

--
-- Name: reportes_incidentes_id_incidente_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.reportes_incidentes_id_incidente_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.reportes_incidentes_id_incidente_seq OWNER TO postgres;

--
-- Name: reportes_incidentes_id_incidente_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.reportes_incidentes_id_incidente_seq OWNED BY public.reportes_incidentes.id_incidente;


--
-- Name: reservas_inventario; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reservas_inventario (
    codigo_reserva text NOT NULL,
    codigo_pedido text NOT NULL,
    item integer,
    codigo_lote text NOT NULL,
    codigo_ubicacion text NOT NULL,
    cantidad double precision,
    estado text NOT NULL,
    CONSTRAINT reservas_inventario_cantidad_check CHECK ((cantidad > (0)::double precision)),
    CONSTRAINT reservas_inventario_estado_check CHECK ((estado = ANY (ARRAY['RESERVADA'::text, 'LIBERADA'::text, 'CONSUMIDA'::text, 'CANCELADA'::text])))
);


ALTER TABLE public.reservas_inventario OWNER TO postgres;

--
-- Name: responsabilidades; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.responsabilidades (
    id_responsabilidad integer NOT NULL,
    descripcion text NOT NULL
);


ALTER TABLE public.responsabilidades OWNER TO postgres;

--
-- Name: responsabilidades_id_responsabilidad_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.responsabilidades_id_responsabilidad_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.responsabilidades_id_responsabilidad_seq OWNER TO postgres;

--
-- Name: responsabilidades_id_responsabilidad_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.responsabilidades_id_responsabilidad_seq OWNED BY public.responsabilidades.id_responsabilidad;


--
-- Name: rol_documentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.rol_documentos (
    codigo_rol text NOT NULL,
    codigo_tipo_documento text NOT NULL,
    accion text NOT NULL,
    CONSTRAINT rol_documentos_accion_check CHECK ((accion = ANY (ARRAY['GENERA'::text, 'VALIDA'::text])))
);


ALTER TABLE public.rol_documentos OWNER TO postgres;

--
-- Name: rol_reemplazos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.rol_reemplazos (
    codigo_rol text NOT NULL,
    codigo_trabajador_reemplazo text NOT NULL,
    prioridad integer DEFAULT 1
);


ALTER TABLE public.rol_reemplazos OWNER TO postgres;

--
-- Name: rol_responsabilidades; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.rol_responsabilidades (
    codigo_rol text NOT NULL,
    id_responsabilidad integer NOT NULL
);


ALTER TABLE public.rol_responsabilidades OWNER TO postgres;

--
-- Name: roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.roles (
    codigo_rol text NOT NULL,
    codigo_cargo text NOT NULL,
    codigo_area text NOT NULL,
    reporta_a_rol text,
    nivel integer,
    descripcion text
);


ALTER TABLE public.roles OWNER TO postgres;

--
-- Name: tipos_documento_operativo; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tipos_documento_operativo (
    codigo_tipo_documento text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.tipos_documento_operativo OWNER TO postgres;

--
-- Name: trabajador_roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.trabajador_roles (
    codigo_trabajador text NOT NULL,
    codigo_rol text NOT NULL,
    fecha_desde date NOT NULL,
    fecha_hasta date,
    es_principal integer DEFAULT 0,
    CONSTRAINT trabajador_roles_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1])))
);


ALTER TABLE public.trabajador_roles OWNER TO postgres;

--
-- Name: trabajadores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.trabajadores (
    codigo_trabajador text NOT NULL,
    nombres text NOT NULL,
    apellidos text NOT NULL,
    tipo_vinculo text,
    fecha_ingreso date,
    estado_actual text NOT NULL,
    correo_canal_interno text,
    CONSTRAINT trabajadores_estado_actual_check CHECK ((estado_actual = ANY (ARRAY['TRABAJA'::text, 'NO_TRABAJA'::text])))
);


ALTER TABLE public.trabajadores OWNER TO postgres;

--
-- Name: ubicaciones_inventario; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ubicaciones_inventario (
    codigo_ubicacion text NOT NULL,
    nombre text NOT NULL,
    descripcion text
);


ALTER TABLE public.ubicaciones_inventario OWNER TO postgres;

--
-- Name: unidades_medida; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.unidades_medida (
    codigo text NOT NULL,
    nombre text NOT NULL
);


ALTER TABLE public.unidades_medida OWNER TO postgres;

--
-- Name: vw_lote_destinos; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.vw_lote_destinos AS
 SELECT DISTINCT r.codigo_lote,
    r.codigo_pedido,
    p.codigo_cliente,
    c.razon_social AS cliente,
    p.estado AS estado_pedido
   FROM ((public.reservas_inventario r
     JOIN public.pedidos p ON ((p.codigo_pedido = r.codigo_pedido)))
     JOIN public.clientes c ON ((c.codigo_cliente = p.codigo_cliente)));


ALTER VIEW public.vw_lote_destinos OWNER TO postgres;

--
-- Name: abastecimientos id_abastecimiento; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.abastecimientos ALTER COLUMN id_abastecimiento SET DEFAULT nextval('public.abastecimientos_id_abastecimiento_seq'::regclass);


--
-- Name: aplicaciones_pago id_aplicacion; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.aplicaciones_pago ALTER COLUMN id_aplicacion SET DEFAULT nextval('public.aplicaciones_pago_id_aplicacion_seq'::regclass);


--
-- Name: asistencias id_asistencia; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.asistencias ALTER COLUMN id_asistencia SET DEFAULT nextval('public.asistencias_id_asistencia_seq'::regclass);


--
-- Name: certificados id_certificado; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.certificados ALTER COLUMN id_certificado SET DEFAULT nextval('public.certificados_id_certificado_seq'::regclass);


--
-- Name: cliente_contactos id_contacto; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_contactos ALTER COLUMN id_contacto SET DEFAULT nextval('public.cliente_contactos_id_contacto_seq'::regclass);


--
-- Name: cliente_direcciones id_direccion; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_direcciones ALTER COLUMN id_direccion SET DEFAULT nextval('public.cliente_direcciones_id_direccion_seq'::regclass);


--
-- Name: cliente_fechas_importantes id_fecha; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_fechas_importantes ALTER COLUMN id_fecha SET DEFAULT nextval('public.cliente_fechas_importantes_id_fecha_seq'::regclass);


--
-- Name: documento_cambios id_cambio; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documento_cambios ALTER COLUMN id_cambio SET DEFAULT nextval('public.documento_cambios_id_cambio_seq'::regclass);


--
-- Name: incidencias_registro id_incidencia; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.incidencias_registro ALTER COLUMN id_incidencia SET DEFAULT nextval('public.incidencias_registro_id_incidencia_seq'::regclass);


--
-- Name: movimientos_inventario id_movimiento; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimientos_inventario ALTER COLUMN id_movimiento SET DEFAULT nextval('public.movimientos_inventario_id_movimiento_seq'::regclass);


--
-- Name: permisos_laborales id_permiso; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.permisos_laborales ALTER COLUMN id_permiso SET DEFAULT nextval('public.permisos_laborales_id_permiso_seq'::regclass);


--
-- Name: producto_documentos id_documento; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_documentos ALTER COLUMN id_documento SET DEFAULT nextval('public.producto_documentos_id_documento_seq'::regclass);


--
-- Name: proveedor_certificados id_proveedor_certificado; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_certificados ALTER COLUMN id_proveedor_certificado SET DEFAULT nextval('public.proveedor_certificados_id_proveedor_certificado_seq'::regclass);


--
-- Name: proveedor_contactos id_contacto; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_contactos ALTER COLUMN id_contacto SET DEFAULT nextval('public.proveedor_contactos_id_contacto_seq'::regclass);


--
-- Name: proveedor_direcciones id_direccion; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_direcciones ALTER COLUMN id_direccion SET DEFAULT nextval('public.proveedor_direcciones_id_direccion_seq'::regclass);


--
-- Name: reportes_incidentes id_incidente; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes_incidentes ALTER COLUMN id_incidente SET DEFAULT nextval('public.reportes_incidentes_id_incidente_seq'::regclass);


--
-- Name: responsabilidades id_responsabilidad; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.responsabilidades ALTER COLUMN id_responsabilidad SET DEFAULT nextval('public.responsabilidades_id_responsabilidad_seq'::regclass);


--
-- Data for Name: abastecimientos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.abastecimientos (id_abastecimiento, fecha, codigo_proveedor, lote_origen, cantidad, unidad_codigo, codigo_compra, estado) FROM stdin;
1	2025-12-03	PR-010	LOT-MP-049	\N	KG	COM-001	RECIBIDO
2	2025-09-21	PR-009	LOT-MP-026	\N	KG	COM-002	RECIBIDO
3	2026-04-17	PR-013	LOT-MP-047	\N	KG	COM-003	RECIBIDO
4	2025-10-20	PR-004	LOT-MP-023	\N	KG	COM-004	RECIBIDO
5	2025-07-28	PR-004	LOT-MP-009	\N	KG	COM-005	RECIBIDO
6	2026-01-29	PR-011	LOT-MP-045	\N	KG	COM-006	RECIBIDO
7	2025-08-21	PR-003	LOT-MP-044	\N	KG	COM-007	RECIBIDO
8	2025-06-23	PR-015	LOT-MP-007	\N	KG	COM-008	RECIBIDO
9	2025-12-04	PR-011	LOT-MP-022	\N	KG	COM-009	RECIBIDO
10	2026-01-09	PR-004	LOT-MP-027	\N	KG	COM-010	RECIBIDO
11	2026-04-12	PR-006	LOT-MP-058	\N	KG	COM-011	RECIBIDO
12	2025-07-24	PR-001	LOT-MP-048	\N	KG	COM-012	RECIBIDO
13	2026-03-03	PR-001	LOT-MP-033	\N	KG	COM-013	RECIBIDO
14	2026-07-08	PR-003	LOT-MP-007	\N	KG	COM-014	RECIBIDO
15	2026-02-19	PR-008	LOT-MP-033	\N	KG	COM-015	RECIBIDO
16	2025-09-29	PR-002	LOT-MP-052	\N	KG	COM-016	RECIBIDO
17	2026-03-31	PR-008	LOT-MP-050	\N	KG	COM-017	RECIBIDO
18	2026-01-01	PR-006	LOT-MP-010	\N	KG	COM-018	RECIBIDO
19	2026-05-13	PR-012	LOT-MP-002	\N	KG	COM-019	RECIBIDO
20	2026-07-04	PR-004	LOT-MP-038	\N	KG	COM-020	RECIBIDO
21	2025-09-25	PR-006	LOT-MP-051	\N	KG	COM-021	RECIBIDO
22	2026-06-13	PR-004	LOT-MP-025	\N	KG	COM-022	RECIBIDO
23	2025-09-11	PR-014	LOT-MP-031	\N	KG	COM-023	RECIBIDO
24	2025-09-21	PR-015	LOT-MP-038	\N	KG	COM-024	RECIBIDO
25	2026-03-27	PR-008	LOT-MP-056	\N	KG	COM-025	RECIBIDO
26	2026-01-10	PR-001	LOT-MP-055	\N	KG	COM-026	RECIBIDO
27	2026-04-09	PR-004	LOT-MP-003	\N	KG	COM-027	RECIBIDO
28	2025-12-16	PR-003	LOT-MP-019	\N	KG	COM-028	RECIBIDO
29	2026-01-21	PR-003	LOT-MP-011	\N	KG	COM-029	RECIBIDO
30	2026-04-20	PR-004	LOT-MP-010	\N	KG	COM-030	RECIBIDO
31	2025-09-12	PR-005	LOT-MP-044	\N	KG	COM-031	RECIBIDO
32	2025-06-17	PR-003	LOT-MP-030	\N	KG	COM-032	RECIBIDO
33	2025-07-01	PR-010	LOT-MP-006	\N	KG	COM-033	RECIBIDO
34	2025-07-27	PR-003	LOT-MP-057	\N	KG	COM-034	RECIBIDO
35	2026-01-01	PR-008	LOT-MP-041	\N	KG	COM-035	RECIBIDO
36	2025-11-23	PR-013	LOT-MP-006	\N	KG	COM-036	RECIBIDO
37	2025-10-30	PR-015	LOT-MP-046	\N	KG	COM-037	RECIBIDO
38	2026-07-10	PR-003	LOT-MP-015	\N	KG	COM-038	RECIBIDO
39	2025-08-27	PR-010	LOT-MP-057	\N	KG	COM-039	RECIBIDO
40	2025-09-26	PR-009	LOT-MP-014	\N	KG	COM-040	RECIBIDO
41	2026-02-23	PR-007	LOT-MP-052	\N	KG	COM-041	RECIBIDO
42	2025-09-19	PR-014	LOT-MP-044	\N	KG	COM-042	RECIBIDO
43	2026-01-23	PR-008	LOT-MP-042	\N	KG	COM-043	RECIBIDO
44	2026-06-09	PR-001	LOT-MP-010	\N	KG	COM-044	RECIBIDO
45	2025-10-05	PR-012	LOT-MP-050	\N	KG	COM-045	RECIBIDO
46	2026-01-09	PR-006	LOT-MP-046	\N	KG	COM-046	RECIBIDO
47	2026-03-30	PR-004	LOT-MP-011	\N	KG	COM-047	RECIBIDO
48	2026-03-21	PR-015	LOT-MP-033	\N	KG	COM-048	RECIBIDO
49	2025-06-23	PR-007	LOT-MP-034	\N	KG	COM-049	RECIBIDO
50	2026-06-11	PR-008	LOT-MP-047	\N	KG	COM-050	RECIBIDO
51	2026-01-04	PR-001	LOT-MP-039	\N	KG	COM-051	RECIBIDO
52	2026-02-01	PR-007	LOT-MP-042	\N	KG	COM-052	RECIBIDO
53	2025-07-21	PR-014	LOT-MP-034	\N	KG	COM-053	RECIBIDO
54	2025-10-02	PR-008	LOT-MP-060	\N	KG	COM-054	RECIBIDO
55	2026-06-21	PR-009	LOT-MP-050	\N	KG	COM-055	RECIBIDO
56	2026-06-10	PR-012	LOT-MP-022	\N	KG	COM-056	RECIBIDO
57	2025-12-01	PR-003	LOT-MP-029	\N	KG	COM-057	RECIBIDO
58	2025-07-17	PR-011	LOT-MP-051	\N	KG	COM-058	RECIBIDO
59	2025-11-04	PR-011	LOT-MP-009	\N	KG	COM-059	RECIBIDO
60	2026-03-20	PR-014	LOT-MP-022	\N	KG	COM-060	RECIBIDO
\.


--
-- Data for Name: aplicaciones_pago; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.aplicaciones_pago (id_aplicacion, codigo_pago, codigo_pedido, codigo_compra, monto_aplicado, fecha, conciliado_por) FROM stdin;
1	PAG-001-1	PED-001	\N	2909.27	2026-04-25	TR-019
2	PAG-001-2	PED-001	\N	5172.549999999999	2025-11-17	TR-011
3	PAG-003-1	PED-003	\N	1561.02	2026-05-27	TR-014
4	PAG-003-2	PED-003	\N	2845.7000000000003	2025-11-18	TR-014
5	PAG-004-1	PED-004	\N	34312.29	2025-08-23	TR-011
6	PAG-005-1	PED-005	\N	1453.1	2025-11-01	TR-019
7	PAG-006-1	PED-006	\N	7966.03	2025-10-05	TR-003
8	PAG-006-2	PED-006	\N	24915.560000000005	2026-02-22	TR-004
9	PAG-007-1	PED-007	\N	25140.699999999997	2025-07-28	TR-002
10	PAG-008-1	PED-008	\N	35799.9	2026-04-25	TR-001
11	PAG-009-1	PED-009	\N	9046.93	2025-10-21	TR-005
12	PAG-009-2	PED-009	\N	7208.48	2025-08-15	TR-007
13	PAG-010-1	PED-010	\N	9501.08	2026-05-16	TR-018
14	PAG-010-2	PED-010	\N	18542.32	2025-07-21	TR-007
15	PAG-011-1	PED-011	\N	3196.82	2025-11-11	TR-010
16	PAG-012-1	PED-012	\N	7422.3	2025-09-04	TR-020
17	PAG-012-2	PED-012	\N	11612.21	2026-02-21	TR-002
18	PAG-012-3	PED-012	\N	16214.27	2026-03-04	TR-011
19	PAG-013-1	PED-013	\N	23427.36	2025-12-01	TR-013
20	PAG-014-1	PED-014	\N	9059.9	2026-02-13	TR-002
21	PAG-014-2	PED-014	\N	25884.43	2026-03-15	TR-007
22	PAG-015-1	PED-015	\N	30420.82	2025-07-16	TR-006
23	PAG-016-1	PED-016	\N	15655.5	2026-05-20	TR-001
24	PAG-017-1	PED-017	\N	16732.43	2026-04-17	TR-018
25	PAG-019-1	PED-019	\N	10934.490000000002	2026-04-21	TR-008
26	PAG-020-1	PED-020	\N	6654.04	2025-07-29	TR-001
27	PAG-020-2	PED-020	\N	20884.739999999998	2026-01-15	TR-013
28	PAG-021-1	PED-021	\N	25507.14	2025-08-09	TR-009
29	PAG-022-1	PED-022	\N	12761.62	2025-08-13	TR-002
30	PAG-022-2	PED-022	\N	14983.249999999998	2025-10-23	TR-007
31	PAG-023-1	PED-023	\N	5989.92	2025-10-30	TR-005
32	PAG-024-1	PED-024	\N	4991.6	2025-07-30	TR-019
33	PAG-025-1	PED-025	\N	5793.88	2025-08-25	TR-003
34	PAG-025-2	PED-025	\N	1576.68	2025-08-06	TR-014
35	PAG-025-3	PED-025	\N	2337.87	2026-05-30	TR-012
36	PAG-027-1	PED-027	\N	11153.67	2025-12-10	TR-009
37	PAG-029-1	PED-029	\N	24541.2	2025-07-08	TR-006
38	PAG-030-1	PED-030	\N	13693.2	2025-10-27	TR-010
39	PAG-030-2	PED-030	\N	15468.399999999998	2025-11-24	TR-011
40	PAG-031-1	PED-031	\N	4745.95	2026-02-18	TR-010
41	PAG-031-2	PED-031	\N	17820.420000000002	2025-11-20	TR-004
42	PAG-032-1	PED-032	\N	6891.12	2025-08-04	TR-016
43	PAG-032-2	PED-032	\N	7074.8	2025-10-29	TR-012
44	PAG-034-1	PED-034	\N	2757.2	2025-09-24	TR-018
45	PAG-034-2	PED-034	\N	1755.43	2026-01-11	TR-003
46	PAG-034-3	PED-034	\N	4458.920000000001	2026-01-02	TR-018
47	PAG-035-1	PED-035	\N	10819.630000000001	2026-04-04	TR-020
48	PAG-036-1	PED-036	\N	8480.8	2026-01-07	TR-018
49	PAG-037-1	PED-037	\N	14680.18	2026-06-19	TR-007
50	PAG-038-1	PED-038	\N	9700.59	2026-05-11	TR-012
51	PAG-038-2	PED-038	\N	13460.34	2026-05-06	TR-009
52	PAG-039-1	PED-039	\N	2593.73	2025-09-19	TR-003
53	PAG-039-2	PED-039	\N	1834.75	2026-04-26	TR-010
54	PAG-039-3	PED-039	\N	3558.7000000000007	2025-09-17	TR-004
55	PAG-041-1	PED-041	\N	3266.12	2026-03-25	TR-011
56	PAG-042-1	PED-042	\N	36608.020000000004	2025-08-18	TR-012
57	PAG-043-1	PED-043	\N	38514.38	2026-05-23	TR-002
58	PAG-044-1	PED-044	\N	16904.579999999998	2026-04-14	TR-012
59	PAG-045-1	PED-045	\N	5362.32	2025-11-13	TR-003
60	PAG-047-1	PED-047	\N	20561.81	2026-05-12	TR-015
61	PAG-048-1	PED-048	\N	8034.68	2025-12-06	TR-005
62	PAG-048-2	PED-048	\N	2953.95	2025-12-05	TR-003
63	PAG-048-3	PED-048	\N	2720.2200000000003	2026-03-02	TR-006
64	PAG-049-1	PED-049	\N	16065.71	2025-10-05	TR-002
65	PAG-051-1	PED-051	\N	18949.95	2026-02-23	TR-010
66	PAG-055-1	PED-055	\N	35999	2025-10-22	TR-008
67	PAG-056-1	PED-056	\N	5588.71	2026-06-11	TR-015
68	PAG-056-2	PED-056	\N	7575.749999999999	2025-07-12	TR-010
69	PAG-057-1	PED-057	\N	36977.87	2026-06-15	TR-004
70	PAG-058-1	PED-058	\N	27381.39	2025-10-14	TR-019
71	PAG-059-1	PED-059	\N	3692.51	2026-01-04	TR-014
72	PAG-059-2	PED-059	\N	5433.279999999999	2026-02-20	TR-016
73	PAG-060-1	PED-060	\N	3311.96	2026-07-05	TR-017
74	PAG-060-2	PED-060	\N	12369.55	2026-04-27	TR-017
75	PAG-061-1	PED-061	\N	10363.53	2025-11-09	TR-006
76	PAG-061-2	PED-061	\N	4224.18	2026-05-08	TR-009
77	PAG-061-3	PED-061	\N	4652.389999999998	2025-12-03	TR-002
78	PAG-062-1	PED-062	\N	4453.54	2025-11-05	TR-011
79	PAG-062-2	PED-062	\N	6763.259999999999	2025-07-04	TR-011
80	PAG-063-1	PED-063	\N	8428.8	2025-10-16	TR-019
81	PAG-064-1	PED-064	\N	21423.32	2025-07-13	TR-011
82	PAG-065-1	PED-065	\N	20880.1	2025-12-01	TR-019
83	PAG-066-1	PED-066	\N	2150.46	2025-11-08	TR-020
84	PAG-067-1	PED-067	\N	5564.36	2025-08-17	TR-018
85	PAG-067-2	PED-067	\N	2339.28	2026-06-16	TR-014
86	PAG-067-3	PED-067	\N	2227.52	2025-12-21	TR-015
87	PAG-068-1	PED-068	\N	2813.58	2026-04-03	TR-012
88	PAG-069-1	PED-069	\N	4749.11	2025-10-16	TR-004
89	PAG-069-2	PED-069	\N	6141.169999999999	2025-10-16	TR-003
90	PAG-070-1	PED-070	\N	46149.2	2025-09-28	TR-017
91	PAG-071-1	PED-071	\N	6976.09	2025-08-27	TR-016
92	PAG-071-2	PED-071	\N	10035.380000000001	2026-03-01	TR-016
93	PAG-072-1	PED-072	\N	34085.73	2025-07-08	TR-005
94	PAG-073-1	PED-073	\N	7301.96	2025-08-02	TR-012
95	PAG-073-2	PED-073	\N	6251.23	2026-06-30	TR-010
96	PAG-073-3	PED-073	\N	10616.380000000001	2026-01-20	TR-017
97	PAG-074-1	PED-074	\N	3237.82	2026-05-09	TR-014
98	PAG-074-2	PED-074	\N	6018.68	2026-02-25	TR-011
99	PAG-075-1	PED-075	\N	22986.37	2025-08-22	TR-020
100	PAG-077-1	PED-077	\N	42389.560000000005	2025-08-12	TR-001
101	PAG-078-1	PED-078	\N	19932.94	2025-08-20	TR-010
102	PAG-078-2	PED-078	\N	24240.030000000002	2025-11-19	TR-015
103	PAG-080-1	PED-080	\N	7419.32	2026-07-02	TR-011
104	PAG-080-2	PED-080	\N	13236.470000000001	2025-10-24	TR-015
105	PAG-081-1	PED-081	\N	4391.29	2026-04-02	TR-019
106	PAG-081-2	PED-081	\N	9986.46	2026-07-03	TR-018
107	PAG-082-1	PED-082	\N	17556.6	2026-04-27	TR-004
108	PAG-082-2	PED-082	\N	25988.489999999998	2025-09-30	TR-006
109	PAG-083-1	PED-083	\N	10601	2025-08-18	TR-006
110	PAG-084-1	PED-084	\N	9267.2	2025-09-18	TR-020
111	PAG-085-1	PED-085	\N	26377.839999999997	2026-03-09	TR-004
112	PAG-087-1	PED-087	\N	11449.08	2026-04-19	TR-020
113	PAG-088-1	PED-088	\N	24630.120000000003	2026-05-23	TR-004
114	PAG-089-1	PED-089	\N	1455.3	2026-02-12	TR-020
115	PAG-090-1	PED-090	\N	7940.16	2025-10-24	TR-006
116	PAG-091-1	PED-091	\N	5301.35	2026-04-17	TR-004
117	PAG-091-2	PED-091	\N	5387.79	2026-05-27	TR-013
118	PAG-091-3	PED-091	\N	4538.099999999999	2025-11-06	TR-012
119	PAG-092-1	PED-092	\N	18345.62	2026-04-18	TR-007
120	PAG-093-1	PED-093	\N	3898.13	2026-04-21	TR-007
121	PAG-094-1	PED-094	\N	1020.83	2026-04-14	TR-006
122	PAG-094-2	PED-094	\N	2108.62	2026-04-14	TR-018
123	PAG-095-1	PED-095	\N	8767.26	2025-12-24	TR-011
124	PAG-097-1	PED-097	\N	4820.73	2025-07-10	TR-010
125	PAG-097-2	PED-097	\N	1972.16	2026-03-20	TR-014
126	PAG-097-3	PED-097	\N	3626.3100000000013	2025-11-22	TR-009
127	PAG-098-1	PED-098	\N	4710.27	2026-07-03	TR-003
128	PAG-098-2	PED-098	\N	1257.38	2025-11-25	TR-019
129	PAG-098-3	PED-098	\N	2286.9299999999994	2026-04-04	TR-019
130	PAG-099-1	PED-099	\N	21345.48	2025-12-11	TR-019
131	PAG-101-1	PED-101	\N	35238.26	2025-10-06	TR-016
132	PAG-102-1	PED-102	\N	6196.15	2026-01-06	TR-019
133	PAG-102-2	PED-102	\N	6886.300000000001	2025-12-08	TR-016
134	PAG-103-1	PED-103	\N	31308.449999999997	2026-02-16	TR-013
135	PAG-104-1	PED-104	\N	6439.59	2026-03-16	TR-010
136	PAG-104-2	PED-104	\N	5718.509999999998	2025-07-13	TR-001
137	PAG-105-1	PED-105	\N	9116.189999999999	2025-12-09	TR-013
138	PAG-106-1	PED-106	\N	32244.43	2025-08-01	TR-017
139	PAG-107-1	PED-107	\N	4061.96	2025-10-11	TR-019
140	PAG-108-1	PED-108	\N	13716.12	2025-11-07	TR-007
141	PAG-108-2	PED-108	\N	14033.519999999999	2026-07-04	TR-013
142	PAG-109-1	PED-109	\N	17998.370000000003	2025-08-08	TR-009
143	PAG-110-1	PED-110	\N	8961.37	2025-07-01	TR-002
144	PAG-110-2	PED-110	\N	9419.1	2025-08-15	TR-020
145	PAG-112-1	PED-112	\N	20009.24	2026-06-18	TR-004
146	PAG-112-2	PED-112	\N	18561.66	2026-03-11	TR-005
147	PAG-113-1	PED-113	\N	4837.219999999999	2026-03-13	TR-011
148	PAG-114-1	PED-114	\N	24203.36	2025-11-07	TR-019
149	PAG-115-1	PED-115	\N	7718.05	2026-04-12	TR-014
150	PAG-115-2	PED-115	\N	6086.96	2026-03-17	TR-008
151	PAG-116-1	PED-116	\N	9505.34	2025-09-13	TR-005
152	PAG-116-2	PED-116	\N	25000.969999999998	2026-05-17	TR-014
153	PAG-117-1	PED-117	\N	34794.39	2026-03-19	TR-016
154	PAG-118-1	PED-118	\N	35214.69	2025-10-06	TR-012
155	PAG-119-1	PED-119	\N	10915.75	2025-07-27	TR-014
156	PAG-119-2	PED-119	\N	7972	2025-09-10	TR-006
157	PAG-119-3	PED-119	\N	9694.670000000002	2026-04-07	TR-018
158	PAG-120-1	PED-120	\N	1804.8	2026-04-26	TR-011
159	PAG-121-1	PED-121	\N	21569.47	2025-07-11	TR-016
160	PAG-122-1	PED-122	\N	4901.56	2025-12-24	TR-012
161	PAG-122-2	PED-122	\N	1229.04	2026-01-04	TR-009
162	PAG-122-3	PED-122	\N	2258.709999999999	2025-07-19	TR-013
163	PAG-123-1	PED-123	\N	14966.58	2025-07-09	TR-007
164	PAG-123-2	PED-123	\N	14194.380000000003	2026-03-31	TR-004
165	PAG-124-1	PED-124	\N	20740.74	2025-07-22	TR-003
166	PAG-125-1	PED-125	\N	43687.81	2025-09-10	TR-010
167	PAG-126-1	PED-126	\N	19414.88	2025-07-13	TR-017
168	PAG-127-1	PED-127	\N	21885.01	2025-10-09	TR-003
169	PAG-127-2	PED-127	\N	7280.59	2025-10-08	TR-014
170	PAG-127-3	PED-127	\N	9016.21	2025-07-01	TR-003
171	PAG-128-1	PED-128	\N	28981.21	2026-04-11	TR-008
172	PAG-129-1	PED-129	\N	9366.82	2025-09-23	TR-011
173	PAG-129-2	PED-129	\N	3755.39	2026-02-05	TR-016
174	PAG-129-3	PED-129	\N	10487	2026-01-04	TR-012
175	PAG-130-1	PED-130	\N	623.95	2025-07-17	TR-013
176	PAG-131-1	PED-131	\N	24535.429999999997	2025-10-31	TR-016
177	PAG-134-1	PED-134	\N	28630.510000000002	2025-12-18	TR-001
178	PAG-135-1	PED-135	\N	15169.46	2026-04-14	TR-011
179	PAG-135-2	PED-135	\N	17430.210000000003	2026-03-03	TR-001
180	PAG-136-1	PED-136	\N	9901.42	2025-12-23	TR-006
181	PAG-136-2	PED-136	\N	13779.279999999997	2026-01-16	TR-014
182	PAG-137-1	PED-137	\N	12812.63	2026-05-16	TR-002
183	PAG-137-2	PED-137	\N	16449.340000000004	2025-08-24	TR-002
184	PAG-138-1	PED-138	\N	44789	2026-04-09	TR-010
185	PAG-139-1	PED-139	\N	888.1	2026-05-29	TR-019
186	PAG-140-1	PED-140	\N	34746.45	2025-08-28	TR-013
187	PAG-141-1	PED-141	\N	23779.8	2025-12-22	TR-007
188	PAG-142-1	PED-142	\N	23299.17	2026-06-18	TR-009
189	PAG-143-1	PED-143	\N	27226.15	2025-10-08	TR-006
190	PAG-144-1	PED-144	\N	27882.4	2025-08-17	TR-011
191	PAG-147-1	PED-147	\N	28552.68	2025-09-19	TR-007
192	PAG-148-1	PED-148	\N	19037.08	2026-05-07	TR-018
193	PAG-148-2	PED-148	\N	17108.239999999998	2025-11-11	TR-011
194	PAG-149-1	PED-149	\N	2294.4	2026-06-18	TR-007
195	PAG-149-2	PED-149	\N	2186.69	2025-12-28	TR-011
196	PAG-150-1	PED-150	\N	23210.1	2025-12-24	TR-011
197	PAG-151-1	PED-151	\N	15254.11	2025-07-25	TR-004
198	PAG-151-2	PED-151	\N	24469.15	2026-05-26	TR-006
199	PAG-152-1	PED-152	\N	32727.79	2026-06-15	TR-006
200	PAG-153-1	PED-153	\N	44363.78	2025-10-08	TR-017
201	PAG-155-1	PED-155	\N	3612.82	2025-08-24	TR-011
202	PAG-155-2	PED-155	\N	1764.24	2026-02-27	TR-016
203	PAG-155-3	PED-155	\N	1685.2299999999998	2026-01-05	TR-020
204	PAG-156-1	PED-156	\N	3374.15	2025-08-17	TR-009
205	PAG-156-2	PED-156	\N	2436.76	2025-12-20	TR-008
206	PAG-156-3	PED-156	\N	1812.0900000000001	2026-02-04	TR-001
207	PAG-157-1	PED-157	\N	318.26	2025-10-16	TR-017
208	PAG-157-2	PED-157	\N	845.98	2026-02-15	TR-007
209	PAG-158-1	PED-158	\N	2564.62	2025-11-24	TR-019
210	PAG-159-1	PED-159	\N	13041.72	2026-06-24	TR-001
211	PAG-159-2	PED-159	\N	24169.65	2025-09-28	TR-007
212	PAG-159-3	PED-159	\N	16382.839999999997	2026-03-24	TR-005
213	PAG-160-1	PED-160	\N	10082.84	2026-03-28	TR-011
214	PAG-160-2	PED-160	\N	7625.48	2025-09-15	TR-008
215	PAG-161-1	PED-161	\N	4815.12	2026-01-25	TR-006
216	PAG-161-2	PED-161	\N	10632.859999999997	2026-07-09	TR-012
217	PAG-163-1	PED-163	\N	8814.96	2025-09-06	TR-015
218	PAG-163-2	PED-163	\N	29272.870000000003	2026-06-07	TR-018
219	PAG-164-1	PED-164	\N	1222.99	2026-04-01	TR-006
220	PAG-164-2	PED-164	\N	3338.25	2026-07-12	TR-016
221	PAG-165-1	PED-165	\N	5260.41	2026-01-03	TR-001
222	PAG-166-1	PED-166	\N	7771.67	2026-04-06	TR-001
223	PAG-166-2	PED-166	\N	4481.44	2026-07-04	TR-020
224	PAG-166-3	PED-166	\N	3228.7599999999993	2026-03-20	TR-018
225	PAG-167-1	PED-167	\N	2809.6	2026-03-30	TR-016
226	PAG-168-1	PED-168	\N	32245.239999999998	2025-11-06	TR-006
227	PAG-169-1	PED-169	\N	20865.84	2026-01-16	TR-006
228	PAG-169-2	PED-169	\N	15973.639999999996	2026-05-08	TR-012
229	PAG-170-1	PED-170	\N	16284.67	2025-12-15	TR-007
230	PAG-171-1	PED-171	\N	2915.4	2025-07-04	TR-009
231	PAG-171-2	PED-171	\N	1951.4100000000003	2025-09-22	TR-005
232	PAG-172-1	PED-172	\N	7464.05	2025-09-06	TR-004
233	PAG-172-2	PED-172	\N	13985.15	2026-03-25	TR-007
234	PAG-172-3	PED-172	\N	12923.609999999999	2025-12-03	TR-010
235	PAG-173-1	PED-173	\N	39204.15	2025-09-20	TR-007
236	PAG-175-1	PED-175	\N	7281.89	2025-10-29	TR-018
237	PAG-175-2	PED-175	\N	7653.6	2025-12-11	TR-018
238	PAG-175-3	PED-175	\N	10557.820000000002	2025-09-21	TR-013
239	PAG-176-1	PED-176	\N	7106.13	2026-01-20	TR-002
240	PAG-176-2	PED-176	\N	9680.349999999999	2026-06-17	TR-015
241	PAG-177-1	PED-177	\N	10486.25	2025-12-26	TR-001
242	PAG-178-1	PED-178	\N	583.8	2026-05-07	TR-003
243	PAG-178-2	PED-178	\N	1787.2100000000003	2026-05-13	TR-002
244	PAG-179-1	PED-179	\N	2556.94	2025-07-12	TR-018
245	PAG-179-2	PED-179	\N	5418.9	2025-09-15	TR-020
246	PAG-180-1	PED-180	\N	2728.32	2025-11-10	TR-003
247	PAG-181-1	PED-181	\N	21540.15	2025-07-31	TR-004
248	PAG-182-1	PED-182	\N	5063.28	2025-08-24	TR-005
249	PAG-182-2	PED-182	\N	16392.010000000002	2026-03-18	TR-002
250	PAG-183-1	PED-183	\N	6967.68	2026-01-18	TR-014
251	PAG-183-2	PED-183	\N	13924.600000000002	2026-06-24	TR-016
252	PAG-184-1	PED-184	\N	30361.54	2026-01-27	TR-013
253	PAG-185-1	PED-185	\N	6844.129999999999	2025-07-29	TR-006
254	PAG-186-1	PED-186	\N	23285.46	2026-01-08	TR-015
255	PAG-187-1	PED-187	\N	23573.339999999997	2025-12-29	TR-014
256	PAG-188-1	PED-188	\N	38368.31	2025-11-18	TR-018
257	PAG-189-1	PED-189	\N	3787.09	2025-08-25	TR-008
258	PAG-189-2	PED-189	\N	3746.7700000000004	2025-12-12	TR-018
259	PAG-190-1	PED-190	\N	2780.34	2025-11-17	TR-003
260	PAG-190-2	PED-190	\N	3860.8900000000003	2026-05-17	TR-013
261	PAG-191-1	PED-191	\N	8221.67	2025-12-08	TR-008
262	PAG-191-2	PED-191	\N	28360.260000000002	2026-05-03	TR-002
263	PAG-192-1	PED-192	\N	19719.85	2026-04-02	TR-001
264	PAG-193-1	PED-193	\N	11646.44	2025-11-21	TR-004
265	PAG-193-2	PED-193	\N	18248.479999999996	2026-04-01	TR-001
266	PAG-194-1	PED-194	\N	5650.42	2025-12-14	TR-009
267	PAG-194-2	PED-194	\N	2341.04	2025-12-21	TR-005
268	PAG-194-3	PED-194	\N	4448.29	2026-05-11	TR-016
269	PAG-196-1	PED-196	\N	12439.75	2025-07-28	TR-018
270	PAG-196-2	PED-196	\N	24349.42	2026-06-26	TR-018
271	PAG-197-1	PED-197	\N	9519.46	2026-01-17	TR-006
272	PAG-197-2	PED-197	\N	26390.36	2025-09-13	TR-004
273	PAG-198-1	PED-198	\N	16168.89	2026-01-23	TR-006
274	PAG-199-1	PED-199	\N	11029.72	2025-10-08	TR-014
275	PAG-199-2	PED-199	\N	5236.15	2026-01-15	TR-020
276	PAG-199-3	PED-199	\N	8997.32	2025-08-30	TR-016
277	PAG-200-1	PED-200	\N	26398.260000000002	2025-07-08	TR-010
278	PGP-001	\N	COM-036	43465.13	2025-11-23	TR-011
279	PGP-002	\N	COM-033	19145.96	2025-07-01	TR-010
280	PGP-003	\N	COM-025	32095.54	2026-03-27	TR-003
281	PGP-004	\N	COM-039	37074.65	2025-08-27	TR-005
282	PGP-005	\N	COM-039	47436.13	2025-08-27	TR-009
283	PGP-006	\N	COM-047	37913.51	2026-03-30	TR-012
284	PGP-007	\N	COM-032	42504.75	2025-06-17	TR-019
285	PGP-008	\N	COM-010	10684.78	2026-01-09	TR-013
286	PGP-009	\N	COM-015	46640.33	2026-02-19	TR-007
287	PGP-010	\N	COM-009	17530.08	2025-12-04	TR-001
288	PGP-011	\N	COM-004	9003.17	2025-10-20	TR-015
289	PGP-012	\N	COM-016	9054.03	2025-09-29	TR-016
290	PGP-013	\N	COM-005	7651.29	2025-07-28	TR-019
291	PGP-014	\N	COM-024	48862.61	2025-09-21	TR-006
292	PGP-015	\N	COM-028	8639.19	2025-12-16	TR-005
293	PGP-016	\N	COM-013	6973.26	2026-03-03	TR-001
294	PGP-017	\N	COM-031	16539.16	2025-09-12	TR-008
295	PGP-018	\N	COM-042	11338.22	2025-09-19	TR-012
296	PGP-019	\N	COM-009	31783.01	2025-12-04	TR-016
297	PGP-020	\N	COM-013	41214.81	2026-03-03	TR-011
298	PGP-021	\N	COM-003	11917.81	2026-04-17	TR-003
299	PGP-022	\N	COM-030	45158.08	2026-04-20	TR-005
300	PGP-023	\N	COM-027	28847.29	2026-04-09	TR-019
301	PGP-024	\N	COM-036	14856.32	2025-11-23	TR-010
302	PGP-025	\N	COM-012	19306.38	2025-07-24	TR-018
303	PGP-026	\N	COM-004	19888.17	2025-10-20	TR-012
304	PGP-027	\N	COM-029	32894.36	2026-01-21	TR-019
305	PGP-028	\N	COM-012	37813.39	2025-07-24	TR-004
306	PGP-029	\N	COM-003	27202.3	2026-04-17	TR-004
307	PGP-030	\N	COM-006	49855.16	2026-01-29	TR-010
308	PGP-031	\N	COM-046	47409.33	2026-01-09	TR-013
309	PGP-032	\N	COM-046	32944.21	2026-01-09	TR-003
310	PGP-033	\N	COM-043	11085.49	2026-01-23	TR-014
311	PGP-034	\N	COM-049	41560.52	2025-06-23	TR-006
312	PGP-035	\N	COM-023	48497.56	2025-09-11	TR-015
313	PGP-036	\N	COM-019	6972.16	2026-05-13	TR-018
314	PGP-037	\N	COM-004	46883.76	2025-10-20	TR-002
315	PGP-038	\N	COM-001	49215.52	2025-12-03	TR-007
316	PGP-039	\N	COM-045	45376.81	2025-10-05	TR-007
317	PGP-040	\N	COM-028	7052.32	2025-12-16	TR-004
\.


--
-- Data for Name: areas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.areas (codigo_area, nombre) FROM stdin;
GER	Gerencia
COM	Comercial
PROD	Producción
OPR	Operaciones
ADM	Administración y Finanzas
LOG	Logística y Almacén
CAL	Control de Calidad
RH	Recursos Humanos
MK	Marketing
TI	Tecnología de Información
\.


--
-- Data for Name: asistencias; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.asistencias (id_asistencia, codigo_trabajador, fecha, hora_entrada, hora_salida, estado, observaciones) FROM stdin;
1	TR-001	2026-07-01	09:11:00	18:42:00	TARDANZA	Tardanza registrada
2	TR-001	2026-07-02	09:19:00	19:09:00	PRESENTE	\N
3	TR-001	2026-07-03	09:12:00	18:51:00	TARDANZA	Tardanza registrada
4	TR-001	2026-07-06	09:00:00	17:47:00	PRESENTE	\N
5	TR-001	2026-07-07	09:30:00	19:51:00	TARDANZA	Tardanza registrada
6	TR-001	2026-07-08	08:08:00	17:50:00	PRESENTE	\N
7	TR-001	2026-07-09	09:27:00	17:54:00	PRESENTE	\N
8	TR-001	2026-07-10	08:26:00	18:22:00	PRESENTE	\N
9	TR-001	2026-07-13	08:07:00	17:42:00	PRESENTE	\N
10	TR-001	2026-07-14	09:08:00	17:49:00	PRESENTE	\N
11	TR-001	2026-07-15	09:21:00	19:21:00	PRESENTE	\N
12	TR-001	2026-07-16	\N	\N	FALTA	\N
13	TR-001	2026-07-17	09:05:00	19:16:00	PRESENTE	\N
14	TR-001	2026-07-20	09:11:00	19:50:00	PRESENTE	\N
15	TR-001	2026-07-21	08:12:00	19:12:00	PRESENTE	\N
16	TR-001	2026-07-22	09:00:00	19:59:00	PRESENTE	\N
17	TR-001	2026-07-23	08:11:00	18:04:00	PRESENTE	\N
18	TR-001	2026-07-24	\N	\N	FALTA	\N
19	TR-001	2026-07-27	09:24:00	19:42:00	TARDANZA	Tardanza registrada
20	TR-001	2026-07-28	09:16:00	18:42:00	PRESENTE	\N
21	TR-001	2026-07-29	09:22:00	18:35:00	PRESENTE	\N
22	TR-001	2026-07-30	09:21:00	18:43:00	PRESENTE	\N
23	TR-002	2026-07-01	08:19:00	19:19:00	PRESENTE	\N
24	TR-002	2026-07-02	08:09:00	18:13:00	PRESENTE	\N
25	TR-002	2026-07-03	09:14:00	18:28:00	PRESENTE	\N
26	TR-002	2026-07-06	09:25:00	19:10:00	PRESENTE	\N
27	TR-002	2026-07-07	09:16:00	19:40:00	PRESENTE	\N
28	TR-002	2026-07-08	08:26:00	17:43:00	PRESENTE	\N
29	TR-002	2026-07-09	08:04:00	17:02:00	PRESENTE	\N
30	TR-002	2026-07-10	09:19:00	17:29:00	PRESENTE	\N
31	TR-002	2026-07-13	08:22:00	19:24:00	PRESENTE	\N
32	TR-002	2026-07-14	08:04:00	19:44:00	PRESENTE	\N
33	TR-002	2026-07-15	08:24:00	18:14:00	PRESENTE	\N
34	TR-002	2026-07-16	09:01:00	19:15:00	PRESENTE	\N
35	TR-002	2026-07-17	09:08:00	19:08:00	TARDANZA	Tardanza registrada
36	TR-002	2026-07-20	09:30:00	18:39:00	PRESENTE	\N
37	TR-002	2026-07-21	09:26:00	19:28:00	PRESENTE	\N
38	TR-002	2026-07-22	09:28:00	19:28:00	TARDANZA	Tardanza registrada
39	TR-002	2026-07-23	08:26:00	19:17:00	PRESENTE	\N
40	TR-002	2026-07-24	09:20:00	17:17:00	PRESENTE	\N
41	TR-002	2026-07-27	09:07:00	18:21:00	PRESENTE	\N
42	TR-002	2026-07-28	08:04:00	17:14:00	PRESENTE	\N
43	TR-002	2026-07-29	08:22:00	17:04:00	PRESENTE	\N
44	TR-002	2026-07-30	09:17:00	18:26:00	PRESENTE	\N
45	TR-003	2026-07-01	09:12:00	19:44:00	PRESENTE	\N
46	TR-003	2026-07-02	09:15:00	17:22:00	PRESENTE	\N
47	TR-003	2026-07-03	09:27:00	18:34:00	PRESENTE	\N
48	TR-003	2026-07-06	08:15:00	17:17:00	PRESENTE	\N
49	TR-003	2026-07-07	08:12:00	18:42:00	PRESENTE	\N
50	TR-003	2026-07-08	09:23:00	17:53:00	PRESENTE	\N
51	TR-003	2026-07-09	08:19:00	19:01:00	PRESENTE	\N
52	TR-003	2026-07-10	09:23:00	18:05:00	TARDANZA	Tardanza registrada
53	TR-003	2026-07-13	08:27:00	18:11:00	PRESENTE	\N
54	TR-003	2026-07-14	09:10:00	17:29:00	PRESENTE	\N
55	TR-003	2026-07-15	09:08:00	18:16:00	PRESENTE	\N
56	TR-003	2026-07-16	09:00:00	19:34:00	PRESENTE	\N
57	TR-003	2026-07-17	09:07:00	19:04:00	PRESENTE	\N
58	TR-003	2026-07-20	08:24:00	17:15:00	PRESENTE	\N
59	TR-003	2026-07-21	08:19:00	17:15:00	PRESENTE	\N
60	TR-003	2026-07-22	08:18:00	17:29:00	PRESENTE	\N
61	TR-003	2026-07-23	09:05:00	19:38:00	PRESENTE	\N
62	TR-003	2026-07-24	\N	\N	FALTA	\N
63	TR-003	2026-07-27	08:30:00	18:06:00	PRESENTE	\N
64	TR-003	2026-07-28	09:18:00	19:58:00	PRESENTE	\N
65	TR-003	2026-07-29	\N	\N	FALTA	\N
66	TR-003	2026-07-30	08:02:00	19:44:00	PRESENTE	\N
67	TR-004	2026-07-01	08:03:00	19:49:00	PRESENTE	\N
68	TR-004	2026-07-02	08:25:00	19:50:00	PRESENTE	\N
69	TR-004	2026-07-03	09:21:00	18:04:00	PRESENTE	\N
70	TR-004	2026-07-06	09:00:00	18:52:00	PRESENTE	\N
71	TR-004	2026-07-07	09:30:00	18:40:00	PRESENTE	\N
72	TR-004	2026-07-08	09:19:00	18:27:00	TARDANZA	Tardanza registrada
73	TR-004	2026-07-09	09:19:00	19:49:00	PRESENTE	\N
74	TR-004	2026-07-10	09:26:00	19:37:00	PRESENTE	\N
75	TR-004	2026-07-13	08:26:00	17:17:00	PRESENTE	\N
76	TR-004	2026-07-14	09:12:00	19:36:00	TARDANZA	Tardanza registrada
77	TR-004	2026-07-15	09:10:00	17:31:00	PRESENTE	\N
78	TR-004	2026-07-16	09:10:00	19:13:00	TARDANZA	Tardanza registrada
79	TR-004	2026-07-17	09:10:00	18:56:00	PRESENTE	\N
80	TR-004	2026-07-20	09:17:00	17:33:00	PRESENTE	\N
81	TR-004	2026-07-21	\N	\N	FALTA	\N
82	TR-004	2026-07-22	09:15:00	19:48:00	PRESENTE	\N
83	TR-004	2026-07-23	09:20:00	19:31:00	PRESENTE	\N
84	TR-004	2026-07-24	08:02:00	18:14:00	PRESENTE	\N
85	TR-004	2026-07-27	08:09:00	19:37:00	PRESENTE	\N
86	TR-004	2026-07-28	09:13:00	19:35:00	PRESENTE	\N
87	TR-004	2026-07-29	09:08:00	18:16:00	PRESENTE	\N
88	TR-004	2026-07-30	08:10:00	17:47:00	PRESENTE	\N
89	TR-005	2026-07-01	08:06:00	17:47:00	PRESENTE	\N
90	TR-005	2026-07-02	09:03:00	17:18:00	PRESENTE	\N
91	TR-005	2026-07-03	08:09:00	17:45:00	PRESENTE	\N
92	TR-005	2026-07-06	09:01:00	17:35:00	PRESENTE	\N
93	TR-005	2026-07-07	08:20:00	18:06:00	PRESENTE	\N
94	TR-005	2026-07-08	09:23:00	19:30:00	TARDANZA	Tardanza registrada
95	TR-005	2026-07-09	09:05:00	17:16:00	PRESENTE	\N
96	TR-005	2026-07-10	\N	\N	FALTA	\N
97	TR-005	2026-07-13	08:12:00	18:04:00	PRESENTE	\N
98	TR-005	2026-07-14	08:04:00	17:51:00	PRESENTE	\N
99	TR-005	2026-07-15	09:02:00	17:07:00	PRESENTE	\N
100	TR-005	2026-07-16	09:19:00	19:50:00	PRESENTE	\N
101	TR-005	2026-07-17	09:14:00	18:19:00	PRESENTE	\N
102	TR-005	2026-07-20	09:18:00	19:36:00	TARDANZA	Tardanza registrada
103	TR-005	2026-07-21	08:30:00	17:40:00	PRESENTE	\N
104	TR-005	2026-07-22	08:05:00	17:11:00	PRESENTE	\N
105	TR-005	2026-07-23	08:00:00	18:28:00	PRESENTE	\N
106	TR-005	2026-07-24	09:09:00	17:14:00	PRESENTE	\N
107	TR-005	2026-07-27	09:22:00	18:04:00	PRESENTE	\N
108	TR-005	2026-07-28	09:25:00	19:37:00	PRESENTE	\N
109	TR-005	2026-07-29	08:13:00	17:34:00	PRESENTE	\N
110	TR-005	2026-07-30	08:29:00	18:52:00	PRESENTE	\N
111	TR-006	2026-07-01	08:05:00	18:38:00	PRESENTE	\N
112	TR-006	2026-07-02	09:14:00	17:29:00	PRESENTE	\N
113	TR-006	2026-07-03	09:30:00	18:32:00	PRESENTE	\N
114	TR-006	2026-07-06	09:02:00	19:02:00	PRESENTE	\N
115	TR-006	2026-07-07	09:28:00	19:38:00	TARDANZA	Tardanza registrada
116	TR-006	2026-07-08	08:07:00	19:53:00	PRESENTE	\N
117	TR-006	2026-07-09	09:23:00	18:48:00	TARDANZA	Tardanza registrada
118	TR-006	2026-07-10	09:18:00	17:48:00	PRESENTE	\N
119	TR-006	2026-07-13	09:16:00	19:28:00	PRESENTE	\N
120	TR-006	2026-07-14	09:10:00	19:40:00	TARDANZA	Tardanza registrada
121	TR-006	2026-07-15	08:15:00	18:26:00	PRESENTE	\N
122	TR-006	2026-07-16	08:27:00	17:21:00	PRESENTE	\N
123	TR-006	2026-07-17	09:09:00	19:25:00	PRESENTE	\N
124	TR-006	2026-07-20	08:14:00	17:20:00	PRESENTE	\N
125	TR-006	2026-07-21	08:24:00	18:55:00	PRESENTE	\N
126	TR-006	2026-07-22	08:21:00	19:29:00	PRESENTE	\N
127	TR-006	2026-07-23	08:16:00	18:39:00	PRESENTE	\N
128	TR-006	2026-07-24	09:24:00	17:13:00	PRESENTE	\N
129	TR-006	2026-07-27	08:29:00	18:28:00	PRESENTE	\N
130	TR-006	2026-07-28	09:20:00	18:01:00	TARDANZA	Tardanza registrada
131	TR-006	2026-07-29	\N	\N	PERMISO	Con permiso
132	TR-006	2026-07-30	08:22:00	17:19:00	PRESENTE	\N
133	TR-007	2026-07-01	09:02:00	17:53:00	PRESENTE	\N
134	TR-007	2026-07-02	09:19:00	18:41:00	TARDANZA	Tardanza registrada
135	TR-007	2026-07-03	09:29:00	19:18:00	PRESENTE	\N
136	TR-007	2026-07-06	09:13:00	18:30:00	PRESENTE	\N
137	TR-007	2026-07-07	08:12:00	17:58:00	PRESENTE	\N
138	TR-007	2026-07-08	08:27:00	17:17:00	PRESENTE	\N
139	TR-007	2026-07-09	09:10:00	19:17:00	PRESENTE	\N
140	TR-007	2026-07-10	09:23:00	18:53:00	PRESENTE	\N
141	TR-007	2026-07-13	09:27:00	17:28:00	PRESENTE	\N
142	TR-007	2026-07-14	09:10:00	19:48:00	PRESENTE	\N
143	TR-007	2026-07-15	09:29:00	18:55:00	PRESENTE	\N
144	TR-007	2026-07-16	08:18:00	18:14:00	PRESENTE	\N
145	TR-007	2026-07-17	09:18:00	18:20:00	TARDANZA	Tardanza registrada
146	TR-007	2026-07-20	09:12:00	19:50:00	PRESENTE	\N
147	TR-007	2026-07-21	08:15:00	17:08:00	PRESENTE	\N
148	TR-007	2026-07-22	09:27:00	17:55:00	PRESENTE	\N
149	TR-007	2026-07-23	08:16:00	18:00:00	PRESENTE	\N
150	TR-007	2026-07-24	09:27:00	19:09:00	PRESENTE	\N
151	TR-007	2026-07-27	09:10:00	19:44:00	PRESENTE	\N
152	TR-007	2026-07-28	08:27:00	18:54:00	PRESENTE	\N
153	TR-007	2026-07-29	09:30:00	18:40:00	PRESENTE	\N
154	TR-007	2026-07-30	09:27:00	19:02:00	PRESENTE	\N
155	TR-008	2026-07-01	08:20:00	19:58:00	PRESENTE	\N
156	TR-008	2026-07-02	08:23:00	17:27:00	PRESENTE	\N
157	TR-008	2026-07-03	\N	\N	PERMISO	Con permiso
158	TR-008	2026-07-06	08:14:00	17:44:00	PRESENTE	\N
159	TR-008	2026-07-07	08:01:00	18:50:00	PRESENTE	\N
160	TR-008	2026-07-08	09:11:00	18:09:00	PRESENTE	\N
161	TR-008	2026-07-09	09:18:00	19:50:00	PRESENTE	\N
162	TR-008	2026-07-10	08:02:00	19:55:00	PRESENTE	\N
163	TR-008	2026-07-13	08:15:00	19:09:00	PRESENTE	\N
164	TR-008	2026-07-14	09:14:00	18:42:00	PRESENTE	\N
165	TR-008	2026-07-15	09:28:00	18:43:00	PRESENTE	\N
166	TR-008	2026-07-16	08:14:00	18:37:00	PRESENTE	\N
167	TR-008	2026-07-17	09:22:00	18:29:00	PRESENTE	\N
168	TR-008	2026-07-20	08:12:00	18:06:00	PRESENTE	\N
169	TR-008	2026-07-21	09:18:00	18:44:00	PRESENTE	\N
170	TR-008	2026-07-22	09:08:00	17:36:00	PRESENTE	\N
171	TR-008	2026-07-23	09:29:00	18:58:00	TARDANZA	Tardanza registrada
172	TR-008	2026-07-24	09:26:00	18:49:00	PRESENTE	\N
173	TR-008	2026-07-27	09:07:00	19:12:00	PRESENTE	\N
174	TR-008	2026-07-28	08:20:00	17:57:00	PRESENTE	\N
175	TR-008	2026-07-29	08:09:00	18:02:00	PRESENTE	\N
176	TR-008	2026-07-30	08:02:00	18:20:00	PRESENTE	\N
177	TR-009	2026-07-01	08:06:00	17:50:00	PRESENTE	\N
178	TR-009	2026-07-02	09:16:00	19:58:00	PRESENTE	\N
179	TR-009	2026-07-03	08:08:00	18:51:00	PRESENTE	\N
180	TR-009	2026-07-06	09:25:00	17:29:00	PRESENTE	\N
181	TR-009	2026-07-07	\N	\N	FALTA	\N
182	TR-009	2026-07-08	08:27:00	19:46:00	PRESENTE	\N
183	TR-009	2026-07-09	09:30:00	19:23:00	PRESENTE	\N
184	TR-009	2026-07-10	09:00:00	18:34:00	PRESENTE	\N
185	TR-009	2026-07-13	09:21:00	19:43:00	PRESENTE	\N
186	TR-009	2026-07-14	09:26:00	19:23:00	PRESENTE	\N
187	TR-009	2026-07-15	08:15:00	17:39:00	PRESENTE	\N
188	TR-009	2026-07-16	09:22:00	19:58:00	TARDANZA	Tardanza registrada
189	TR-009	2026-07-17	08:20:00	18:58:00	PRESENTE	\N
190	TR-009	2026-07-20	09:03:00	17:02:00	PRESENTE	\N
191	TR-009	2026-07-21	\N	\N	FALTA	\N
192	TR-009	2026-07-22	09:03:00	17:15:00	PRESENTE	\N
193	TR-009	2026-07-23	09:09:00	19:29:00	TARDANZA	Tardanza registrada
194	TR-009	2026-07-24	09:18:00	19:46:00	PRESENTE	\N
195	TR-009	2026-07-27	09:20:00	17:53:00	PRESENTE	\N
196	TR-009	2026-07-28	09:30:00	18:02:00	PRESENTE	\N
197	TR-009	2026-07-29	08:14:00	18:15:00	PRESENTE	\N
198	TR-009	2026-07-30	09:08:00	19:34:00	TARDANZA	Tardanza registrada
199	TR-010	2026-07-01	09:25:00	19:03:00	TARDANZA	Tardanza registrada
200	TR-010	2026-07-02	08:30:00	17:54:00	PRESENTE	\N
201	TR-010	2026-07-03	08:21:00	17:41:00	PRESENTE	\N
202	TR-010	2026-07-06	08:01:00	18:15:00	PRESENTE	\N
203	TR-010	2026-07-07	\N	\N	PERMISO	Con permiso
204	TR-010	2026-07-08	08:02:00	19:13:00	PRESENTE	\N
205	TR-010	2026-07-09	08:10:00	17:50:00	PRESENTE	\N
206	TR-010	2026-07-10	09:05:00	19:54:00	TARDANZA	Tardanza registrada
207	TR-010	2026-07-13	\N	\N	PERMISO	Con permiso
208	TR-010	2026-07-14	\N	\N	PERMISO	Con permiso
209	TR-010	2026-07-15	08:03:00	19:55:00	PRESENTE	\N
210	TR-010	2026-07-16	08:11:00	17:37:00	PRESENTE	\N
211	TR-010	2026-07-17	08:08:00	17:08:00	PRESENTE	\N
212	TR-010	2026-07-20	08:23:00	17:30:00	PRESENTE	\N
213	TR-010	2026-07-21	09:16:00	19:06:00	PRESENTE	\N
214	TR-010	2026-07-22	08:30:00	19:02:00	PRESENTE	\N
215	TR-010	2026-07-23	09:14:00	19:01:00	PRESENTE	\N
216	TR-010	2026-07-24	09:27:00	18:27:00	PRESENTE	\N
217	TR-010	2026-07-27	09:22:00	18:04:00	PRESENTE	\N
218	TR-010	2026-07-28	09:15:00	18:04:00	TARDANZA	Tardanza registrada
219	TR-010	2026-07-29	09:12:00	19:33:00	PRESENTE	\N
220	TR-010	2026-07-30	09:03:00	19:07:00	PRESENTE	\N
221	TR-011	2026-07-01	09:25:00	18:27:00	TARDANZA	Tardanza registrada
222	TR-011	2026-07-02	08:13:00	18:52:00	PRESENTE	\N
223	TR-011	2026-07-03	09:23:00	17:20:00	PRESENTE	\N
224	TR-011	2026-07-06	09:11:00	17:43:00	PRESENTE	\N
225	TR-011	2026-07-07	09:07:00	18:53:00	TARDANZA	Tardanza registrada
226	TR-011	2026-07-08	09:03:00	19:47:00	PRESENTE	\N
227	TR-011	2026-07-09	08:17:00	17:37:00	PRESENTE	\N
228	TR-011	2026-07-10	\N	\N	FALTA	\N
229	TR-011	2026-07-13	08:13:00	18:55:00	PRESENTE	\N
230	TR-011	2026-07-14	09:27:00	19:03:00	PRESENTE	\N
231	TR-011	2026-07-15	\N	\N	FALTA	\N
232	TR-011	2026-07-16	09:03:00	19:32:00	PRESENTE	\N
233	TR-011	2026-07-17	09:07:00	17:22:00	PRESENTE	\N
234	TR-011	2026-07-20	09:03:00	18:36:00	PRESENTE	\N
235	TR-011	2026-07-21	09:27:00	19:49:00	PRESENTE	\N
236	TR-011	2026-07-22	08:19:00	19:53:00	PRESENTE	\N
237	TR-011	2026-07-23	08:05:00	18:44:00	PRESENTE	\N
238	TR-011	2026-07-24	09:11:00	17:11:00	PRESENTE	\N
239	TR-011	2026-07-27	09:23:00	19:04:00	TARDANZA	Tardanza registrada
240	TR-011	2026-07-28	08:02:00	19:33:00	PRESENTE	\N
241	TR-011	2026-07-29	09:14:00	18:10:00	PRESENTE	\N
242	TR-011	2026-07-30	09:24:00	19:38:00	PRESENTE	\N
243	TR-012	2026-07-01	08:04:00	17:48:00	PRESENTE	\N
244	TR-012	2026-07-02	08:08:00	18:42:00	PRESENTE	\N
245	TR-012	2026-07-03	09:13:00	18:13:00	PRESENTE	\N
246	TR-012	2026-07-06	08:11:00	18:07:00	PRESENTE	\N
247	TR-012	2026-07-07	09:16:00	19:19:00	PRESENTE	\N
248	TR-012	2026-07-08	09:19:00	17:00:00	PRESENTE	\N
249	TR-012	2026-07-09	08:24:00	17:48:00	PRESENTE	\N
250	TR-012	2026-07-10	09:03:00	17:31:00	PRESENTE	\N
251	TR-012	2026-07-13	08:04:00	18:34:00	PRESENTE	\N
252	TR-012	2026-07-14	09:02:00	18:55:00	PRESENTE	\N
253	TR-012	2026-07-15	09:00:00	18:58:00	PRESENTE	\N
254	TR-012	2026-07-16	09:18:00	18:36:00	PRESENTE	\N
255	TR-012	2026-07-17	09:09:00	17:25:00	PRESENTE	\N
256	TR-012	2026-07-20	09:05:00	19:29:00	PRESENTE	\N
257	TR-012	2026-07-21	09:02:00	18:54:00	PRESENTE	\N
258	TR-012	2026-07-22	09:18:00	18:33:00	PRESENTE	\N
259	TR-012	2026-07-23	09:23:00	18:14:00	PRESENTE	\N
260	TR-012	2026-07-24	08:02:00	19:40:00	PRESENTE	\N
261	TR-012	2026-07-27	08:28:00	18:22:00	PRESENTE	\N
262	TR-012	2026-07-28	08:07:00	17:09:00	PRESENTE	\N
263	TR-012	2026-07-29	08:19:00	17:48:00	PRESENTE	\N
264	TR-012	2026-07-30	08:05:00	19:31:00	PRESENTE	\N
265	TR-013	2026-07-01	09:21:00	19:41:00	PRESENTE	\N
266	TR-013	2026-07-02	09:27:00	19:20:00	PRESENTE	\N
267	TR-013	2026-07-03	08:15:00	18:40:00	PRESENTE	\N
268	TR-013	2026-07-06	09:18:00	17:22:00	PRESENTE	\N
269	TR-013	2026-07-07	09:14:00	18:02:00	PRESENTE	\N
270	TR-013	2026-07-08	09:02:00	19:55:00	PRESENTE	\N
271	TR-013	2026-07-09	\N	\N	PERMISO	Con permiso
272	TR-013	2026-07-10	09:14:00	19:35:00	PRESENTE	\N
273	TR-013	2026-07-13	\N	\N	FALTA	\N
274	TR-013	2026-07-14	08:14:00	19:41:00	PRESENTE	\N
275	TR-013	2026-07-15	09:16:00	17:03:00	PRESENTE	\N
276	TR-013	2026-07-16	09:22:00	17:32:00	PRESENTE	\N
277	TR-013	2026-07-17	08:07:00	19:28:00	PRESENTE	\N
278	TR-013	2026-07-20	\N	\N	PERMISO	Con permiso
279	TR-013	2026-07-21	08:11:00	18:58:00	PRESENTE	\N
280	TR-013	2026-07-22	09:24:00	18:43:00	PRESENTE	\N
281	TR-013	2026-07-23	09:02:00	18:06:00	PRESENTE	\N
282	TR-013	2026-07-24	09:09:00	18:46:00	PRESENTE	\N
283	TR-013	2026-07-27	09:24:00	18:21:00	TARDANZA	Tardanza registrada
284	TR-013	2026-07-28	08:29:00	18:19:00	PRESENTE	\N
285	TR-013	2026-07-29	\N	\N	FALTA	\N
286	TR-013	2026-07-30	09:04:00	19:45:00	PRESENTE	\N
287	TR-014	2026-07-01	\N	\N	FALTA	\N
288	TR-014	2026-07-02	09:20:00	18:52:00	PRESENTE	\N
289	TR-014	2026-07-03	08:20:00	19:27:00	PRESENTE	\N
290	TR-014	2026-07-06	08:11:00	18:11:00	PRESENTE	\N
291	TR-014	2026-07-07	\N	\N	FALTA	\N
292	TR-014	2026-07-08	09:06:00	17:08:00	PRESENTE	\N
293	TR-014	2026-07-09	09:27:00	17:32:00	PRESENTE	\N
294	TR-014	2026-07-10	08:21:00	18:56:00	PRESENTE	\N
295	TR-014	2026-07-13	08:19:00	18:09:00	PRESENTE	\N
296	TR-014	2026-07-14	08:23:00	18:02:00	PRESENTE	\N
297	TR-014	2026-07-15	08:14:00	19:18:00	PRESENTE	\N
298	TR-014	2026-07-16	09:07:00	19:15:00	PRESENTE	\N
299	TR-014	2026-07-17	09:28:00	17:23:00	PRESENTE	\N
300	TR-014	2026-07-20	09:14:00	18:49:00	PRESENTE	\N
301	TR-014	2026-07-21	09:30:00	17:52:00	PRESENTE	\N
302	TR-014	2026-07-22	08:27:00	18:03:00	PRESENTE	\N
303	TR-014	2026-07-23	09:17:00	17:45:00	PRESENTE	\N
304	TR-014	2026-07-24	08:09:00	17:48:00	PRESENTE	\N
305	TR-014	2026-07-27	09:28:00	19:09:00	PRESENTE	\N
306	TR-014	2026-07-28	08:30:00	17:52:00	PRESENTE	\N
307	TR-014	2026-07-29	09:29:00	17:26:00	PRESENTE	\N
308	TR-014	2026-07-30	09:07:00	18:05:00	PRESENTE	\N
309	TR-015	2026-07-01	08:10:00	17:53:00	PRESENTE	\N
310	TR-015	2026-07-02	09:25:00	17:08:00	PRESENTE	\N
311	TR-015	2026-07-03	09:22:00	17:48:00	PRESENTE	\N
312	TR-015	2026-07-06	09:19:00	17:57:00	PRESENTE	\N
313	TR-015	2026-07-07	09:06:00	17:35:00	PRESENTE	\N
314	TR-015	2026-07-08	\N	\N	FALTA	\N
315	TR-015	2026-07-09	09:03:00	18:15:00	PRESENTE	\N
316	TR-015	2026-07-10	08:07:00	18:40:00	PRESENTE	\N
317	TR-015	2026-07-13	09:02:00	17:53:00	PRESENTE	\N
318	TR-015	2026-07-14	09:24:00	18:40:00	TARDANZA	Tardanza registrada
319	TR-015	2026-07-15	08:22:00	17:18:00	PRESENTE	\N
320	TR-015	2026-07-16	09:07:00	19:26:00	PRESENTE	\N
321	TR-015	2026-07-17	08:16:00	18:04:00	PRESENTE	\N
322	TR-015	2026-07-20	\N	\N	FALTA	\N
323	TR-015	2026-07-21	08:12:00	18:02:00	PRESENTE	\N
324	TR-015	2026-07-22	09:08:00	19:01:00	PRESENTE	\N
325	TR-015	2026-07-23	08:11:00	17:46:00	PRESENTE	\N
326	TR-015	2026-07-24	08:24:00	19:47:00	PRESENTE	\N
327	TR-015	2026-07-27	08:01:00	18:34:00	PRESENTE	\N
328	TR-015	2026-07-28	08:26:00	19:29:00	PRESENTE	\N
329	TR-015	2026-07-29	\N	\N	PERMISO	Con permiso
330	TR-015	2026-07-30	08:25:00	17:04:00	PRESENTE	\N
331	TR-016	2026-07-01	09:01:00	18:12:00	PRESENTE	\N
332	TR-016	2026-07-02	08:28:00	17:20:00	PRESENTE	\N
333	TR-016	2026-07-03	\N	\N	FALTA	\N
334	TR-016	2026-07-06	09:08:00	17:48:00	PRESENTE	\N
335	TR-016	2026-07-07	09:11:00	17:55:00	PRESENTE	\N
336	TR-016	2026-07-08	09:03:00	18:27:00	PRESENTE	\N
337	TR-016	2026-07-09	09:28:00	19:57:00	TARDANZA	Tardanza registrada
338	TR-016	2026-07-10	\N	\N	FALTA	\N
339	TR-016	2026-07-13	08:15:00	19:31:00	PRESENTE	\N
340	TR-016	2026-07-14	09:25:00	17:46:00	PRESENTE	\N
341	TR-016	2026-07-15	09:19:00	17:34:00	PRESENTE	\N
342	TR-016	2026-07-16	08:02:00	18:42:00	PRESENTE	\N
343	TR-016	2026-07-17	09:19:00	19:27:00	PRESENTE	\N
344	TR-016	2026-07-20	09:11:00	18:02:00	PRESENTE	\N
345	TR-016	2026-07-21	09:19:00	18:17:00	PRESENTE	\N
346	TR-016	2026-07-22	08:02:00	19:40:00	PRESENTE	\N
347	TR-016	2026-07-23	08:30:00	17:09:00	PRESENTE	\N
348	TR-016	2026-07-24	09:01:00	17:04:00	PRESENTE	\N
349	TR-016	2026-07-27	09:11:00	18:36:00	PRESENTE	\N
350	TR-016	2026-07-28	08:21:00	18:23:00	PRESENTE	\N
351	TR-016	2026-07-29	08:18:00	17:33:00	PRESENTE	\N
352	TR-016	2026-07-30	09:20:00	18:15:00	PRESENTE	\N
353	TR-017	2026-07-01	\N	\N	FALTA	\N
354	TR-017	2026-07-02	08:15:00	19:24:00	PRESENTE	\N
355	TR-017	2026-07-03	09:08:00	19:49:00	TARDANZA	Tardanza registrada
356	TR-017	2026-07-06	09:06:00	19:18:00	PRESENTE	\N
357	TR-017	2026-07-07	09:06:00	17:08:00	PRESENTE	\N
358	TR-017	2026-07-08	09:19:00	18:57:00	TARDANZA	Tardanza registrada
359	TR-017	2026-07-09	08:25:00	19:54:00	PRESENTE	\N
360	TR-017	2026-07-10	\N	\N	PERMISO	Con permiso
361	TR-017	2026-07-13	08:17:00	19:18:00	PRESENTE	\N
362	TR-017	2026-07-14	09:10:00	18:50:00	TARDANZA	Tardanza registrada
363	TR-017	2026-07-15	08:03:00	17:50:00	PRESENTE	\N
364	TR-017	2026-07-16	09:00:00	18:35:00	PRESENTE	\N
365	TR-017	2026-07-17	09:25:00	19:08:00	PRESENTE	\N
366	TR-017	2026-07-20	08:02:00	18:25:00	PRESENTE	\N
367	TR-017	2026-07-21	\N	\N	PERMISO	Con permiso
368	TR-017	2026-07-22	09:24:00	18:52:00	PRESENTE	\N
369	TR-017	2026-07-23	08:10:00	19:04:00	PRESENTE	\N
370	TR-017	2026-07-24	09:04:00	19:40:00	PRESENTE	\N
371	TR-017	2026-07-27	08:13:00	19:58:00	PRESENTE	\N
372	TR-017	2026-07-28	09:08:00	18:19:00	TARDANZA	Tardanza registrada
373	TR-017	2026-07-29	09:29:00	19:14:00	PRESENTE	\N
374	TR-017	2026-07-30	09:27:00	17:16:00	PRESENTE	\N
375	TR-018	2026-07-01	09:04:00	19:19:00	PRESENTE	\N
376	TR-018	2026-07-02	08:16:00	19:10:00	PRESENTE	\N
377	TR-018	2026-07-03	08:05:00	19:39:00	PRESENTE	\N
378	TR-018	2026-07-06	09:26:00	19:02:00	PRESENTE	\N
379	TR-018	2026-07-07	08:02:00	17:41:00	PRESENTE	\N
380	TR-018	2026-07-08	09:20:00	17:49:00	PRESENTE	\N
381	TR-018	2026-07-09	08:15:00	19:34:00	PRESENTE	\N
382	TR-018	2026-07-10	09:15:00	17:51:00	PRESENTE	\N
383	TR-018	2026-07-13	09:09:00	18:04:00	PRESENTE	\N
384	TR-018	2026-07-14	08:14:00	18:30:00	PRESENTE	\N
385	TR-018	2026-07-15	09:19:00	17:20:00	PRESENTE	\N
386	TR-018	2026-07-16	09:15:00	19:25:00	TARDANZA	Tardanza registrada
387	TR-018	2026-07-17	09:16:00	19:06:00	PRESENTE	\N
388	TR-018	2026-07-20	09:03:00	18:28:00	PRESENTE	\N
389	TR-018	2026-07-21	08:01:00	18:24:00	PRESENTE	\N
390	TR-018	2026-07-22	09:18:00	18:55:00	TARDANZA	Tardanza registrada
391	TR-018	2026-07-23	09:15:00	19:12:00	TARDANZA	Tardanza registrada
392	TR-018	2026-07-24	09:16:00	18:31:00	PRESENTE	\N
393	TR-018	2026-07-27	09:20:00	18:05:00	TARDANZA	Tardanza registrada
394	TR-018	2026-07-28	\N	\N	FALTA	\N
395	TR-018	2026-07-29	08:06:00	19:22:00	PRESENTE	\N
396	TR-018	2026-07-30	09:15:00	19:56:00	PRESENTE	\N
397	TR-019	2026-07-01	09:09:00	19:00:00	PRESENTE	\N
398	TR-019	2026-07-02	09:04:00	18:46:00	PRESENTE	\N
399	TR-019	2026-07-03	09:11:00	17:25:00	PRESENTE	\N
400	TR-019	2026-07-06	08:11:00	19:18:00	PRESENTE	\N
401	TR-019	2026-07-07	09:24:00	19:17:00	PRESENTE	\N
402	TR-019	2026-07-08	08:04:00	17:25:00	PRESENTE	\N
403	TR-019	2026-07-09	09:17:00	18:48:00	PRESENTE	\N
404	TR-019	2026-07-10	09:16:00	17:02:00	PRESENTE	\N
405	TR-019	2026-07-13	09:25:00	18:33:00	PRESENTE	\N
406	TR-019	2026-07-14	08:10:00	19:20:00	PRESENTE	\N
407	TR-019	2026-07-15	09:18:00	18:32:00	PRESENTE	\N
408	TR-019	2026-07-16	09:22:00	19:19:00	PRESENTE	\N
409	TR-019	2026-07-17	08:11:00	18:43:00	PRESENTE	\N
410	TR-019	2026-07-20	09:18:00	18:50:00	PRESENTE	\N
411	TR-019	2026-07-21	09:27:00	18:38:00	TARDANZA	Tardanza registrada
412	TR-019	2026-07-22	08:23:00	17:37:00	PRESENTE	\N
413	TR-019	2026-07-23	09:04:00	19:15:00	PRESENTE	\N
414	TR-019	2026-07-24	08:06:00	17:28:00	PRESENTE	\N
415	TR-019	2026-07-27	08:13:00	19:13:00	PRESENTE	\N
416	TR-019	2026-07-28	09:27:00	19:46:00	PRESENTE	\N
417	TR-019	2026-07-29	08:16:00	17:35:00	PRESENTE	\N
418	TR-019	2026-07-30	09:16:00	18:20:00	PRESENTE	\N
419	TR-020	2026-07-01	\N	\N	FALTA	\N
420	TR-020	2026-07-02	09:17:00	18:43:00	PRESENTE	\N
421	TR-020	2026-07-03	09:19:00	18:12:00	PRESENTE	\N
422	TR-020	2026-07-06	\N	\N	FALTA	\N
423	TR-020	2026-07-07	09:07:00	18:49:00	PRESENTE	\N
424	TR-020	2026-07-08	08:22:00	19:31:00	PRESENTE	\N
425	TR-020	2026-07-09	09:17:00	19:17:00	PRESENTE	\N
426	TR-020	2026-07-10	09:28:00	18:52:00	PRESENTE	\N
427	TR-020	2026-07-13	08:09:00	17:18:00	PRESENTE	\N
428	TR-020	2026-07-14	\N	\N	FALTA	\N
429	TR-020	2026-07-15	09:20:00	18:47:00	PRESENTE	\N
430	TR-020	2026-07-16	08:26:00	19:17:00	PRESENTE	\N
431	TR-020	2026-07-17	\N	\N	FALTA	\N
432	TR-020	2026-07-20	08:03:00	19:47:00	PRESENTE	\N
433	TR-020	2026-07-21	08:01:00	19:57:00	PRESENTE	\N
434	TR-020	2026-07-22	08:01:00	17:26:00	PRESENTE	\N
435	TR-020	2026-07-23	09:03:00	19:49:00	PRESENTE	\N
436	TR-020	2026-07-24	08:13:00	19:59:00	PRESENTE	\N
437	TR-020	2026-07-27	09:20:00	19:41:00	TARDANZA	Tardanza registrada
438	TR-020	2026-07-28	09:10:00	18:41:00	PRESENTE	\N
439	TR-020	2026-07-29	08:20:00	19:14:00	PRESENTE	\N
440	TR-020	2026-07-30	08:29:00	17:26:00	PRESENTE	\N
441	TR-021	2026-07-01	09:10:00	18:53:00	TARDANZA	Tardanza registrada
442	TR-021	2026-07-02	09:05:00	19:55:00	PRESENTE	\N
443	TR-021	2026-07-03	09:06:00	18:19:00	TARDANZA	Tardanza registrada
444	TR-021	2026-07-06	08:29:00	18:18:00	PRESENTE	\N
445	TR-021	2026-07-07	09:28:00	17:54:00	PRESENTE	\N
446	TR-021	2026-07-08	09:06:00	17:21:00	PRESENTE	\N
447	TR-021	2026-07-09	09:20:00	18:45:00	PRESENTE	\N
448	TR-021	2026-07-10	09:25:00	18:36:00	PRESENTE	\N
449	TR-021	2026-07-13	08:05:00	19:54:00	PRESENTE	\N
450	TR-021	2026-07-14	09:26:00	18:32:00	PRESENTE	\N
451	TR-021	2026-07-15	09:21:00	17:11:00	PRESENTE	\N
452	TR-021	2026-07-16	\N	\N	PERMISO	Con permiso
453	TR-021	2026-07-17	08:00:00	18:24:00	PRESENTE	\N
454	TR-021	2026-07-20	09:30:00	18:19:00	PRESENTE	\N
455	TR-021	2026-07-21	08:08:00	19:23:00	PRESENTE	\N
456	TR-021	2026-07-22	08:21:00	17:29:00	PRESENTE	\N
457	TR-021	2026-07-23	09:21:00	19:59:00	PRESENTE	\N
458	TR-021	2026-07-24	09:27:00	19:44:00	TARDANZA	Tardanza registrada
459	TR-021	2026-07-27	09:11:00	19:14:00	PRESENTE	\N
460	TR-021	2026-07-28	08:15:00	17:29:00	PRESENTE	\N
461	TR-021	2026-07-29	09:13:00	19:35:00	PRESENTE	\N
462	TR-021	2026-07-30	09:29:00	18:48:00	TARDANZA	Tardanza registrada
463	TR-022	2026-07-01	08:16:00	18:33:00	PRESENTE	\N
464	TR-022	2026-07-02	08:29:00	19:07:00	PRESENTE	\N
465	TR-022	2026-07-03	08:18:00	19:09:00	PRESENTE	\N
466	TR-022	2026-07-06	09:03:00	19:13:00	PRESENTE	\N
467	TR-022	2026-07-07	09:02:00	19:28:00	PRESENTE	\N
468	TR-022	2026-07-08	09:04:00	19:26:00	PRESENTE	\N
469	TR-022	2026-07-09	08:17:00	18:43:00	PRESENTE	\N
470	TR-022	2026-07-10	08:12:00	18:52:00	PRESENTE	\N
471	TR-022	2026-07-13	08:18:00	17:02:00	PRESENTE	\N
472	TR-022	2026-07-14	08:17:00	17:59:00	PRESENTE	\N
473	TR-022	2026-07-15	09:20:00	18:18:00	TARDANZA	Tardanza registrada
474	TR-022	2026-07-16	08:24:00	19:46:00	PRESENTE	\N
475	TR-022	2026-07-17	09:11:00	18:28:00	PRESENTE	\N
476	TR-022	2026-07-20	09:17:00	19:05:00	TARDANZA	Tardanza registrada
477	TR-022	2026-07-21	08:20:00	18:07:00	PRESENTE	\N
478	TR-022	2026-07-22	09:16:00	17:46:00	PRESENTE	\N
479	TR-022	2026-07-23	\N	\N	PERMISO	Con permiso
480	TR-022	2026-07-24	08:09:00	18:43:00	PRESENTE	\N
481	TR-022	2026-07-27	09:17:00	18:52:00	PRESENTE	\N
482	TR-022	2026-07-28	09:11:00	17:17:00	PRESENTE	\N
483	TR-022	2026-07-29	08:01:00	19:26:00	PRESENTE	\N
484	TR-022	2026-07-30	08:07:00	17:04:00	PRESENTE	\N
485	TR-023	2026-07-01	08:14:00	19:43:00	PRESENTE	\N
486	TR-023	2026-07-02	08:07:00	19:02:00	PRESENTE	\N
487	TR-023	2026-07-03	08:17:00	17:48:00	PRESENTE	\N
488	TR-023	2026-07-06	09:06:00	18:32:00	TARDANZA	Tardanza registrada
489	TR-023	2026-07-07	\N	\N	PERMISO	Con permiso
490	TR-023	2026-07-08	09:18:00	19:49:00	PRESENTE	\N
491	TR-023	2026-07-09	09:07:00	18:56:00	PRESENTE	\N
492	TR-023	2026-07-10	08:13:00	18:17:00	PRESENTE	\N
493	TR-023	2026-07-13	08:20:00	19:27:00	PRESENTE	\N
494	TR-023	2026-07-14	08:11:00	19:42:00	PRESENTE	\N
495	TR-023	2026-07-15	09:22:00	18:26:00	PRESENTE	\N
496	TR-023	2026-07-16	09:05:00	19:30:00	PRESENTE	\N
497	TR-023	2026-07-17	08:09:00	19:09:00	PRESENTE	\N
498	TR-023	2026-07-20	08:17:00	18:26:00	PRESENTE	\N
499	TR-023	2026-07-21	08:12:00	17:16:00	PRESENTE	\N
500	TR-023	2026-07-22	08:29:00	18:54:00	PRESENTE	\N
501	TR-023	2026-07-23	08:01:00	18:24:00	PRESENTE	\N
502	TR-023	2026-07-24	08:27:00	17:12:00	PRESENTE	\N
503	TR-023	2026-07-27	08:15:00	17:55:00	PRESENTE	\N
504	TR-023	2026-07-28	09:14:00	18:13:00	TARDANZA	Tardanza registrada
505	TR-023	2026-07-29	\N	\N	FALTA	\N
506	TR-023	2026-07-30	\N	\N	FALTA	\N
507	TR-024	2026-07-01	09:29:00	17:44:00	PRESENTE	\N
508	TR-024	2026-07-02	08:12:00	17:35:00	PRESENTE	\N
509	TR-024	2026-07-03	09:12:00	18:34:00	PRESENTE	\N
510	TR-024	2026-07-06	09:08:00	18:32:00	PRESENTE	\N
511	TR-024	2026-07-07	09:19:00	18:51:00	TARDANZA	Tardanza registrada
512	TR-024	2026-07-08	\N	\N	PERMISO	Con permiso
513	TR-024	2026-07-09	09:29:00	17:23:00	PRESENTE	\N
514	TR-024	2026-07-10	08:18:00	17:47:00	PRESENTE	\N
515	TR-024	2026-07-13	09:17:00	19:37:00	PRESENTE	\N
516	TR-024	2026-07-14	09:04:00	17:21:00	PRESENTE	\N
517	TR-024	2026-07-15	08:15:00	19:41:00	PRESENTE	\N
518	TR-024	2026-07-16	\N	\N	FALTA	\N
519	TR-024	2026-07-17	09:30:00	19:41:00	PRESENTE	\N
520	TR-024	2026-07-20	09:05:00	19:50:00	PRESENTE	\N
521	TR-024	2026-07-21	08:23:00	19:31:00	PRESENTE	\N
522	TR-024	2026-07-22	08:16:00	17:53:00	PRESENTE	\N
523	TR-024	2026-07-23	08:24:00	17:26:00	PRESENTE	\N
524	TR-024	2026-07-24	08:02:00	19:09:00	PRESENTE	\N
525	TR-024	2026-07-27	09:11:00	17:39:00	PRESENTE	\N
526	TR-024	2026-07-28	09:21:00	18:01:00	PRESENTE	\N
527	TR-024	2026-07-29	09:00:00	17:33:00	PRESENTE	\N
528	TR-024	2026-07-30	09:00:00	19:52:00	PRESENTE	\N
529	TR-025	2026-07-01	09:25:00	17:06:00	PRESENTE	\N
530	TR-025	2026-07-02	09:21:00	18:15:00	TARDANZA	Tardanza registrada
531	TR-025	2026-07-03	09:26:00	18:17:00	PRESENTE	\N
532	TR-025	2026-07-06	08:11:00	18:29:00	PRESENTE	\N
533	TR-025	2026-07-07	08:09:00	19:52:00	PRESENTE	\N
534	TR-025	2026-07-08	08:02:00	18:24:00	PRESENTE	\N
535	TR-025	2026-07-09	09:01:00	19:00:00	PRESENTE	\N
536	TR-025	2026-07-10	08:15:00	18:41:00	PRESENTE	\N
537	TR-025	2026-07-13	08:28:00	19:58:00	PRESENTE	\N
538	TR-025	2026-07-14	08:28:00	19:56:00	PRESENTE	\N
539	TR-025	2026-07-15	09:01:00	17:43:00	PRESENTE	\N
540	TR-025	2026-07-16	09:22:00	18:11:00	TARDANZA	Tardanza registrada
541	TR-025	2026-07-17	09:15:00	18:13:00	TARDANZA	Tardanza registrada
542	TR-025	2026-07-20	09:29:00	17:19:00	PRESENTE	\N
543	TR-025	2026-07-21	08:18:00	18:43:00	PRESENTE	\N
544	TR-025	2026-07-22	09:15:00	19:48:00	TARDANZA	Tardanza registrada
545	TR-025	2026-07-23	08:16:00	19:22:00	PRESENTE	\N
546	TR-025	2026-07-24	09:07:00	17:21:00	PRESENTE	\N
547	TR-025	2026-07-27	09:24:00	18:01:00	PRESENTE	\N
548	TR-025	2026-07-28	09:15:00	17:22:00	PRESENTE	\N
549	TR-025	2026-07-29	09:13:00	17:43:00	PRESENTE	\N
550	TR-025	2026-07-30	09:02:00	19:18:00	PRESENTE	\N
551	TR-026	2026-07-01	08:02:00	18:09:00	PRESENTE	\N
552	TR-026	2026-07-02	08:23:00	18:20:00	PRESENTE	\N
553	TR-026	2026-07-03	08:00:00	18:28:00	PRESENTE	\N
554	TR-026	2026-07-06	09:03:00	17:05:00	PRESENTE	\N
555	TR-026	2026-07-07	09:17:00	19:32:00	PRESENTE	\N
556	TR-026	2026-07-08	08:02:00	18:35:00	PRESENTE	\N
557	TR-026	2026-07-09	09:27:00	18:00:00	PRESENTE	\N
558	TR-026	2026-07-10	09:24:00	17:46:00	PRESENTE	\N
559	TR-026	2026-07-13	09:12:00	18:43:00	TARDANZA	Tardanza registrada
560	TR-026	2026-07-14	08:08:00	18:17:00	PRESENTE	\N
561	TR-026	2026-07-15	08:05:00	18:17:00	PRESENTE	\N
562	TR-026	2026-07-16	09:25:00	17:23:00	PRESENTE	\N
563	TR-026	2026-07-17	08:23:00	19:31:00	PRESENTE	\N
564	TR-026	2026-07-20	08:14:00	17:08:00	PRESENTE	\N
565	TR-026	2026-07-21	09:10:00	19:24:00	PRESENTE	\N
566	TR-026	2026-07-22	09:14:00	18:27:00	PRESENTE	\N
567	TR-026	2026-07-23	08:09:00	18:38:00	PRESENTE	\N
568	TR-026	2026-07-24	\N	\N	FALTA	\N
569	TR-026	2026-07-27	09:05:00	18:20:00	PRESENTE	\N
570	TR-026	2026-07-28	09:30:00	19:50:00	PRESENTE	\N
571	TR-026	2026-07-29	09:08:00	18:23:00	PRESENTE	\N
572	TR-026	2026-07-30	08:18:00	19:11:00	PRESENTE	\N
573	TR-027	2026-07-01	08:30:00	19:29:00	PRESENTE	\N
574	TR-027	2026-07-02	\N	\N	FALTA	\N
575	TR-027	2026-07-03	09:26:00	19:04:00	PRESENTE	\N
576	TR-027	2026-07-06	09:21:00	18:08:00	PRESENTE	\N
577	TR-027	2026-07-07	08:08:00	19:09:00	PRESENTE	\N
578	TR-027	2026-07-08	09:02:00	18:38:00	PRESENTE	\N
579	TR-027	2026-07-09	09:17:00	19:59:00	PRESENTE	\N
580	TR-027	2026-07-10	09:27:00	19:34:00	TARDANZA	Tardanza registrada
581	TR-027	2026-07-13	09:22:00	19:38:00	PRESENTE	\N
582	TR-027	2026-07-14	08:03:00	17:42:00	PRESENTE	\N
583	TR-027	2026-07-15	08:20:00	19:02:00	PRESENTE	\N
584	TR-027	2026-07-16	09:30:00	18:50:00	PRESENTE	\N
585	TR-027	2026-07-17	08:03:00	18:14:00	PRESENTE	\N
586	TR-027	2026-07-20	08:14:00	18:25:00	PRESENTE	\N
587	TR-027	2026-07-21	08:11:00	17:30:00	PRESENTE	\N
588	TR-027	2026-07-22	09:29:00	17:07:00	PRESENTE	\N
589	TR-027	2026-07-23	08:11:00	18:21:00	PRESENTE	\N
590	TR-027	2026-07-24	08:16:00	18:22:00	PRESENTE	\N
591	TR-027	2026-07-27	09:23:00	19:28:00	PRESENTE	\N
592	TR-027	2026-07-28	09:01:00	19:07:00	PRESENTE	\N
593	TR-027	2026-07-29	09:20:00	17:43:00	PRESENTE	\N
594	TR-027	2026-07-30	08:16:00	17:35:00	PRESENTE	\N
595	TR-028	2026-07-01	09:30:00	18:14:00	PRESENTE	\N
596	TR-028	2026-07-02	08:05:00	19:42:00	PRESENTE	\N
597	TR-028	2026-07-03	08:23:00	19:56:00	PRESENTE	\N
598	TR-028	2026-07-06	09:12:00	17:45:00	PRESENTE	\N
599	TR-028	2026-07-07	09:24:00	19:51:00	PRESENTE	\N
600	TR-028	2026-07-08	08:25:00	19:11:00	PRESENTE	\N
601	TR-028	2026-07-09	08:14:00	17:16:00	PRESENTE	\N
602	TR-028	2026-07-10	09:16:00	19:20:00	PRESENTE	\N
603	TR-028	2026-07-13	09:18:00	17:22:00	PRESENTE	\N
604	TR-028	2026-07-14	09:19:00	17:52:00	PRESENTE	\N
605	TR-028	2026-07-15	09:29:00	19:37:00	PRESENTE	\N
606	TR-028	2026-07-16	08:10:00	17:15:00	PRESENTE	\N
607	TR-028	2026-07-17	08:11:00	19:09:00	PRESENTE	\N
608	TR-028	2026-07-20	09:19:00	17:36:00	PRESENTE	\N
609	TR-028	2026-07-21	08:15:00	19:34:00	PRESENTE	\N
610	TR-028	2026-07-22	08:17:00	17:31:00	PRESENTE	\N
611	TR-028	2026-07-23	08:10:00	18:39:00	PRESENTE	\N
612	TR-028	2026-07-24	09:30:00	17:31:00	PRESENTE	\N
613	TR-028	2026-07-27	09:30:00	19:32:00	PRESENTE	\N
614	TR-028	2026-07-28	09:21:00	18:26:00	PRESENTE	\N
615	TR-028	2026-07-29	09:15:00	17:05:00	PRESENTE	\N
616	TR-028	2026-07-30	08:09:00	17:17:00	PRESENTE	\N
617	TR-029	2026-07-01	09:05:00	18:36:00	PRESENTE	\N
618	TR-029	2026-07-02	09:17:00	19:07:00	PRESENTE	\N
619	TR-029	2026-07-03	09:24:00	19:52:00	PRESENTE	\N
620	TR-029	2026-07-06	\N	\N	PERMISO	Con permiso
621	TR-029	2026-07-07	08:24:00	19:28:00	PRESENTE	\N
622	TR-029	2026-07-08	09:03:00	19:53:00	PRESENTE	\N
623	TR-029	2026-07-09	08:09:00	17:28:00	PRESENTE	\N
624	TR-029	2026-07-10	08:14:00	17:49:00	PRESENTE	\N
625	TR-029	2026-07-13	08:25:00	19:37:00	PRESENTE	\N
626	TR-029	2026-07-14	09:05:00	19:08:00	PRESENTE	\N
627	TR-029	2026-07-15	08:25:00	17:36:00	PRESENTE	\N
628	TR-029	2026-07-16	09:19:00	19:10:00	PRESENTE	\N
629	TR-029	2026-07-17	09:09:00	19:17:00	PRESENTE	\N
630	TR-029	2026-07-20	\N	\N	FALTA	\N
631	TR-029	2026-07-21	08:04:00	18:58:00	PRESENTE	\N
632	TR-029	2026-07-22	09:27:00	19:08:00	PRESENTE	\N
633	TR-029	2026-07-23	08:07:00	17:45:00	PRESENTE	\N
634	TR-029	2026-07-24	08:24:00	19:25:00	PRESENTE	\N
635	TR-029	2026-07-27	09:20:00	18:24:00	PRESENTE	\N
636	TR-029	2026-07-28	08:12:00	19:47:00	PRESENTE	\N
637	TR-029	2026-07-29	09:14:00	18:20:00	PRESENTE	\N
638	TR-029	2026-07-30	08:23:00	18:40:00	PRESENTE	\N
639	TR-030	2026-07-01	09:27:00	17:50:00	PRESENTE	\N
640	TR-030	2026-07-02	08:30:00	18:52:00	PRESENTE	\N
641	TR-030	2026-07-03	09:10:00	18:21:00	PRESENTE	\N
642	TR-030	2026-07-06	08:18:00	18:50:00	PRESENTE	\N
643	TR-030	2026-07-07	08:01:00	17:40:00	PRESENTE	\N
644	TR-030	2026-07-08	09:00:00	17:59:00	PRESENTE	\N
645	TR-030	2026-07-09	09:19:00	19:00:00	TARDANZA	Tardanza registrada
646	TR-030	2026-07-10	\N	\N	PERMISO	Con permiso
647	TR-030	2026-07-13	08:28:00	19:19:00	PRESENTE	\N
648	TR-030	2026-07-14	09:02:00	19:23:00	PRESENTE	\N
649	TR-030	2026-07-15	09:21:00	19:10:00	PRESENTE	\N
650	TR-030	2026-07-16	09:23:00	19:48:00	PRESENTE	\N
651	TR-030	2026-07-17	08:22:00	17:00:00	PRESENTE	\N
652	TR-030	2026-07-20	08:04:00	19:14:00	PRESENTE	\N
653	TR-030	2026-07-21	09:00:00	17:44:00	PRESENTE	\N
654	TR-030	2026-07-22	08:27:00	18:44:00	PRESENTE	\N
655	TR-030	2026-07-23	08:07:00	18:05:00	PRESENTE	\N
656	TR-030	2026-07-24	08:03:00	18:23:00	PRESENTE	\N
657	TR-030	2026-07-27	09:09:00	19:49:00	TARDANZA	Tardanza registrada
658	TR-030	2026-07-28	08:20:00	19:09:00	PRESENTE	\N
659	TR-030	2026-07-29	08:19:00	19:10:00	PRESENTE	\N
660	TR-030	2026-07-30	08:20:00	19:09:00	PRESENTE	\N
661	TR-031	2026-07-01	09:24:00	19:55:00	TARDANZA	Tardanza registrada
662	TR-031	2026-07-02	08:04:00	17:37:00	PRESENTE	\N
663	TR-031	2026-07-03	09:30:00	18:20:00	PRESENTE	\N
664	TR-031	2026-07-06	08:08:00	19:05:00	PRESENTE	\N
665	TR-031	2026-07-07	09:24:00	19:01:00	PRESENTE	\N
666	TR-031	2026-07-08	09:06:00	19:38:00	PRESENTE	\N
667	TR-031	2026-07-09	09:09:00	19:03:00	PRESENTE	\N
668	TR-031	2026-07-10	08:15:00	18:07:00	PRESENTE	\N
669	TR-031	2026-07-13	08:16:00	17:23:00	PRESENTE	\N
670	TR-031	2026-07-14	\N	\N	FALTA	\N
671	TR-031	2026-07-15	09:11:00	19:43:00	PRESENTE	\N
672	TR-031	2026-07-16	09:30:00	17:01:00	PRESENTE	\N
673	TR-031	2026-07-17	08:08:00	17:02:00	PRESENTE	\N
674	TR-031	2026-07-20	09:30:00	19:32:00	TARDANZA	Tardanza registrada
675	TR-031	2026-07-21	09:13:00	19:25:00	PRESENTE	\N
676	TR-031	2026-07-22	08:08:00	17:19:00	PRESENTE	\N
677	TR-031	2026-07-23	08:25:00	17:34:00	PRESENTE	\N
678	TR-031	2026-07-24	08:09:00	19:27:00	PRESENTE	\N
679	TR-031	2026-07-27	08:01:00	17:05:00	PRESENTE	\N
680	TR-031	2026-07-28	09:08:00	19:39:00	TARDANZA	Tardanza registrada
681	TR-031	2026-07-29	09:21:00	19:42:00	PRESENTE	\N
682	TR-031	2026-07-30	08:00:00	19:08:00	PRESENTE	\N
683	TR-032	2026-07-01	08:15:00	18:33:00	PRESENTE	\N
684	TR-032	2026-07-02	09:05:00	18:08:00	PRESENTE	\N
685	TR-032	2026-07-03	09:23:00	17:49:00	PRESENTE	\N
686	TR-032	2026-07-06	09:15:00	19:17:00	TARDANZA	Tardanza registrada
687	TR-032	2026-07-07	09:22:00	19:40:00	PRESENTE	\N
688	TR-032	2026-07-08	09:16:00	18:03:00	PRESENTE	\N
689	TR-032	2026-07-09	08:11:00	17:16:00	PRESENTE	\N
690	TR-032	2026-07-10	08:07:00	19:32:00	PRESENTE	\N
691	TR-032	2026-07-13	08:07:00	17:30:00	PRESENTE	\N
692	TR-032	2026-07-14	08:05:00	17:35:00	PRESENTE	\N
693	TR-032	2026-07-15	09:07:00	18:15:00	PRESENTE	\N
694	TR-032	2026-07-16	09:08:00	17:36:00	PRESENTE	\N
695	TR-032	2026-07-17	08:05:00	17:51:00	PRESENTE	\N
696	TR-032	2026-07-20	08:30:00	18:04:00	PRESENTE	\N
697	TR-032	2026-07-21	09:14:00	19:20:00	TARDANZA	Tardanza registrada
698	TR-032	2026-07-22	09:00:00	18:12:00	PRESENTE	\N
699	TR-032	2026-07-23	09:23:00	19:15:00	PRESENTE	\N
700	TR-032	2026-07-24	09:24:00	17:46:00	PRESENTE	\N
701	TR-032	2026-07-27	09:29:00	18:09:00	TARDANZA	Tardanza registrada
702	TR-032	2026-07-28	09:00:00	17:34:00	PRESENTE	\N
703	TR-032	2026-07-29	08:30:00	18:00:00	PRESENTE	\N
704	TR-032	2026-07-30	09:27:00	19:46:00	PRESENTE	\N
705	TR-033	2026-07-01	08:16:00	17:26:00	PRESENTE	\N
706	TR-033	2026-07-02	08:04:00	19:17:00	PRESENTE	\N
707	TR-033	2026-07-03	08:28:00	19:26:00	PRESENTE	\N
708	TR-033	2026-07-06	09:14:00	19:05:00	PRESENTE	\N
709	TR-033	2026-07-07	08:20:00	18:04:00	PRESENTE	\N
710	TR-033	2026-07-08	08:13:00	19:08:00	PRESENTE	\N
711	TR-033	2026-07-09	09:27:00	18:59:00	PRESENTE	\N
712	TR-033	2026-07-10	09:10:00	18:17:00	PRESENTE	\N
713	TR-033	2026-07-13	08:04:00	19:06:00	PRESENTE	\N
714	TR-033	2026-07-14	08:14:00	18:20:00	PRESENTE	\N
715	TR-033	2026-07-15	09:30:00	17:28:00	PRESENTE	\N
716	TR-033	2026-07-16	09:27:00	17:05:00	PRESENTE	\N
717	TR-033	2026-07-17	09:26:00	19:44:00	PRESENTE	\N
718	TR-033	2026-07-20	08:26:00	18:09:00	PRESENTE	\N
719	TR-033	2026-07-21	08:30:00	18:25:00	PRESENTE	\N
720	TR-033	2026-07-22	09:08:00	17:01:00	PRESENTE	\N
721	TR-033	2026-07-23	\N	\N	FALTA	\N
722	TR-033	2026-07-24	09:22:00	18:06:00	TARDANZA	Tardanza registrada
723	TR-033	2026-07-27	08:03:00	17:03:00	PRESENTE	\N
724	TR-033	2026-07-28	08:04:00	17:52:00	PRESENTE	\N
725	TR-033	2026-07-29	08:18:00	19:16:00	PRESENTE	\N
726	TR-033	2026-07-30	09:07:00	18:04:00	TARDANZA	Tardanza registrada
727	TR-034	2026-07-01	09:25:00	17:05:00	PRESENTE	\N
728	TR-034	2026-07-02	09:30:00	19:07:00	TARDANZA	Tardanza registrada
729	TR-034	2026-07-03	09:01:00	17:59:00	PRESENTE	\N
730	TR-034	2026-07-06	09:15:00	17:24:00	PRESENTE	\N
731	TR-034	2026-07-07	08:11:00	17:58:00	PRESENTE	\N
732	TR-034	2026-07-08	09:14:00	17:02:00	PRESENTE	\N
733	TR-034	2026-07-09	08:20:00	18:31:00	PRESENTE	\N
734	TR-034	2026-07-10	09:01:00	17:17:00	PRESENTE	\N
735	TR-034	2026-07-13	09:06:00	19:56:00	PRESENTE	\N
736	TR-034	2026-07-14	08:20:00	19:50:00	PRESENTE	\N
737	TR-034	2026-07-15	09:25:00	19:22:00	PRESENTE	\N
738	TR-034	2026-07-16	09:11:00	19:32:00	PRESENTE	\N
739	TR-034	2026-07-17	09:05:00	17:20:00	PRESENTE	\N
740	TR-034	2026-07-20	08:28:00	18:03:00	PRESENTE	\N
741	TR-034	2026-07-21	09:16:00	18:49:00	PRESENTE	\N
742	TR-034	2026-07-22	08:05:00	17:15:00	PRESENTE	\N
743	TR-034	2026-07-23	09:17:00	19:03:00	PRESENTE	\N
744	TR-034	2026-07-24	08:18:00	18:22:00	PRESENTE	\N
745	TR-034	2026-07-27	\N	\N	FALTA	\N
746	TR-034	2026-07-28	\N	\N	PERMISO	Con permiso
747	TR-034	2026-07-29	08:18:00	18:51:00	PRESENTE	\N
748	TR-034	2026-07-30	09:29:00	19:01:00	PRESENTE	\N
749	TR-035	2026-07-01	09:30:00	19:36:00	PRESENTE	\N
750	TR-035	2026-07-02	08:26:00	18:34:00	PRESENTE	\N
751	TR-035	2026-07-03	09:01:00	17:03:00	PRESENTE	\N
752	TR-035	2026-07-06	08:00:00	19:30:00	PRESENTE	\N
753	TR-035	2026-07-07	08:25:00	17:21:00	PRESENTE	\N
754	TR-035	2026-07-08	09:01:00	17:09:00	PRESENTE	\N
755	TR-035	2026-07-09	08:24:00	17:54:00	PRESENTE	\N
756	TR-035	2026-07-10	09:30:00	17:23:00	PRESENTE	\N
757	TR-035	2026-07-13	09:18:00	17:21:00	PRESENTE	\N
758	TR-035	2026-07-14	08:05:00	19:27:00	PRESENTE	\N
759	TR-035	2026-07-15	09:20:00	18:11:00	PRESENTE	\N
760	TR-035	2026-07-16	09:07:00	19:37:00	PRESENTE	\N
761	TR-035	2026-07-17	09:09:00	19:44:00	PRESENTE	\N
762	TR-035	2026-07-20	08:23:00	17:44:00	PRESENTE	\N
763	TR-035	2026-07-21	\N	\N	FALTA	\N
764	TR-035	2026-07-22	08:05:00	19:20:00	PRESENTE	\N
765	TR-035	2026-07-23	09:24:00	18:40:00	TARDANZA	Tardanza registrada
766	TR-035	2026-07-24	09:04:00	18:47:00	PRESENTE	\N
767	TR-035	2026-07-27	09:10:00	17:40:00	PRESENTE	\N
768	TR-035	2026-07-28	09:07:00	19:28:00	TARDANZA	Tardanza registrada
769	TR-035	2026-07-29	08:07:00	19:04:00	PRESENTE	\N
770	TR-035	2026-07-30	08:23:00	17:03:00	PRESENTE	\N
771	TR-036	2026-07-01	09:05:00	18:31:00	PRESENTE	\N
772	TR-036	2026-07-02	09:16:00	19:06:00	TARDANZA	Tardanza registrada
773	TR-036	2026-07-03	08:05:00	18:04:00	PRESENTE	\N
774	TR-036	2026-07-06	08:09:00	17:20:00	PRESENTE	\N
775	TR-036	2026-07-07	08:02:00	18:10:00	PRESENTE	\N
776	TR-036	2026-07-08	09:10:00	18:35:00	TARDANZA	Tardanza registrada
777	TR-036	2026-07-09	\N	\N	FALTA	\N
778	TR-036	2026-07-10	\N	\N	PERMISO	Con permiso
779	TR-036	2026-07-13	09:22:00	17:27:00	PRESENTE	\N
780	TR-036	2026-07-14	\N	\N	FALTA	\N
781	TR-036	2026-07-15	09:05:00	17:06:00	PRESENTE	\N
782	TR-036	2026-07-16	08:13:00	19:35:00	PRESENTE	\N
783	TR-036	2026-07-17	09:21:00	18:19:00	PRESENTE	\N
784	TR-036	2026-07-20	08:12:00	19:35:00	PRESENTE	\N
785	TR-036	2026-07-21	08:01:00	18:00:00	PRESENTE	\N
786	TR-036	2026-07-22	09:26:00	19:40:00	PRESENTE	\N
787	TR-036	2026-07-23	08:03:00	17:13:00	PRESENTE	\N
788	TR-036	2026-07-24	09:02:00	18:54:00	PRESENTE	\N
789	TR-036	2026-07-27	09:15:00	18:57:00	PRESENTE	\N
790	TR-036	2026-07-28	08:20:00	19:24:00	PRESENTE	\N
791	TR-036	2026-07-29	09:11:00	17:28:00	PRESENTE	\N
792	TR-036	2026-07-30	09:14:00	18:14:00	PRESENTE	\N
793	TR-037	2026-07-01	08:04:00	19:42:00	PRESENTE	\N
794	TR-037	2026-07-02	09:25:00	19:26:00	PRESENTE	\N
795	TR-037	2026-07-03	\N	\N	PERMISO	Con permiso
796	TR-037	2026-07-06	08:26:00	18:52:00	PRESENTE	\N
797	TR-037	2026-07-07	09:18:00	17:30:00	PRESENTE	\N
798	TR-037	2026-07-08	09:28:00	19:02:00	PRESENTE	\N
799	TR-037	2026-07-09	08:03:00	18:11:00	PRESENTE	\N
800	TR-037	2026-07-10	\N	\N	FALTA	\N
801	TR-037	2026-07-13	08:25:00	17:08:00	PRESENTE	\N
802	TR-037	2026-07-14	08:21:00	18:12:00	PRESENTE	\N
803	TR-037	2026-07-15	\N	\N	PERMISO	Con permiso
804	TR-037	2026-07-16	09:10:00	19:58:00	PRESENTE	\N
805	TR-037	2026-07-17	08:12:00	19:25:00	PRESENTE	\N
806	TR-037	2026-07-20	09:16:00	18:58:00	PRESENTE	\N
807	TR-037	2026-07-21	09:30:00	19:07:00	TARDANZA	Tardanza registrada
808	TR-037	2026-07-22	08:18:00	19:37:00	PRESENTE	\N
809	TR-037	2026-07-23	08:29:00	17:36:00	PRESENTE	\N
810	TR-037	2026-07-24	09:27:00	19:56:00	PRESENTE	\N
811	TR-037	2026-07-27	09:08:00	18:41:00	PRESENTE	\N
812	TR-037	2026-07-28	09:01:00	17:17:00	PRESENTE	\N
813	TR-037	2026-07-29	09:01:00	18:56:00	PRESENTE	\N
814	TR-037	2026-07-30	09:27:00	18:03:00	TARDANZA	Tardanza registrada
815	TR-038	2026-07-01	09:28:00	18:01:00	PRESENTE	\N
816	TR-038	2026-07-02	09:09:00	18:53:00	PRESENTE	\N
817	TR-038	2026-07-03	08:27:00	17:08:00	PRESENTE	\N
818	TR-038	2026-07-06	09:24:00	18:17:00	PRESENTE	\N
819	TR-038	2026-07-07	08:06:00	18:13:00	PRESENTE	\N
820	TR-038	2026-07-08	09:18:00	19:48:00	TARDANZA	Tardanza registrada
821	TR-038	2026-07-09	09:26:00	17:32:00	PRESENTE	\N
822	TR-038	2026-07-10	08:09:00	19:32:00	PRESENTE	\N
823	TR-038	2026-07-13	08:05:00	17:56:00	PRESENTE	\N
824	TR-038	2026-07-14	08:07:00	17:29:00	PRESENTE	\N
825	TR-038	2026-07-15	09:22:00	17:17:00	PRESENTE	\N
826	TR-038	2026-07-16	09:16:00	18:40:00	PRESENTE	\N
827	TR-038	2026-07-17	09:26:00	18:15:00	TARDANZA	Tardanza registrada
828	TR-038	2026-07-20	09:05:00	18:37:00	PRESENTE	\N
829	TR-038	2026-07-21	09:05:00	18:47:00	PRESENTE	\N
830	TR-038	2026-07-22	08:09:00	17:24:00	PRESENTE	\N
831	TR-038	2026-07-23	08:27:00	17:41:00	PRESENTE	\N
832	TR-038	2026-07-24	08:08:00	19:26:00	PRESENTE	\N
833	TR-038	2026-07-27	08:15:00	17:41:00	PRESENTE	\N
834	TR-038	2026-07-28	08:07:00	18:38:00	PRESENTE	\N
835	TR-038	2026-07-29	09:22:00	19:41:00	PRESENTE	\N
836	TR-038	2026-07-30	09:27:00	18:29:00	PRESENTE	\N
837	TR-039	2026-07-01	09:09:00	19:33:00	PRESENTE	\N
838	TR-039	2026-07-02	09:18:00	17:00:00	PRESENTE	\N
839	TR-039	2026-07-03	09:17:00	19:38:00	PRESENTE	\N
840	TR-039	2026-07-06	09:21:00	17:30:00	PRESENTE	\N
841	TR-039	2026-07-07	09:20:00	18:55:00	PRESENTE	\N
842	TR-039	2026-07-08	09:06:00	17:33:00	PRESENTE	\N
843	TR-039	2026-07-09	08:25:00	19:25:00	PRESENTE	\N
844	TR-039	2026-07-10	08:23:00	17:41:00	PRESENTE	\N
845	TR-039	2026-07-13	09:08:00	18:25:00	PRESENTE	\N
846	TR-039	2026-07-14	08:18:00	19:36:00	PRESENTE	\N
847	TR-039	2026-07-15	09:23:00	19:14:00	PRESENTE	\N
848	TR-039	2026-07-16	09:29:00	19:22:00	PRESENTE	\N
849	TR-039	2026-07-17	08:26:00	19:56:00	PRESENTE	\N
850	TR-039	2026-07-20	09:03:00	18:08:00	PRESENTE	\N
851	TR-039	2026-07-21	08:30:00	19:57:00	PRESENTE	\N
852	TR-039	2026-07-22	08:07:00	18:14:00	PRESENTE	\N
853	TR-039	2026-07-23	09:13:00	18:23:00	PRESENTE	\N
854	TR-039	2026-07-24	09:14:00	17:30:00	PRESENTE	\N
855	TR-039	2026-07-27	08:15:00	17:32:00	PRESENTE	\N
856	TR-039	2026-07-28	09:16:00	18:26:00	PRESENTE	\N
857	TR-039	2026-07-29	08:04:00	17:21:00	PRESENTE	\N
858	TR-039	2026-07-30	09:04:00	18:55:00	PRESENTE	\N
859	TR-040	2026-07-01	08:15:00	18:40:00	PRESENTE	\N
860	TR-040	2026-07-02	\N	\N	PERMISO	Con permiso
861	TR-040	2026-07-03	08:00:00	18:17:00	PRESENTE	\N
862	TR-040	2026-07-06	08:18:00	17:31:00	PRESENTE	\N
863	TR-040	2026-07-07	08:04:00	19:27:00	PRESENTE	\N
864	TR-040	2026-07-08	09:13:00	18:24:00	PRESENTE	\N
865	TR-040	2026-07-09	08:23:00	18:00:00	PRESENTE	\N
866	TR-040	2026-07-10	09:29:00	18:01:00	TARDANZA	Tardanza registrada
867	TR-040	2026-07-13	08:07:00	19:56:00	PRESENTE	\N
868	TR-040	2026-07-14	08:03:00	18:32:00	PRESENTE	\N
869	TR-040	2026-07-15	08:02:00	17:19:00	PRESENTE	\N
870	TR-040	2026-07-16	\N	\N	FALTA	\N
871	TR-040	2026-07-17	09:13:00	19:08:00	PRESENTE	\N
872	TR-040	2026-07-20	09:11:00	17:10:00	PRESENTE	\N
873	TR-040	2026-07-21	\N	\N	FALTA	\N
874	TR-040	2026-07-22	09:17:00	18:14:00	TARDANZA	Tardanza registrada
875	TR-040	2026-07-23	08:06:00	19:01:00	PRESENTE	\N
876	TR-040	2026-07-24	08:03:00	18:45:00	PRESENTE	\N
877	TR-040	2026-07-27	08:12:00	19:16:00	PRESENTE	\N
878	TR-040	2026-07-28	08:19:00	17:42:00	PRESENTE	\N
879	TR-040	2026-07-29	08:01:00	19:07:00	PRESENTE	\N
880	TR-040	2026-07-30	09:03:00	19:16:00	PRESENTE	\N
881	TR-041	2026-07-01	08:06:00	19:43:00	PRESENTE	\N
882	TR-041	2026-07-02	09:13:00	19:06:00	PRESENTE	\N
883	TR-041	2026-07-03	09:19:00	19:44:00	PRESENTE	\N
884	TR-041	2026-07-06	08:16:00	19:39:00	PRESENTE	\N
885	TR-041	2026-07-07	08:25:00	17:31:00	PRESENTE	\N
886	TR-041	2026-07-08	08:24:00	18:53:00	PRESENTE	\N
887	TR-041	2026-07-09	08:11:00	19:26:00	PRESENTE	\N
888	TR-041	2026-07-10	08:17:00	18:58:00	PRESENTE	\N
889	TR-041	2026-07-13	09:10:00	17:00:00	PRESENTE	\N
890	TR-041	2026-07-14	08:29:00	17:53:00	PRESENTE	\N
891	TR-041	2026-07-15	09:04:00	17:49:00	PRESENTE	\N
892	TR-041	2026-07-16	08:28:00	18:41:00	PRESENTE	\N
893	TR-041	2026-07-17	09:08:00	18:03:00	PRESENTE	\N
894	TR-041	2026-07-20	08:27:00	17:54:00	PRESENTE	\N
895	TR-041	2026-07-21	09:13:00	19:07:00	PRESENTE	\N
896	TR-041	2026-07-22	08:00:00	17:42:00	PRESENTE	\N
897	TR-041	2026-07-23	09:11:00	18:39:00	PRESENTE	\N
898	TR-041	2026-07-24	08:11:00	18:11:00	PRESENTE	\N
899	TR-041	2026-07-27	09:30:00	18:17:00	PRESENTE	\N
900	TR-041	2026-07-28	09:25:00	18:41:00	PRESENTE	\N
901	TR-041	2026-07-29	09:10:00	18:08:00	TARDANZA	Tardanza registrada
902	TR-041	2026-07-30	08:30:00	17:06:00	PRESENTE	\N
903	TR-042	2026-07-01	09:25:00	19:43:00	PRESENTE	\N
904	TR-042	2026-07-02	09:24:00	18:39:00	PRESENTE	\N
905	TR-042	2026-07-03	08:15:00	18:07:00	PRESENTE	\N
906	TR-042	2026-07-06	09:19:00	18:04:00	TARDANZA	Tardanza registrada
907	TR-042	2026-07-07	09:00:00	19:55:00	PRESENTE	\N
908	TR-042	2026-07-08	08:30:00	19:55:00	PRESENTE	\N
909	TR-042	2026-07-09	08:13:00	19:46:00	PRESENTE	\N
910	TR-042	2026-07-10	09:21:00	19:41:00	PRESENTE	\N
911	TR-042	2026-07-13	08:00:00	19:59:00	PRESENTE	\N
912	TR-042	2026-07-14	09:27:00	18:55:00	PRESENTE	\N
913	TR-042	2026-07-15	09:10:00	17:21:00	PRESENTE	\N
914	TR-042	2026-07-16	\N	\N	PERMISO	Con permiso
915	TR-042	2026-07-17	08:17:00	19:24:00	PRESENTE	\N
916	TR-042	2026-07-20	08:02:00	18:28:00	PRESENTE	\N
917	TR-042	2026-07-21	09:02:00	18:28:00	PRESENTE	\N
918	TR-042	2026-07-22	09:23:00	19:01:00	PRESENTE	\N
919	TR-042	2026-07-23	09:01:00	19:35:00	PRESENTE	\N
920	TR-042	2026-07-24	08:25:00	19:39:00	PRESENTE	\N
921	TR-042	2026-07-27	08:20:00	19:29:00	PRESENTE	\N
922	TR-042	2026-07-28	\N	\N	FALTA	\N
923	TR-042	2026-07-29	08:26:00	17:54:00	PRESENTE	\N
924	TR-042	2026-07-30	09:22:00	19:23:00	PRESENTE	\N
925	TR-043	2026-07-01	08:03:00	19:14:00	PRESENTE	\N
926	TR-043	2026-07-02	09:26:00	19:51:00	PRESENTE	\N
927	TR-043	2026-07-03	09:22:00	17:02:00	PRESENTE	\N
928	TR-043	2026-07-06	09:20:00	18:52:00	TARDANZA	Tardanza registrada
929	TR-043	2026-07-07	09:03:00	18:39:00	PRESENTE	\N
930	TR-043	2026-07-08	08:29:00	18:13:00	PRESENTE	\N
931	TR-043	2026-07-09	08:22:00	18:06:00	PRESENTE	\N
932	TR-043	2026-07-10	08:29:00	19:53:00	PRESENTE	\N
933	TR-043	2026-07-13	08:24:00	18:29:00	PRESENTE	\N
934	TR-043	2026-07-14	08:30:00	18:00:00	PRESENTE	\N
935	TR-043	2026-07-15	08:17:00	18:53:00	PRESENTE	\N
936	TR-043	2026-07-16	08:22:00	19:11:00	PRESENTE	\N
937	TR-043	2026-07-17	08:03:00	18:42:00	PRESENTE	\N
938	TR-043	2026-07-20	09:16:00	18:26:00	PRESENTE	\N
939	TR-043	2026-07-21	\N	\N	PERMISO	Con permiso
940	TR-043	2026-07-22	09:29:00	18:17:00	TARDANZA	Tardanza registrada
941	TR-043	2026-07-23	09:09:00	18:51:00	PRESENTE	\N
942	TR-043	2026-07-24	09:19:00	19:56:00	PRESENTE	\N
943	TR-043	2026-07-27	09:26:00	19:35:00	PRESENTE	\N
944	TR-043	2026-07-28	09:27:00	18:12:00	TARDANZA	Tardanza registrada
945	TR-043	2026-07-29	09:21:00	18:58:00	PRESENTE	\N
946	TR-043	2026-07-30	08:16:00	19:44:00	PRESENTE	\N
947	TR-044	2026-07-01	08:24:00	18:35:00	PRESENTE	\N
948	TR-044	2026-07-02	09:21:00	19:57:00	PRESENTE	\N
949	TR-044	2026-07-03	09:28:00	18:51:00	PRESENTE	\N
950	TR-044	2026-07-06	08:00:00	18:09:00	PRESENTE	\N
951	TR-044	2026-07-07	08:06:00	18:48:00	PRESENTE	\N
952	TR-044	2026-07-08	09:21:00	18:09:00	PRESENTE	\N
953	TR-044	2026-07-09	09:06:00	19:02:00	PRESENTE	\N
954	TR-044	2026-07-10	09:03:00	19:55:00	PRESENTE	\N
955	TR-044	2026-07-13	08:23:00	19:35:00	PRESENTE	\N
956	TR-044	2026-07-14	09:22:00	19:03:00	PRESENTE	\N
957	TR-044	2026-07-15	09:17:00	19:50:00	TARDANZA	Tardanza registrada
958	TR-044	2026-07-16	\N	\N	PERMISO	Con permiso
959	TR-044	2026-07-17	08:00:00	19:16:00	PRESENTE	\N
960	TR-044	2026-07-20	09:26:00	17:58:00	PRESENTE	\N
961	TR-044	2026-07-21	09:24:00	19:34:00	PRESENTE	\N
962	TR-044	2026-07-22	08:24:00	19:12:00	PRESENTE	\N
963	TR-044	2026-07-23	08:21:00	17:11:00	PRESENTE	\N
964	TR-044	2026-07-24	\N	\N	FALTA	\N
965	TR-044	2026-07-27	08:12:00	17:27:00	PRESENTE	\N
966	TR-044	2026-07-28	09:04:00	17:37:00	PRESENTE	\N
967	TR-044	2026-07-29	08:10:00	18:45:00	PRESENTE	\N
968	TR-044	2026-07-30	\N	\N	FALTA	\N
969	TR-045	2026-07-01	09:19:00	17:49:00	PRESENTE	\N
970	TR-045	2026-07-02	\N	\N	FALTA	\N
971	TR-045	2026-07-03	09:15:00	19:35:00	PRESENTE	\N
972	TR-045	2026-07-06	09:16:00	17:11:00	PRESENTE	\N
973	TR-045	2026-07-07	08:13:00	19:34:00	PRESENTE	\N
974	TR-045	2026-07-08	09:07:00	17:42:00	PRESENTE	\N
975	TR-045	2026-07-09	09:09:00	17:48:00	PRESENTE	\N
976	TR-045	2026-07-10	09:17:00	19:00:00	PRESENTE	\N
977	TR-045	2026-07-13	09:14:00	17:57:00	PRESENTE	\N
978	TR-045	2026-07-14	08:30:00	17:43:00	PRESENTE	\N
979	TR-045	2026-07-15	09:17:00	18:24:00	TARDANZA	Tardanza registrada
980	TR-045	2026-07-16	09:00:00	19:52:00	PRESENTE	\N
981	TR-045	2026-07-17	09:15:00	17:18:00	PRESENTE	\N
982	TR-045	2026-07-20	09:11:00	19:32:00	TARDANZA	Tardanza registrada
983	TR-045	2026-07-21	08:05:00	19:34:00	PRESENTE	\N
984	TR-045	2026-07-22	08:06:00	19:40:00	PRESENTE	\N
985	TR-045	2026-07-23	09:26:00	17:13:00	PRESENTE	\N
986	TR-045	2026-07-24	09:20:00	17:47:00	PRESENTE	\N
987	TR-045	2026-07-27	08:14:00	19:21:00	PRESENTE	\N
988	TR-045	2026-07-28	08:01:00	17:50:00	PRESENTE	\N
989	TR-045	2026-07-29	08:18:00	17:58:00	PRESENTE	\N
990	TR-045	2026-07-30	09:14:00	19:25:00	PRESENTE	\N
991	TR-046	2026-07-01	08:12:00	19:07:00	PRESENTE	\N
992	TR-046	2026-07-02	08:24:00	19:37:00	PRESENTE	\N
993	TR-046	2026-07-03	08:11:00	19:06:00	PRESENTE	\N
994	TR-046	2026-07-06	09:19:00	17:18:00	PRESENTE	\N
995	TR-046	2026-07-07	09:12:00	18:52:00	PRESENTE	\N
996	TR-046	2026-07-08	09:05:00	19:14:00	PRESENTE	\N
997	TR-046	2026-07-09	09:25:00	19:18:00	PRESENTE	\N
998	TR-046	2026-07-10	\N	\N	FALTA	\N
999	TR-046	2026-07-13	09:30:00	17:35:00	PRESENTE	\N
1000	TR-046	2026-07-14	09:09:00	18:02:00	TARDANZA	Tardanza registrada
1001	TR-046	2026-07-15	09:17:00	19:05:00	PRESENTE	\N
1002	TR-046	2026-07-16	09:06:00	18:57:00	PRESENTE	\N
1003	TR-046	2026-07-17	08:05:00	17:14:00	PRESENTE	\N
1004	TR-046	2026-07-20	09:06:00	17:11:00	PRESENTE	\N
1005	TR-046	2026-07-21	08:27:00	19:29:00	PRESENTE	\N
1006	TR-046	2026-07-22	08:09:00	19:04:00	PRESENTE	\N
1007	TR-046	2026-07-23	08:23:00	19:31:00	PRESENTE	\N
1008	TR-046	2026-07-24	\N	\N	FALTA	\N
1009	TR-046	2026-07-27	08:03:00	18:39:00	PRESENTE	\N
1010	TR-046	2026-07-28	08:10:00	18:28:00	PRESENTE	\N
1011	TR-046	2026-07-29	09:22:00	19:09:00	PRESENTE	\N
1012	TR-046	2026-07-30	09:25:00	18:27:00	PRESENTE	\N
1013	TR-047	2026-07-01	09:07:00	17:45:00	PRESENTE	\N
1014	TR-047	2026-07-02	09:08:00	18:08:00	PRESENTE	\N
1015	TR-047	2026-07-03	09:28:00	18:29:00	PRESENTE	\N
1016	TR-047	2026-07-06	09:15:00	19:06:00	PRESENTE	\N
1017	TR-047	2026-07-07	08:26:00	18:54:00	PRESENTE	\N
1018	TR-047	2026-07-08	08:08:00	19:56:00	PRESENTE	\N
1019	TR-047	2026-07-09	08:28:00	17:54:00	PRESENTE	\N
1020	TR-047	2026-07-10	08:26:00	19:37:00	PRESENTE	\N
1021	TR-047	2026-07-13	08:29:00	17:35:00	PRESENTE	\N
1022	TR-047	2026-07-14	09:20:00	17:23:00	PRESENTE	\N
1023	TR-047	2026-07-15	09:04:00	18:32:00	PRESENTE	\N
1024	TR-047	2026-07-16	09:11:00	19:00:00	PRESENTE	\N
1025	TR-047	2026-07-17	08:24:00	19:08:00	PRESENTE	\N
1026	TR-047	2026-07-20	08:18:00	19:42:00	PRESENTE	\N
1027	TR-047	2026-07-21	09:09:00	19:22:00	TARDANZA	Tardanza registrada
1028	TR-047	2026-07-22	09:07:00	17:16:00	PRESENTE	\N
1029	TR-047	2026-07-23	08:21:00	17:33:00	PRESENTE	\N
1030	TR-047	2026-07-24	09:16:00	19:30:00	TARDANZA	Tardanza registrada
1031	TR-047	2026-07-27	09:06:00	18:41:00	TARDANZA	Tardanza registrada
1032	TR-047	2026-07-28	09:26:00	19:16:00	PRESENTE	\N
1033	TR-047	2026-07-29	08:12:00	19:24:00	PRESENTE	\N
1034	TR-047	2026-07-30	08:16:00	18:24:00	PRESENTE	\N
1035	TR-048	2026-07-01	\N	\N	PERMISO	Con permiso
1036	TR-048	2026-07-02	09:11:00	18:31:00	PRESENTE	\N
1037	TR-048	2026-07-03	08:16:00	17:28:00	PRESENTE	\N
1038	TR-048	2026-07-06	08:16:00	19:17:00	PRESENTE	\N
1039	TR-048	2026-07-07	08:05:00	18:38:00	PRESENTE	\N
1040	TR-048	2026-07-08	08:21:00	17:26:00	PRESENTE	\N
1041	TR-048	2026-07-09	08:15:00	19:30:00	PRESENTE	\N
1042	TR-048	2026-07-10	08:20:00	18:01:00	PRESENTE	\N
1043	TR-048	2026-07-13	08:18:00	19:10:00	PRESENTE	\N
1044	TR-048	2026-07-14	08:28:00	19:09:00	PRESENTE	\N
1045	TR-048	2026-07-15	09:29:00	17:33:00	PRESENTE	\N
1046	TR-048	2026-07-16	\N	\N	FALTA	\N
1047	TR-048	2026-07-17	08:28:00	19:46:00	PRESENTE	\N
1048	TR-048	2026-07-20	09:30:00	17:13:00	PRESENTE	\N
1049	TR-048	2026-07-21	09:27:00	18:10:00	PRESENTE	\N
1050	TR-048	2026-07-22	09:19:00	17:50:00	PRESENTE	\N
1051	TR-048	2026-07-23	08:19:00	19:32:00	PRESENTE	\N
1052	TR-048	2026-07-24	09:29:00	18:38:00	PRESENTE	\N
1053	TR-048	2026-07-27	08:12:00	18:08:00	PRESENTE	\N
1054	TR-048	2026-07-28	08:16:00	19:43:00	PRESENTE	\N
1055	TR-048	2026-07-29	08:19:00	17:11:00	PRESENTE	\N
1056	TR-048	2026-07-30	08:28:00	19:32:00	PRESENTE	\N
\.


--
-- Data for Name: cargos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cargos (codigo_cargo, nombre) FROM stdin;
GER_GEN	Gerente General
JCR_VTAS	Jefe Comercial y Ventas
AS_VTAS	Asesor de Ventas
JPR_PROD	Jefe de Producción
OP_TXTIL	Operario Textil
JCR_ALM	Jefe de Almacén
AS_ALM	Asistente de Almacén
JCR_CAL	Jefe de Control de Calidad
JCR_ADM	Jefe de Administración
CON_ADM	Contador
RH_RRHH	Analista de RRHH
MK_MKT	Analista de Marketing
TI_DEV	Desarrollador TI
OP_COST	Costurero Costurero
TE_JEF	Jefe de Tejido
OP_TEJ	Operario Tejido
AS_PROD	Asistente de Producción
AL_INV	Auxiliar de Inventario
\.


--
-- Data for Name: certificados; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.certificados (id_certificado, nombre, tipo_documento, organismo_emisor, descripcion) FROM stdin;
1	Certificado Origen	CERTIFICADO	MINAGRI	Certificación de Certificado Origen
2	Certificado Oeko-Tex	CERTIFICADO	Oeko-Tex	Certificación de Certificado Oeko-Tex
3	Certificado GOTS	CERTIFICADO	GOTS	Certificación de Certificado GOTS
4	Certificado Bienestar Animal	CERTIFICADO	FTA	Certificación de Certificado Bienestar Animal
5	Certificado ISO 9001	CERTIFICADO	ISO	Certificación de Certificado ISO 9001
6	Certificado Calidad	HABILITANTE	MINCETUR	Certificación de Certificado Calidad
\.


--
-- Data for Name: cliente_contactos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cliente_contactos (id_contacto, codigo_cliente, nombre, correo, telefono, es_principal) FROM stdin;
1	CL-001	Andrés Rojas	andrés@cl-001.com	+51 995 672 302	1
2	CL-001	Teresa Castillo	teresa@cl-001.com	+51 998 300 674	0
3	CL-002	Alberto Mendoza	alberto@cl-002.com	+51 988 895 540	1
4	CL-003	Cecilia Cruz	cecilia@cl-003.com	+51 983 787 523	1
5	CL-003	Patricia Ortiz	patricia@cl-003.com	+51 991 295 428	0
6	CL-004	Karla López	karla@cl-004.com	+51 989 273 458	1
7	CL-004	Valeria Herrera	valeria@cl-004.com	+51 999 249 551	0
8	CL-005	Francisco Condori	francisco@cl-005.com	+51 991 259 875	1
9	CL-006	Raúl Ramos	raúl@cl-006.com	+51 987 735 251	1
10	CL-007	Carlos Medina	carlos@cl-007.com	+51 983 412 560	1
11	CL-007	Gloria López	gloria@cl-007.com	+51 990 314 857	0
12	CL-008	Mauricio Valdivia	mauricio@cl-008.com	+51 996 868 364	1
13	CL-009	Valeria Sánchez	valeria@cl-009.com	+51 980 485 696	1
14	CL-009	Verónica Torres	verónica@cl-009.com	+51 988 274 161	0
15	CL-010	Sergio Núñez	sergio@cl-010.com	+51 988 154 576	1
16	CL-010	Carlos Mendoza	carlos@cl-010.com	+51 992 776 377	0
17	CL-011	Roberto López	roberto@cl-011.com	+51 989 988 764	1
18	CL-011	Lucía Cáceres	lucía@cl-011.com	+51 992 620 826	0
19	CL-012	María Palacios	maría@cl-012.com	+51 999 644 190	1
20	CL-013	Sergio Espinoza	sergio@cl-013.com	+51 994 674 829	1
21	CL-014	Luis Castro	luis@cl-014.com	+51 996 412 441	1
22	CL-015	Sofía Huamán	sofía@cl-015.com	+51 980 455 800	1
23	CL-015	Carmen Reyes	carmen@cl-015.com	+51 989 341 613	0
24	CL-016	Miguel Díaz	miguel@cl-016.com	+51 992 934 130	1
25	CL-016	Diana Pérez	diana@cl-016.com	+51 987 255 449	0
26	CL-017	Andrés Cruz	andrés@cl-017.com	+51 992 633 794	1
27	CL-017	Valeria Cáceres	valeria@cl-017.com	+51 993 346 686	0
28	CL-018	Patricia Morales	patricia@cl-018.com	+51 999 437 559	1
29	CL-019	Mauricio Rojas	mauricio@cl-019.com	+51 998 654 800	1
30	CL-020	Andrés Morales	andrés@cl-020.com	+51 996 238 540	1
31	CL-021	Cecilia Huamán	cecilia@cl-021.com	+51 990 169 670	1
32	CL-022	Ricardo Silva	ricardo@cl-022.com	+51 984 844 130	1
33	CL-023	Elena Jiménez	elena@cl-023.com	+51 989 553 863	1
34	CL-023	Víctor Sánchez	víctor@cl-023.com	+51 986 209 234	0
35	CL-024	Juan Núñez	juan@cl-024.com	+51 999 373 720	1
36	CL-025	Karla Cáceres	karla@cl-025.com	+51 987 803 126	1
37	CL-026	Jorge Chávez	jorge@cl-026.com	+51 984 614 966	1
38	CL-026	Karla Chávez	karla@cl-026.com	+51 991 288 972	0
39	CL-027	Teresa Chávez	teresa@cl-027.com	+51 984 267 297	1
40	CL-027	Francisco Torres	francisco@cl-027.com	+51 993 882 115	0
41	CL-028	Elena Cáceres	elena@cl-028.com	+51 986 875 309	1
42	CL-028	Pedro Quispe	pedro@cl-028.com	+51 994 987 731	0
43	CL-029	María Ávila	maría@cl-029.com	+51 987 537 514	1
44	CL-029	Luis Aguilar	luis@cl-029.com	+51 992 837 420	0
45	CL-030	Valeria Peña	valeria@cl-030.com	+51 999 649 637	1
46	CL-030	Luis Farfán	luis@cl-030.com	+51 983 562 567	0
\.


--
-- Data for Name: cliente_direcciones; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cliente_direcciones (id_direccion, codigo_cliente, tipo_direccion, direccion, ciudad, pais_codigo, es_vigente) FROM stdin;
1	CL-001	PRINCIPAL	Calle 424 #11	Bogotá	CO	1
2	CL-002	PRINCIPAL	Calle 450 #63	São Paulo	BR	1
3	CL-003	PRINCIPAL	Calle 266 #138	Miami	US	1
4	CL-004	PRINCIPAL	Calle 377 #11	Iquito	PE	1
5	CL-005	PRINCIPAL	Calle 286 #100	São Paulo	BR	1
6	CL-006	PRINCIPAL	Calle 392 #162	Puno	PE	1
7	CL-007	PRINCIPAL	Calle 493 #13	Miami	US	1
8	CL-008	PRINCIPAL	Calle 98 #75	Milán	IT	1
9	CL-009	PRINCIPAL	Calle 226 #102	París	FR	1
10	CL-010	PRINCIPAL	Calle 453 #78	Santiago	CL	1
11	CL-011	PRINCIPAL	Calle 237 #43	Madrid	GB	1
12	CL-012	PRINCIPAL	Calle 217 #76	Miami	US	1
13	CL-013	PRINCIPAL	Calle 314 #14	Berlín	DE	1
14	CL-014	PRINCIPAL	Calle 354 #133	Milán	IT	1
15	CL-015	PRINCIPAL	Calle 463 #37	São Paulo	BR	1
16	CL-016	PRINCIPAL	Calle 238 #166	Tokio	JP	1
17	CL-017	PRINCIPAL	Calle 232 #24	São Paulo	BR	1
18	CL-018	PRINCIPAL	Calle 370 #129	Santiago	CL	1
19	CL-019	PRINCIPAL	Calle 58 #47	Berlín	DE	1
20	CL-020	PRINCIPAL	Calle 399 #150	Milán	IT	1
21	CL-021	PRINCIPAL	Calle 481 #179	Santiago	CL	1
22	CL-022	PRINCIPAL	Calle 202 #106	Monterrey	GB	1
23	CL-023	PRINCIPAL	Calle 166 #116	São Paulo	BR	1
24	CL-024	PRINCIPAL	Calle 13 #46	Miami	US	1
25	CL-025	PRINCIPAL	Calle 303 #183	Berlín	AU	1
26	CL-026	PRINCIPAL	Calle 459 #52	París	FR	1
27	CL-027	PRINCIPAL	Calle 452 #117	Milán	IT	1
28	CL-028	PRINCIPAL	Calle 129 #83	Ciudad de México	AU	1
29	CL-029	PRINCIPAL	Calle 368 #188	Santiago	AU	1
30	CL-030	PRINCIPAL	Calle 64 #24	São Paulo	BR	1
\.


--
-- Data for Name: cliente_fechas_importantes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cliente_fechas_importantes (id_fecha, codigo_cliente, tipo_evento, fecha, descripcion) FROM stdin;
1	CL-001	ANIVERSARIO	2026-08-19	Aniversario de CL-001
2	CL-002	ANIVERSARIO	2026-12-29	Aniversario de CL-002
3	CL-002	CUMPLEANOS	2026-09-19	Cumpleaños
4	CL-003	CUMPLEANOS	2026-10-09	Cumpleaños
5	CL-004	ANIVERSARIO	2026-03-29	Aniversario de CL-004
6	CL-005	ANIVERSARIO	2026-12-04	Aniversario de CL-005
7	CL-006	ANIVERSARIO	2026-03-16	Aniversario de CL-006
8	CL-006	CUMPLEANOS	2026-12-31	Cumpleaños
9	CL-007	ANIVERSARIO	2026-06-07	Aniversario de CL-007
10	CL-007	CUMPLEANOS	2026-08-17	Cumpleaños
11	CL-008	ANIVERSARIO	2026-04-03	Aniversario de CL-008
12	CL-008	CUMPLEANOS	2026-03-09	Cumpleaños
13	CL-009	CUMPLEANOS	2026-05-10	Cumpleaños
14	CL-010	ANIVERSARIO	2026-09-12	Aniversario de CL-010
15	CL-011	ANIVERSARIO	2026-01-03	Aniversario de CL-011
16	CL-012	ANIVERSARIO	2026-04-22	Aniversario de CL-012
17	CL-013	ANIVERSARIO	2026-07-29	Aniversario de CL-013
18	CL-014	CUMPLEANOS	2026-10-08	Cumpleaños
19	CL-015	ANIVERSARIO	2026-11-18	Aniversario de CL-015
20	CL-016	CUMPLEANOS	2026-03-17	Cumpleaños
21	CL-017	ANIVERSARIO	2026-06-28	Aniversario de CL-017
22	CL-017	CUMPLEANOS	2026-01-17	Cumpleaños
23	CL-019	ANIVERSARIO	2026-02-14	Aniversario de CL-019
24	CL-019	CUMPLEANOS	2026-08-02	Cumpleaños
25	CL-020	CUMPLEANOS	2026-05-26	Cumpleaños
26	CL-022	ANIVERSARIO	2026-10-15	Aniversario de CL-022
27	CL-022	CUMPLEANOS	2026-08-22	Cumpleaños
28	CL-023	CUMPLEANOS	2026-01-19	Cumpleaños
29	CL-024	ANIVERSARIO	2026-06-03	Aniversario de CL-024
30	CL-024	CUMPLEANOS	2026-07-14	Cumpleaños
31	CL-026	CUMPLEANOS	2026-08-30	Cumpleaños
32	CL-027	ANIVERSARIO	2026-12-22	Aniversario de CL-027
33	CL-028	ANIVERSARIO	2026-07-31	Aniversario de CL-028
34	CL-030	ANIVERSARIO	2026-11-19	Aniversario de CL-030
\.


--
-- Data for Name: cliente_productos_interes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cliente_productos_interes (codigo_cliente, codigo_producto, observaciones) FROM stdin;
CL-001	PRO-011	Interés alto
CL-001	PRO-018	Interés alto
CL-001	PRO-001	Interés alto
CL-002	PRO-004	Seguimiento
CL-002	PRO-017	Cotización pendiente
CL-002	PRO-022	Cotización pendiente
CL-002	PRO-015	Seguimiento
CL-002	PRO-012	Interés alto
CL-003	PRO-020	Interés alto
CL-003	PRO-003	Seguimiento
CL-004	PRO-021	Seguimiento
CL-004	PRO-004	\N
CL-004	PRO-023	Seguimiento
CL-004	PRO-024	Interés alto
CL-004	PRO-003	Seguimiento
CL-004	PRO-020	Cotización pendiente
CL-005	PRO-015	\N
CL-005	PRO-022	Cotización pendiente
CL-005	PRO-003	\N
CL-005	PRO-021	Cotización pendiente
CL-006	PRO-006	Interés alto
CL-006	PRO-025	\N
CL-006	PRO-003	\N
CL-006	PRO-009	Cotización pendiente
CL-007	PRO-009	\N
CL-007	PRO-006	Interés alto
CL-008	PRO-007	\N
CL-008	PRO-020	Interés alto
CL-008	PRO-013	Seguimiento
CL-008	PRO-006	\N
CL-008	PRO-021	Seguimiento
CL-009	PRO-021	Interés alto
CL-009	PRO-004	Interés alto
CL-009	PRO-015	Cotización pendiente
CL-009	PRO-009	\N
CL-009	PRO-024	Interés alto
CL-009	PRO-002	\N
CL-010	PRO-021	\N
CL-010	PRO-001	Cotización pendiente
CL-010	PRO-002	Seguimiento
CL-011	PRO-013	\N
CL-011	PRO-019	\N
CL-011	PRO-001	\N
CL-011	PRO-017	\N
CL-012	PRO-018	Interés alto
CL-012	PRO-008	\N
CL-013	PRO-004	Cotización pendiente
CL-013	PRO-019	\N
CL-013	PRO-018	Interés alto
CL-013	PRO-012	Interés alto
CL-013	PRO-011	Cotización pendiente
CL-014	PRO-011	Seguimiento
CL-014	PRO-003	Interés alto
CL-014	PRO-015	\N
CL-014	PRO-010	Seguimiento
CL-014	PRO-021	Cotización pendiente
CL-014	PRO-007	\N
CL-015	PRO-021	Cotización pendiente
CL-015	PRO-023	\N
CL-016	PRO-021	Seguimiento
CL-016	PRO-015	Seguimiento
CL-017	PRO-007	Seguimiento
CL-017	PRO-001	\N
CL-018	PRO-003	\N
CL-018	PRO-018	Interés alto
CL-018	PRO-021	Interés alto
CL-018	PRO-010	Cotización pendiente
CL-018	PRO-016	Interés alto
CL-019	PRO-024	Seguimiento
CL-019	PRO-002	\N
CL-019	PRO-013	Seguimiento
CL-019	PRO-004	Seguimiento
CL-020	PRO-002	Seguimiento
CL-020	PRO-024	\N
CL-021	PRO-016	Interés alto
CL-021	PRO-020	Seguimiento
CL-022	PRO-001	Interés alto
CL-022	PRO-006	Cotización pendiente
CL-022	PRO-021	Interés alto
CL-023	PRO-020	Interés alto
CL-023	PRO-006	\N
CL-023	PRO-019	Seguimiento
CL-023	PRO-003	Interés alto
CL-023	PRO-004	Seguimiento
CL-024	PRO-011	Seguimiento
CL-024	PRO-024	Cotización pendiente
CL-024	PRO-022	Seguimiento
CL-024	PRO-013	Interés alto
CL-024	PRO-004	Seguimiento
CL-025	PRO-003	\N
CL-025	PRO-004	Seguimiento
CL-025	PRO-009	Cotización pendiente
CL-025	PRO-005	Seguimiento
CL-026	PRO-008	\N
CL-026	PRO-019	Seguimiento
CL-026	PRO-002	Interés alto
CL-026	PRO-005	\N
CL-026	PRO-004	Interés alto
CL-027	PRO-001	Interés alto
CL-027	PRO-006	Cotización pendiente
CL-028	PRO-023	Seguimiento
CL-028	PRO-025	Cotización pendiente
CL-028	PRO-016	\N
CL-028	PRO-005	\N
CL-028	PRO-007	Seguimiento
CL-029	PRO-020	Seguimiento
CL-029	PRO-023	\N
CL-029	PRO-002	Interés alto
CL-030	PRO-012	Seguimiento
CL-030	PRO-014	Seguimiento
CL-030	PRO-001	Interés alto
CL-030	PRO-018	Interés alto
\.


--
-- Data for Name: clientes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.clientes (codigo_cliente, razon_social, nombre_comercial, ruc_tax_id, tipo_cliente, estado, mercado_pais_destino, moneda_habitual, condicion_pago, incoterm_habitual, canal_venta, requisitos_particulares, responsable_comercial_interno, fecha_registro, observaciones) FROM stdin;
CL-001	Boutique Parisienne S.A.	Atelier 33	CO62008140	BOUTIQUE	ACTIVO	CO	EUR	Crédito 60 días	DDP	DIRECTO	Requisitos estándar	TR-008	2017-06-16	Cliente Boutique Parisienne S.A.
CL-002	Textil Norte Distribuciones S.A.C.	Textil Norte	BR53298644	BOUTIQUE	ACTIVO	BR	USD	Contado	CPT	DIRECTO	Requisitos estándar	TR-006	2016-06-23	Cliente Textil Norte Distribuciones S.A.C.
CL-003	Boutique Los Andes	Los Andes	US98434857	BOUTIQUE	ACTIVO	US	EUR	Crédito 30 días	FOB	DIRECTO	Requisitos estándar	TR-003	2018-01-03	Cliente Boutique Los Andes
CL-004	Silk Road Import LLC	Silk Road	PE24368701	BOUTIQUE	ACTIVO	PE	PEN	Contado	EXW	DIRECTO	Requisitos estándar	TR-002	2014-09-18	Cliente Silk Road Import LLC
CL-005	Mirador del Altiplano EIRL	Mirador	BR62156850	BOUTIQUE	ACTIVO	BR	EUR	Contado	DDP	DIRECTO	Requisitos estándar	TR-010	2019-09-28	Cliente Mirador del Altiplano EIRL
CL-006	Knitwear Latino S.A.	Knitwear Latino	PE39624910	BOUTIQUE	ACTIVO	PE	USD	Crédito 30 días	FOB	DIRECTO	Requisitos estándar	TR-004	2025-01-08	Cliente Knitwear Latino S.A.
CL-007	Milan Textile Group S.r.l.	Milan Textile	US95753950	BOUTIQUE	ACTIVO	US	USD	Crédito 30 días	CIF	DIRECTO	Requisitos estándar	TR-009	2023-05-01	Cliente Milan Textile Group S.r.l.
CL-008	Osaka Wool Trading Co.	Osaka Wool	IT17824896	BOUTIQUE	ACTIVO	IT	EUR	Crédito 90 días	DDP	DIRECTO	Requisitos estándar	TR-001	2015-07-31	Cliente Osaka Wool Trading Co.
CL-009	Andean Style Boutique	Andean Style	FR38977615	BOUTIQUE	ACTIVO	FR	PEN	Crédito 30 días	FOB	DIRECTO	Requisitos estándar	TR-004	2022-08-23	Cliente Andean Style Boutique
CL-010	Wool & Craft Distributors GmbH	Wool Craft	CL80624297	BOUTIQUE	ACTIVO	CL	PEN	Crédito 60 días	DDP	DIRECTO	Requisitos estándar	TR-003	2023-04-25	Cliente Wool & Craft Distributors GmbH
CL-011	Alpaca World Inc.	Alpaca World	GB95714702	DISTRIBUIDOR	ACTIVO	GB	PEN	Crédito 90 días	CPT	BROKER	Requisitos estándar	TR-008	2023-07-31	Cliente Alpaca World Inc.
CL-012	Textile Express S.A. de C.V.	Textile Express	US34212413	DISTRIBUIDOR	ACTIVO	US	PEN	Contado	DDP	BROKER	Requisitos estándar	TR-006	2017-07-19	Cliente Textile Express S.A. de C.V.
CL-013	Patagonia Fibras S.A.	Patagonia Fibras	DE69460086	DISTRIBUIDOR	ACTIVO	DE	EUR	Crédito 90 días	CIF	BROKER	Requisitos estándar	TR-009	2021-04-13	Cliente Patagonia Fibras S.A.
CL-014	Amazonas Textiles EIRL	Amazonas Textiles	IT94992144	DISTRIBUIDOR	ACTIVO	IT	USD	Contado	CPT	BROKER	Requisitos estándar	TR-006	2019-05-26	Cliente Amazonas Textiles EIRL
CL-015	Boutique Cusco	Boutique Cusco	BR38712948	DISTRIBUIDOR	ACTIVO	BR	EUR	Contado	DDP	BROKER	Requisitos estándar	TR-005	2022-01-28	Cliente Boutique Cusco
CL-016	Kyoto Knitwear Ltd.	Kyoto Knit	JP63296593	DISTRIBUIDOR	ACTIVO	JP	USD	Crédito 30 días	CPT	FERIA	Requisitos estándar	TR-001	2020-05-19	Cliente Kyoto Knitwear Ltd.
CL-017	Barcelona Alpaca SL	Barcelona Alpaca	BR79472352	DISTRIBUIDOR	ACTIVO	BR	PEN	Crédito 60 días	CIF	FERIA	Requisitos estándar	TR-001	2020-09-26	Cliente Barcelona Alpaca SL
CL-018	Toulouse Fibras SAS	Toulouse Fibras	CL52265790	DISTRIBUIDOR	ACTIVO	CL	PEN	Crédito 30 días	CPT	FERIA	Requisitos estándar	TR-005	2025-06-20	Cliente Toulouse Fibras SAS
CL-019	Montevideo Lana S.A.	Montevideo Lana	DE86720441	BROKER	ACTIVO	DE	EUR	Crédito 60 días	FOB	FERIA	Requisitos estándar	TR-001	2024-04-29	Cliente Montevideo Lana S.A.
CL-020	Lima Fashion Store S.A.C.	Lima Fashion	IT28576833	BROKER	ACTIVO	IT	PEN	Crédito 90 días	CIF	FERIA	Requisitos estándar	TR-010	2019-08-09	Cliente Lima Fashion Store S.A.C.
CL-021	Nordic Wool Trading A/S	Nordic Wool	CL50305910	BROKER	ACTIVO	CL	USD	Crédito 30 días	DDP	FERIA	Requisitos estándar	TR-007	2018-11-17	Cliente Nordic Wool Trading A/S
CL-022	Shanghai Import Co.	Shanghai Import	GB53579429	BROKER	ACTIVO	GB	PEN	Contado	EXW	DIGITAL	Requisitos estándar	TR-008	2016-02-21	Cliente Shanghai Import Co.
CL-023	Brisbane Textile Pty Ltd	Brisbane Textile	BR50318100	EMPRESA	ACTIVO	BR	EUR	Crédito 30 días	CPT	DIGITAL	Requisitos estándar	TR-010	2022-07-23	Cliente Brisbane Textile Pty Ltd
CL-024	South Africa Wool Corp	SA Wool	US54881018	EMPRESA	ACTIVO	US	PEN	Crédito 90 días	DAP	DIGITAL	Requisitos estándar	TR-007	2016-09-14	Cliente South Africa Wool Corp
CL-025	Dubai Alpaca Trading LLC	Dubai Alpaca	AU97614538	EMPRESA	ACTIVO	AU	PEN	Crédito 30 días	CPT	DIGITAL	Requisitos estándar	TR-007	2015-03-20	Cliente Dubai Alpaca Trading LLC
CL-026	Cairo Cotton Import Co.	Cairo Cotton	FR15527388	EMPRESA	INACTIVO	FR	EUR	Crédito 90 días	DDP	DIGITAL	Requisitos estándar	TR-010	2017-05-10	Cliente Cairo Cotton Import Co.
CL-027	Boutique Andina	Boutique Andina	IT39634895	CONSUMIDOR	INACTIVO	IT	EUR	Crédito 60 días	FOB	OTRO	Requisitos estándar	TR-007	2023-12-30	Cliente Boutique Andina
CL-028	Highland Fibras S.A.C.	Highland Fibras	AU87209399	CONSUMIDOR	INACTIVO	AU	EUR	Crédito 30 días	EXW	OTRO	Requisitos estándar	TR-007	2020-07-01	Cliente Highland Fibras S.A.C.
CL-029	Textiles del Mundo S.A.	Textiles Mundo	AU29865888	OTRO	PROSPECTO	AU	USD	Crédito 60 días	CIF	OTRO	Requisitos estándar	TR-002	2024-09-03	Cliente Textiles del Mundo S.A.
CL-030	Alpaca Premium Shop EIRL	Alpaca Premium	BR16618423	OTRO	PROSPECTO	BR	EUR	Contado	CIF	OTRO	Requisitos estándar	TR-002	2022-12-09	Cliente Alpaca Premium Shop EIRL
\.


--
-- Data for Name: compras; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.compras (codigo_compra, codigo_proveedor, fecha_compra, moneda_codigo, estado, observaciones) FROM stdin;
COM-001	PR-010	2025-12-03	EUR	CERRADA	Compra de materia prima e insumos
COM-002	PR-009	2025-09-21	USD	CERRADA	Compra de materia prima e insumos
COM-003	PR-013	2026-04-17	EUR	CERRADA	Compra de materia prima e insumos
COM-004	PR-004	2025-10-20	PEN	CERRADA	Compra de materia prima e insumos
COM-005	PR-004	2025-07-28	PEN	CERRADA	Compra de materia prima e insumos
COM-006	PR-011	2026-01-29	USD	CERRADA	Compra de materia prima e insumos
COM-007	PR-003	2025-08-21	EUR	CERRADA	Compra de materia prima e insumos
COM-008	PR-015	2025-06-23	PEN	CERRADA	Compra de materia prima e insumos
COM-009	PR-011	2025-12-04	USD	CERRADA	Compra de materia prima e insumos
COM-010	PR-004	2026-01-09	USD	CERRADA	Compra de materia prima e insumos
COM-011	PR-006	2026-04-12	USD	CERRADA	Compra de materia prima e insumos
COM-012	PR-001	2025-07-24	EUR	CERRADA	Compra de materia prima e insumos
COM-013	PR-001	2026-03-03	PEN	CERRADA	Compra de materia prima e insumos
COM-014	PR-003	2026-07-08	PEN	CERRADA	Compra de materia prima e insumos
COM-015	PR-008	2026-02-19	PEN	CERRADA	Compra de materia prima e insumos
COM-016	PR-002	2025-09-29	EUR	CERRADA	Compra de materia prima e insumos
COM-017	PR-008	2026-03-31	EUR	CERRADA	Compra de materia prima e insumos
COM-018	PR-006	2026-01-01	PEN	CERRADA	Compra de materia prima e insumos
COM-019	PR-012	2026-05-13	USD	CERRADA	Compra de materia prima e insumos
COM-020	PR-004	2026-07-04	PEN	CERRADA	Compra de materia prima e insumos
COM-021	PR-006	2025-09-25	PEN	CERRADA	Compra de materia prima e insumos
COM-022	PR-004	2026-06-13	USD	CERRADA	Compra de materia prima e insumos
COM-023	PR-014	2025-09-11	USD	CERRADA	Compra de materia prima e insumos
COM-024	PR-015	2025-09-21	PEN	CERRADA	Compra de materia prima e insumos
COM-025	PR-008	2026-03-27	USD	CERRADA	Compra de materia prima e insumos
COM-026	PR-001	2026-01-10	PEN	CERRADA	Compra de materia prima e insumos
COM-027	PR-004	2026-04-09	USD	CERRADA	Compra de materia prima e insumos
COM-028	PR-003	2025-12-16	USD	CERRADA	Compra de materia prima e insumos
COM-029	PR-003	2026-01-21	EUR	CERRADA	Compra de materia prima e insumos
COM-030	PR-004	2026-04-20	USD	CERRADA	Compra de materia prima e insumos
COM-031	PR-005	2025-09-12	USD	CERRADA	Compra de materia prima e insumos
COM-032	PR-003	2025-06-17	EUR	CERRADA	Compra de materia prima e insumos
COM-033	PR-010	2025-07-01	USD	CERRADA	Compra de materia prima e insumos
COM-034	PR-003	2025-07-27	USD	CERRADA	Compra de materia prima e insumos
COM-035	PR-008	2026-01-01	PEN	CERRADA	Compra de materia prima e insumos
COM-036	PR-013	2025-11-23	PEN	CERRADA	Compra de materia prima e insumos
COM-037	PR-015	2025-10-30	EUR	CERRADA	Compra de materia prima e insumos
COM-038	PR-003	2026-07-10	EUR	CERRADA	Compra de materia prima e insumos
COM-039	PR-010	2025-08-27	EUR	CERRADA	Compra de materia prima e insumos
COM-040	PR-009	2025-09-26	PEN	CERRADA	Compra de materia prima e insumos
COM-041	PR-007	2026-02-23	USD	CERRADA	Compra de materia prima e insumos
COM-042	PR-014	2025-09-19	EUR	CERRADA	Compra de materia prima e insumos
COM-043	PR-008	2026-01-23	USD	CERRADA	Compra de materia prima e insumos
COM-044	PR-001	2026-06-09	USD	CERRADA	Compra de materia prima e insumos
COM-045	PR-012	2025-10-05	PEN	CERRADA	Compra de materia prima e insumos
COM-046	PR-006	2026-01-09	EUR	CERRADA	Compra de materia prima e insumos
COM-047	PR-004	2026-03-30	PEN	CERRADA	Compra de materia prima e insumos
COM-048	PR-015	2026-03-21	PEN	CERRADA	Compra de materia prima e insumos
COM-049	PR-007	2025-06-23	PEN	CERRADA	Compra de materia prima e insumos
COM-050	PR-008	2026-06-11	EUR	CERRADA	Compra de materia prima e insumos
COM-051	PR-001	2026-01-04	EUR	CERRADA	Compra de materia prima e insumos
COM-052	PR-007	2026-02-01	EUR	CERRADA	Compra de materia prima e insumos
COM-053	PR-014	2025-07-21	USD	CERRADA	Compra de materia prima e insumos
COM-054	PR-008	2025-10-02	PEN	CERRADA	Compra de materia prima e insumos
COM-055	PR-009	2026-06-21	PEN	CERRADA	Compra de materia prima e insumos
COM-056	PR-012	2026-06-10	USD	PENDIENTE	Compra de materia prima e insumos
COM-057	PR-003	2025-12-01	USD	PENDIENTE	Compra de materia prima e insumos
COM-058	PR-011	2025-07-17	PEN	EN_PROCESO	Compra de materia prima e insumos
COM-059	PR-011	2025-11-04	PEN	EN_PROCESO	Compra de materia prima e insumos
COM-060	PR-014	2026-03-20	EUR	PENDIENTE	Compra de materia prima e insumos
\.


--
-- Data for Name: comprobantes_pago; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.comprobantes_pago (codigo_pago, tipo_documento, serie, numero, fecha_emision, fecha_pago, codigo_cliente, codigo_proveedor, rol_contraparte, estado, concepto, base_imponible, impuestos, monto_total, moneda_codigo, tipo_cambio, medio_pago, cuenta_referencia_bancaria, responsable_registro, fecha_compra) FROM stdin;
PAG-001-1	FACTURA	0003	22671	2025-09-10	2026-06-17	CL-030	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-001	2414.69	494.58	2909.27	EUR	3.7538107333048765	EFECTIVO	Cuenta-7436	TR-004	\N
PAG-001-2	BOLETA	0002	26979	2026-06-05	2026-03-07	CL-030	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-001	4293.22	879.33	5172.549999999999	EUR	3.6300415014092415	DEPOSITO	Cuenta-7942	TR-020	\N
PAG-003-1	FACTURA	0005	28504	2025-07-23	\N	CL-007	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-003	1295.65	265.37	1561.02	USD	3.668287610139061	YAPE	Cuenta-2225	TR-019	\N
PAG-003-2	BOLETA	0003	41959	2025-09-10	\N	CL-007	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-003	2361.93	483.77	2845.7000000000003	USD	3.5591369756676103	DEPOSITO	Cuenta-9169	TR-002	\N
PAG-004-1	RECIBO	0001	49009	2026-04-13	2025-08-22	CL-019	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-004	28479.2	5833.09	34312.29	EUR	3.5087864545524443	TRANSFERENCIA	Cuenta-1170	TR-005	\N
PAG-005-1	FACTURA	0005	54172	2026-04-23	2026-02-14	CL-024	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-005	1206.07	247.03	1453.1	PEN	\N	TRANSFERENCIA	Cuenta-9548	TR-017	\N
PAG-006-1	FACTURA	0002	47664	2025-12-15	2026-02-17	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-006	6611.8	1354.23	7966.03	USD	3.760357636110063	YAPE	Cuenta-4326	TR-013	\N
PAG-006-2	BOLETA	0004	21522	2026-05-18	2025-12-05	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-006	20679.91	4235.65	24915.560000000005	USD	3.785448378778617	YAPE	Cuenta-2672	TR-005	\N
PAG-007-1	BOLETA	0001	89282	2025-06-26	2026-05-27	CL-008	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-007	20866.78	4273.92	25140.699999999997	EUR	3.5746832734919454	TRANSFERENCIA	Cuenta-4597	TR-004	\N
PAG-008-1	FACTURA	0003	10090	2025-08-27	2026-06-13	CL-008	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-008	29713.92	6085.98	35799.9	EUR	3.7280782256717004	TRANSFERENCIA	Cuenta-6769	TR-016	\N
PAG-009-1	RECIBO	0004	14780	2025-10-17	\N	CL-008	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-009	7508.95	1537.98	9046.93	EUR	3.705735247252827	TRANSFERENCIA	Cuenta-3423	TR-014	\N
PAG-009-2	BOLETA	0001	32030	2026-03-23	\N	CL-008	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-009	5983.04	1225.44	7208.48	EUR	3.7223037288244205	DEPOSITO	Cuenta-6888	TR-007	\N
PAG-010-1	FACTURA	0004	89854	2025-08-15	\N	CL-013	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-010	7885.9	1615.18	9501.08	EUR	3.639895241739429	TARJETA	Cuenta-9571	TR-010	\N
PAG-010-2	FACTURA	0003	63810	2025-10-26	\N	CL-013	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-010	15390.13	3152.19	18542.32	EUR	3.519384947716709	EFECTIVO	Cuenta-1255	TR-015	\N
PAG-011-1	FACTURA	0004	46483	2025-10-06	2026-06-13	CL-019	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-011	2653.36	543.46	3196.82	EUR	3.6911133946170827	DEPOSITO	Cuenta-7539	TR-004	\N
PAG-012-1	BOLETA	0001	99072	2025-08-11	2026-05-11	CL-006	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-012	6160.51	1261.79	7422.3	USD	3.772054634919144	TARJETA	Cuenta-9391	TR-012	\N
PAG-012-2	RECIBO	0003	07018	2026-06-22	2026-01-18	CL-006	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-012	9638.13	1974.08	11612.21	USD	3.537780752188583	TRANSFERENCIA	Cuenta-8582	TR-017	\N
PAG-012-3	FACTURA	0001	35413	2026-04-29	2025-08-24	CL-006	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-012	13457.84	2756.43	16214.27	USD	3.6000450363628707	TRANSFERENCIA	Cuenta-5760	TR-019	\N
PAG-013-1	FACTURA	0004	03232	2026-02-14	2026-02-13	CL-004	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-013	19444.71	3982.65	23427.36	PEN	\N	DEPOSITO	Cuenta-1911	TR-004	\N
PAG-014-1	BOLETA	0001	73953	2025-12-17	\N	CL-006	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-014	7519.72	1540.18	9059.9	USD	3.5033058931988585	EFECTIVO	Cuenta-1558	TR-020	\N
PAG-014-2	FACTURA	0004	94774	2026-01-21	\N	CL-006	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-014	21484.08	4400.35	25884.43	USD	3.583071211745858	TARJETA	Cuenta-6861	TR-017	\N
PAG-015-1	RECIBO	0005	45626	2026-03-27	\N	CL-023	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-015	25249.28	5171.54	30420.82	EUR	3.6852425072265107	DEPOSITO	Cuenta-2107	TR-002	\N
PAG-016-1	FACTURA	0001	98296	2025-07-08	\N	CL-022	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-016	12994.06	2661.44	15655.5	PEN	\N	DEPOSITO	Cuenta-7132	TR-020	\N
PAG-017-1	FACTURA	0002	04357	2025-08-11	\N	CL-011	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-017	13887.92	2844.51	16732.43	PEN	\N	TRANSFERENCIA	Cuenta-6891	TR-014	\N
PAG-019-1	BOLETA	0003	08907	2025-08-20	\N	CL-018	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-019	9075.63	1858.86	10934.490000000002	PEN	\N	EFECTIVO	Cuenta-2225	TR-018	\N
PAG-020-1	RECIBO	0002	85241	2025-11-27	\N	CL-030	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-020	5522.85	1131.19	6654.04	EUR	3.6294546689337324	EFECTIVO	Cuenta-4731	TR-001	\N
PAG-020-2	RECIBO	0005	49728	2026-05-16	\N	CL-030	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-020	17334.33	3550.41	20884.739999999998	EUR	3.705078520040043	TRANSFERENCIA	Cuenta-8899	TR-002	\N
PAG-021-1	RECIBO	0002	38328	2025-08-06	\N	CL-014	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-021	21170.93	4336.21	25507.14	USD	3.6818371535788894	DEPOSITO	Cuenta-3005	TR-003	\N
PAG-022-1	FACTURA	0001	65393	2025-06-18	\N	CL-007	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-022	10592.14	2169.48	12761.62	USD	3.58108957173966	YAPE	Cuenta-7294	TR-010	\N
PAG-022-2	RECIBO	0004	64928	2025-06-10	\N	CL-007	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-022	12436.1	2547.15	14983.249999999998	USD	3.7588318430988226	DEPOSITO	Cuenta-8274	TR-002	\N
PAG-023-1	RECIBO	0005	68015	2025-10-12	\N	CL-022	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-023	4971.63	1018.29	5989.92	PEN	\N	TARJETA	Cuenta-7247	TR-015	\N
PAG-024-1	BOLETA	0001	47019	2026-02-01	\N	CL-009	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-024	4143.03	848.57	4991.6	PEN	\N	YAPE	Cuenta-4569	TR-014	\N
PAG-025-1	FACTURA	0003	70837	2026-06-03	\N	CL-009	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-025	4808.92	984.96	5793.88	PEN	\N	TRANSFERENCIA	Cuenta-4845	TR-012	\N
PAG-025-2	RECIBO	0001	31062	2025-09-13	\N	CL-009	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-025	1308.64	268.04	1576.68	PEN	\N	EFECTIVO	Cuenta-7084	TR-014	\N
PAG-025-3	FACTURA	0001	42801	2026-04-07	\N	CL-009	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-025	1940.43	397.44	2337.87	PEN	\N	EFECTIVO	Cuenta-6488	TR-014	\N
PAG-027-1	FACTURA	0005	61910	2026-05-04	\N	CL-025	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-027	9257.55	1896.12	11153.67	PEN	\N	YAPE	Cuenta-9525	TR-015	\N
PAG-029-1	FACTURA	0005	64776	2026-04-20	\N	CL-003	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-029	20369.2	4172	24541.2	EUR	3.764432372389685	TARJETA	Cuenta-3947	TR-015	\N
PAG-030-1	BOLETA	0004	42001	2026-01-11	2025-09-29	CL-028	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-030	11365.36	2327.84	13693.2	EUR	3.6526001573857663	YAPE	Cuenta-5576	TR-004	\N
PAG-030-2	BOLETA	0003	06330	2026-03-16	2026-03-23	CL-028	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-030	12838.77	2629.63	15468.399999999998	EUR	3.769190487694428	YAPE	Cuenta-9326	TR-014	\N
PAG-031-1	FACTURA	0003	74864	2026-01-05	2026-07-10	CL-025	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-031	3939.14	806.81	4745.95	PEN	\N	DEPOSITO	Cuenta-9534	TR-005	\N
PAG-031-2	FACTURA	0001	58250	2026-01-08	2026-03-10	CL-025	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-031	14790.95	3029.47	17820.420000000002	PEN	\N	EFECTIVO	Cuenta-2423	TR-005	\N
PAG-032-1	BOLETA	0002	26028	2026-04-22	2025-08-15	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-032	5719.63	1171.49	6891.12	EUR	3.7852498274660995	TARJETA	Cuenta-1052	TR-014	\N
PAG-032-2	RECIBO	0005	27335	2026-05-30	2025-09-30	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-032	5872.08	1202.72	7074.8	EUR	3.5116438189554797	EFECTIVO	Cuenta-7230	TR-019	\N
PAG-034-1	RECIBO	0002	44544	2026-04-22	2025-07-24	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-034	2288.48	468.72	2757.2	USD	3.592553194867752	DEPOSITO	Cuenta-4625	TR-019	\N
PAG-034-2	RECIBO	0001	80387	2026-04-09	2025-12-16	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-034	1457.01	298.42	1755.43	USD	3.5387646003178386	YAPE	Cuenta-1326	TR-001	\N
PAG-034-3	RECIBO	0003	46230	2026-06-28	2026-04-10	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-034	3700.9	758.02	4458.920000000001	USD	3.519039434168335	TRANSFERENCIA	Cuenta-9497	TR-007	\N
PAG-035-1	BOLETA	0001	10031	2025-07-08	\N	CL-006	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-035	8980.29	1839.34	10819.630000000001	USD	3.651352898900463	DEPOSITO	Cuenta-1330	TR-001	\N
PAG-036-1	RECIBO	0005	66401	2025-10-04	2026-01-12	CL-004	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-036	7039.06	1441.74	8480.8	PEN	\N	TRANSFERENCIA	Cuenta-9143	TR-013	\N
PAG-037-1	FACTURA	0001	42133	2026-05-19	\N	CL-015	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-037	12184.55	2495.63	14680.18	EUR	3.669593708065294	DEPOSITO	Cuenta-1091	TR-009	\N
PAG-038-1	FACTURA	0003	15412	2026-01-09	\N	CL-026	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-038	8051.49	1649.1	9700.59	EUR	3.798723293753468	EFECTIVO	Cuenta-9560	TR-011	\N
PAG-038-2	RECIBO	0002	18549	2025-10-27	\N	CL-026	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-038	11172.08	2288.26	13460.34	EUR	3.6569753721766705	TARJETA	Cuenta-7082	TR-017	\N
PAG-039-1	FACTURA	0001	70482	2026-01-21	\N	CL-007	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-039	2152.8	440.93	2593.73	USD	3.5993105391294833	TRANSFERENCIA	Cuenta-8679	TR-020	\N
PAG-039-2	FACTURA	0003	82421	2025-06-08	\N	CL-007	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-039	1522.84	311.91	1834.75	USD	3.7783638496532452	EFECTIVO	Cuenta-5656	TR-014	\N
PAG-039-3	RECIBO	0004	33391	2026-03-15	\N	CL-007	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-039	2953.72	604.98	3558.7000000000007	USD	3.662305097970961	TARJETA	Cuenta-2269	TR-019	\N
PAG-041-1	FACTURA	0005	51544	2025-12-11	\N	CL-007	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-041	2710.88	555.24	3266.12	USD	3.73217588674768	DEPOSITO	Cuenta-6816	TR-010	\N
PAG-042-1	FACTURA	0002	57945	2025-12-02	\N	CL-029	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-042	30384.66	6223.36	36608.020000000004	USD	3.657800778437157	TRANSFERENCIA	Cuenta-6085	TR-011	\N
PAG-043-1	FACTURA	0002	10856	2026-01-01	\N	CL-017	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-043	31966.94	6547.44	38514.38	PEN	\N	TRANSFERENCIA	Cuenta-1918	TR-015	\N
PAG-044-1	RECIBO	0005	53642	2025-08-28	\N	CL-028	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-044	14030.8	2873.78	16904.579999999998	EUR	3.6905899131599704	TRANSFERENCIA	Cuenta-6098	TR-009	\N
PAG-045-1	FACTURA	0003	26113	2025-08-30	\N	CL-004	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-045	4450.73	911.59	5362.32	PEN	\N	EFECTIVO	Cuenta-5249	TR-015	\N
PAG-047-1	FACTURA	0002	46925	2025-11-04	2025-09-22	CL-007	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-047	17066.3	3495.51	20561.81	USD	3.640052369714032	TARJETA	Cuenta-1356	TR-015	\N
PAG-048-1	FACTURA	0005	98547	2025-08-11	\N	CL-023	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-048	6668.78	1365.9	8034.68	EUR	3.5389672480450716	EFECTIVO	Cuenta-1881	TR-003	\N
PAG-048-2	BOLETA	0002	60371	2025-06-01	\N	CL-023	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-048	2451.78	502.17	2953.95	EUR	3.6975825804788416	TARJETA	Cuenta-3819	TR-010	\N
PAG-048-3	FACTURA	0002	57220	2025-07-17	\N	CL-023	\N	RECEPTOR	EMITIDO	Pago parcial 3 de PED-048	2257.78	462.44	2720.2200000000003	EUR	3.717240316222755	TARJETA	Cuenta-7131	TR-001	\N
PAG-049-1	RECIBO	0005	98525	2025-12-21	\N	CL-016	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-049	13334.54	2731.17	16065.71	USD	3.7743758002160552	TARJETA	Cuenta-3262	TR-016	\N
PAG-051-1	RECIBO	0003	25902	2026-02-19	\N	CL-027	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-051	15728.46	3221.49	18949.95	EUR	3.7438505328026115	DEPOSITO	Cuenta-8125	TR-002	\N
PAG-055-1	FACTURA	0001	54307	2026-05-03	2025-09-05	CL-003	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-055	29879.17	6119.83	35999	EUR	3.5824305979916153	DEPOSITO	Cuenta-6212	TR-004	\N
PAG-056-1	FACTURA	0002	98044	2026-02-27	\N	CL-019	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-056	4638.63	950.08	5588.71	EUR	3.6107574365378157	EFECTIVO	Cuenta-6166	TR-015	\N
PAG-056-2	FACTURA	0005	76669	2025-08-25	\N	CL-019	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-056	6287.87	1287.88	7575.749999999999	EUR	3.6872795410863155	YAPE	Cuenta-8070	TR-014	\N
PAG-057-1	BOLETA	0002	23282	2025-12-22	2025-11-25	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-057	30691.63	6286.24	36977.87	USD	3.5010012139365054	EFECTIVO	Cuenta-8602	TR-006	\N
PAG-058-1	FACTURA	0002	61889	2026-05-31	2025-10-11	CL-021	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-058	22726.55	4654.84	27381.39	USD	3.596817260532044	EFECTIVO	Cuenta-2061	TR-001	\N
PAG-059-1	BOLETA	0004	16261	2025-07-24	\N	CL-008	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-059	3064.78	627.73	3692.51	EUR	3.543795121864387	EFECTIVO	Cuenta-2831	TR-006	\N
PAG-059-2	BOLETA	0002	31860	2026-02-03	\N	CL-008	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-059	4509.62	923.66	5433.279999999999	EUR	3.563025495256128	TRANSFERENCIA	Cuenta-6407	TR-003	\N
PAG-060-1	RECIBO	0003	19447	2026-03-27	\N	CL-025	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-060	2748.93	563.03	3311.96	PEN	\N	TRANSFERENCIA	Cuenta-5250	TR-012	\N
PAG-060-2	RECIBO	0004	62518	2026-04-13	\N	CL-025	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-060	10266.73	2102.82	12369.55	PEN	\N	TARJETA	Cuenta-6639	TR-005	\N
PAG-061-1	RECIBO	0001	07337	2026-01-15	2026-04-17	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-061	8601.73	1761.8	10363.53	PEN	\N	YAPE	Cuenta-5062	TR-008	\N
PAG-061-2	RECIBO	0002	29929	2026-05-20	2026-07-03	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-061	3506.07	718.11	4224.18	PEN	\N	DEPOSITO	Cuenta-3907	TR-002	\N
PAG-061-3	RECIBO	0003	11975	2026-06-16	2025-10-06	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-061	3861.48	790.91	4652.389999999998	PEN	\N	TRANSFERENCIA	Cuenta-3171	TR-017	\N
PAG-062-1	BOLETA	0005	63345	2026-02-19	\N	CL-008	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-062	3696.44	757.1	4453.54	EUR	3.5851267113196155	EFECTIVO	Cuenta-5328	TR-018	\N
PAG-062-2	RECIBO	0005	65938	2025-11-06	\N	CL-008	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-062	5613.51	1149.75	6763.259999999999	EUR	3.6877765166164425	TRANSFERENCIA	Cuenta-3984	TR-016	\N
PAG-063-1	BOLETA	0003	69521	2026-01-28	\N	CL-017	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-063	6995.9	1432.9	8428.8	PEN	\N	TRANSFERENCIA	Cuenta-5916	TR-020	\N
PAG-064-1	RECIBO	0002	27343	2026-05-05	2026-07-02	CL-011	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-064	17781.36	3641.96	21423.32	PEN	\N	EFECTIVO	Cuenta-5829	TR-012	\N
PAG-065-1	RECIBO	0001	42539	2026-07-02	2026-07-11	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-065	17330.48	3549.62	20880.1	EUR	3.624133213961819	TARJETA	Cuenta-3464	TR-019	\N
PAG-066-1	FACTURA	0003	61385	2025-09-25	\N	CL-003	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-066	1784.88	365.58	2150.46	EUR	3.638241107081332	EFECTIVO	Cuenta-4260	TR-009	\N
PAG-067-1	RECIBO	0004	37048	2026-03-22	\N	CL-001	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-067	4618.42	945.94	5564.36	EUR	3.6001257709437025	TRANSFERENCIA	Cuenta-2237	TR-019	\N
PAG-067-2	FACTURA	0005	11499	2026-03-21	\N	CL-001	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-067	1941.6	397.68	2339.28	EUR	3.7767490643302652	YAPE	Cuenta-4127	TR-003	\N
PAG-067-3	BOLETA	0004	96854	2025-08-17	\N	CL-001	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-067	1848.84	378.68	2227.52	EUR	3.695133109384245	TRANSFERENCIA	Cuenta-3976	TR-019	\N
PAG-068-1	FACTURA	0002	40434	2025-09-01	2025-08-21	CL-023	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-068	2335.27	478.31	2813.58	EUR	3.5078673471512394	YAPE	Cuenta-1646	TR-005	\N
PAG-069-1	FACTURA	0002	66415	2026-03-24	\N	CL-011	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-069	3941.76	807.35	4749.11	PEN	\N	YAPE	Cuenta-2993	TR-006	\N
PAG-069-2	RECIBO	0005	46975	2026-06-19	\N	CL-011	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-069	5097.17	1044	6141.169999999999	PEN	\N	EFECTIVO	Cuenta-7801	TR-007	\N
PAG-070-1	FACTURA	0003	48720	2026-04-13	2026-01-29	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-070	38303.84	7845.36	46149.2	PEN	\N	TARJETA	Cuenta-7868	TR-006	\N
PAG-071-1	FACTURA	0001	45701	2025-09-23	\N	CL-024	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-071	5790.15	1185.94	6976.09	PEN	\N	TRANSFERENCIA	Cuenta-7879	TR-003	\N
PAG-071-2	BOLETA	0005	57727	2025-08-08	\N	CL-024	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-071	8329.37	1706.01	10035.380000000001	PEN	\N	YAPE	Cuenta-1011	TR-010	\N
PAG-072-1	FACTURA	0005	96523	2025-06-18	2026-01-14	CL-009	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-072	28291.16	5794.57	34085.73	PEN	\N	TRANSFERENCIA	Cuenta-4242	TR-006	\N
PAG-073-1	RECIBO	0004	86934	2025-07-20	\N	CL-027	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-073	6060.63	1241.33	7301.96	EUR	3.700403805500748	EFECTIVO	Cuenta-9504	TR-009	\N
PAG-073-2	RECIBO	0002	12398	2025-09-25	\N	CL-027	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-073	5188.52	1062.71	6251.23	EUR	3.7925263653489205	TRANSFERENCIA	Cuenta-2970	TR-018	\N
PAG-073-3	BOLETA	0003	59319	2026-01-10	\N	CL-027	\N	RECEPTOR	EMITIDO	Pago parcial 3 de PED-073	8811.6	1804.78	10616.380000000001	EUR	3.6659895620889476	TRANSFERENCIA	Cuenta-9269	TR-006	\N
PAG-074-1	RECIBO	0002	83219	2026-04-21	\N	CL-027	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-074	2687.39	550.43	3237.82	EUR	3.7576822443712894	TARJETA	Cuenta-3491	TR-018	\N
PAG-074-2	BOLETA	0001	52544	2025-10-30	\N	CL-027	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-074	4995.5	1023.18	6018.68	EUR	3.616931719856612	YAPE	Cuenta-7901	TR-016	\N
PAG-075-1	BOLETA	0003	01412	2026-04-23	2025-08-30	CL-010	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-075	19078.69	3907.68	22986.37	PEN	\N	YAPE	Cuenta-6098	TR-017	\N
PAG-077-1	RECIBO	0003	32987	2026-04-24	\N	CL-029	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-077	35183.33	7206.23	42389.560000000005	USD	3.652347065498299	DEPOSITO	Cuenta-5116	TR-012	\N
PAG-078-1	RECIBO	0001	28317	2026-03-18	\N	CL-022	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-078	16544.34	3388.6	19932.94	PEN	\N	TARJETA	Cuenta-1395	TR-011	\N
PAG-078-2	FACTURA	0004	33229	2025-12-01	\N	CL-022	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-078	20119.22	4120.81	24240.030000000002	PEN	\N	EFECTIVO	Cuenta-6773	TR-008	\N
PAG-080-1	FACTURA	0002	12238	2025-07-17	\N	CL-003	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-080	6158.04	1261.28	7419.32	EUR	3.7134996703221708	DEPOSITO	Cuenta-5315	TR-005	\N
PAG-080-2	BOLETA	0004	17437	2025-12-15	\N	CL-003	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-080	10986.27	2250.2	13236.470000000001	EUR	3.5310878079645547	EFECTIVO	Cuenta-2346	TR-011	\N
PAG-081-1	BOLETA	0002	41964	2026-03-04	\N	CL-008	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-081	3644.77	746.52	4391.29	EUR	3.6071222515636094	TARJETA	Cuenta-6270	TR-008	\N
PAG-081-2	FACTURA	0005	92846	2026-01-30	\N	CL-008	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-081	8288.76	1697.7	9986.46	EUR	3.660607974186878	TRANSFERENCIA	Cuenta-4732	TR-012	\N
PAG-082-1	BOLETA	0002	70729	2026-05-15	2026-04-27	CL-008	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-082	14571.98	2984.62	17556.6	EUR	3.594337577811034	TRANSFERENCIA	Cuenta-1867	TR-012	\N
PAG-082-2	FACTURA	0005	08340	2026-02-27	2026-01-28	CL-008	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-082	21570.45	4418.04	25988.489999999998	EUR	3.719114102783517	TARJETA	Cuenta-5076	TR-020	\N
PAG-083-1	FACTURA	0005	33787	2025-06-11	2026-05-07	CL-019	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-083	8798.83	1802.17	10601	EUR	3.5182702667609083	YAPE	Cuenta-1969	TR-012	\N
PAG-084-1	RECIBO	0002	77347	2026-02-21	2025-09-24	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-084	7691.78	1575.42	9267.2	EUR	3.770069180651877	DEPOSITO	Cuenta-4164	TR-020	\N
PAG-085-1	FACTURA	0003	82096	2026-01-05	2026-01-23	CL-015	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-085	21893.61	4484.23	26377.839999999997	EUR	3.6305416473233705	TRANSFERENCIA	Cuenta-9035	TR-001	\N
PAG-087-1	FACTURA	0002	93378	2025-11-11	2025-08-07	CL-024	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-087	9502.74	1946.34	11449.08	PEN	\N	TARJETA	Cuenta-9114	TR-007	\N
PAG-088-1	FACTURA	0004	05479	2026-05-23	2026-02-15	CL-022	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-088	20443	4187.12	24630.120000000003	PEN	\N	TARJETA	Cuenta-4653	TR-003	\N
PAG-089-1	RECIBO	0001	31687	2026-01-10	2026-05-12	CL-009	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-089	1207.9	247.4	1455.3	PEN	\N	EFECTIVO	Cuenta-8177	TR-005	\N
PAG-090-1	FACTURA	0004	49812	2025-08-18	\N	CL-022	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-090	6590.33	1349.83	7940.16	PEN	\N	EFECTIVO	Cuenta-9283	TR-003	\N
PAG-091-1	FACTURA	0002	00774	2025-12-13	\N	CL-011	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-091	4400.12	901.23	5301.35	PEN	\N	TRANSFERENCIA	Cuenta-1957	TR-013	\N
PAG-091-2	FACTURA	0005	71511	2025-07-08	\N	CL-011	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-091	4471.87	915.92	5387.79	PEN	\N	TRANSFERENCIA	Cuenta-8805	TR-019	\N
PAG-091-3	RECIBO	0005	50695	2026-01-17	\N	CL-011	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-091	3766.62	771.48	4538.099999999999	PEN	\N	TARJETA	Cuenta-9037	TR-020	\N
PAG-092-1	BOLETA	0004	17448	2026-06-06	\N	CL-021	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-092	15226.86	3118.76	18345.62	USD	3.6589810308946262	TARJETA	Cuenta-4554	TR-007	\N
PAG-093-1	RECIBO	0002	35825	2026-06-17	2026-06-14	CL-024	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-093	3235.45	662.68	3898.13	PEN	\N	YAPE	Cuenta-3553	TR-013	\N
PAG-094-1	BOLETA	0004	44384	2026-05-27	2025-09-28	CL-011	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-094	847.29	173.54	1020.83	PEN	\N	EFECTIVO	Cuenta-5968	TR-004	\N
PAG-094-2	FACTURA	0002	54420	2025-07-31	2026-03-30	CL-011	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-094	1750.15	358.47	2108.62	PEN	\N	YAPE	Cuenta-7712	TR-006	\N
PAG-095-1	BOLETA	0004	76663	2026-03-20	\N	CL-023	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-095	7276.83	1490.43	8767.26	EUR	3.554550099627674	TRANSFERENCIA	Cuenta-9057	TR-019	\N
PAG-097-1	FACTURA	0003	72257	2025-06-17	\N	CL-026	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-097	4001.21	819.52	4820.73	EUR	3.5391949568808974	YAPE	Cuenta-1174	TR-019	\N
PAG-097-2	BOLETA	0004	04717	2026-05-22	\N	CL-026	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-097	1636.89	335.27	1972.16	EUR	3.70157117531512	DEPOSITO	Cuenta-6499	TR-012	\N
PAG-097-3	RECIBO	0003	17347	2025-11-25	\N	CL-026	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-097	3009.84	616.47	3626.3100000000013	EUR	3.715735132086846	YAPE	Cuenta-4160	TR-016	\N
PAG-098-1	FACTURA	0001	94144	2025-07-17	2025-07-02	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-098	3909.52	800.75	4710.27	EUR	3.6298908102324443	TARJETA	Cuenta-4444	TR-002	\N
PAG-098-2	RECIBO	0005	25250	2026-01-30	2025-10-10	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-098	1043.63	213.75	1257.38	EUR	3.712471287670574	DEPOSITO	Cuenta-4048	TR-016	\N
PAG-098-3	FACTURA	0004	24239	2026-02-15	2025-07-04	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-098	1898.15	388.78	2286.9299999999994	EUR	3.5238674897905833	TARJETA	Cuenta-5313	TR-005	\N
PAG-099-1	FACTURA	0005	99045	2026-01-07	\N	CL-023	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-099	17716.75	3628.73	21345.48	EUR	3.523985483513851	DEPOSITO	Cuenta-1196	TR-003	\N
PAG-101-1	FACTURA	0001	65186	2025-12-18	2025-09-20	CL-007	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-101	29247.76	5990.5	35238.26	USD	3.5910566393206524	YAPE	Cuenta-5549	TR-008	\N
PAG-102-1	BOLETA	0005	15971	2026-04-03	2025-09-05	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-102	5142.8	1053.35	6196.15	USD	3.6588910161299193	EFECTIVO	Cuenta-7117	TR-005	\N
PAG-102-2	BOLETA	0001	02322	2026-01-15	2026-01-06	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-102	5715.63	1170.67	6886.300000000001	USD	3.625100173606224	TARJETA	Cuenta-6344	TR-008	\N
PAG-103-1	FACTURA	0005	64349	2026-01-23	\N	CL-018	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-103	25986.01	5322.44	31308.449999999997	PEN	\N	YAPE	Cuenta-5358	TR-003	\N
PAG-104-1	FACTURA	0005	79310	2025-08-01	\N	CL-026	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-104	5344.86	1094.73	6439.59	EUR	3.5886858725549726	TRANSFERENCIA	Cuenta-4193	TR-017	\N
PAG-104-2	BOLETA	0004	91836	2025-06-06	\N	CL-026	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-104	4746.36	972.15	5718.509999999998	EUR	3.5894531039766697	TARJETA	Cuenta-3360	TR-010	\N
PAG-105-1	FACTURA	0001	42800	2026-03-10	\N	CL-025	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-105	7566.44	1549.75	9116.189999999999	PEN	\N	DEPOSITO	Cuenta-7042	TR-005	\N
PAG-106-1	BOLETA	0001	54086	2025-11-23	\N	CL-021	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-106	26762.88	5481.55	32244.43	USD	3.725255207872934	DEPOSITO	Cuenta-7562	TR-018	\N
PAG-107-1	BOLETA	0004	03082	2026-05-09	2026-07-01	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-107	3371.43	690.53	4061.96	EUR	3.709137423518908	YAPE	Cuenta-2113	TR-002	\N
PAG-108-1	RECIBO	0002	77760	2025-11-03	\N	CL-029	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-108	11384.38	2331.74	13716.12	USD	3.6082814964587535	TRANSFERENCIA	Cuenta-4765	TR-019	\N
PAG-108-2	FACTURA	0003	01621	2025-09-19	\N	CL-029	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-108	11647.82	2385.7	14033.519999999999	USD	3.748876157807378	EFECTIVO	Cuenta-4380	TR-016	\N
PAG-109-1	FACTURA	0001	07018	2025-12-06	\N	CL-015	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-109	14938.65	3059.72	17998.370000000003	EUR	3.5645925923714907	TARJETA	Cuenta-7933	TR-012	\N
PAG-110-1	FACTURA	0003	03200	2026-05-10	2025-11-17	CL-001	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-110	7437.94	1523.43	8961.37	EUR	3.788956882518511	TARJETA	Cuenta-4847	TR-015	\N
PAG-110-2	RECIBO	0004	73262	2026-05-26	2026-03-08	CL-001	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-110	7817.85	1601.25	9419.1	EUR	3.7375891318131704	TRANSFERENCIA	Cuenta-5694	TR-012	\N
PAG-112-1	RECIBO	0004	68567	2026-05-03	2026-01-18	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-112	16607.67	3401.57	20009.24	PEN	\N	TARJETA	Cuenta-6752	TR-014	\N
PAG-112-2	FACTURA	0004	20409	2026-05-22	2025-10-05	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-112	15406.18	3155.48	18561.66	PEN	\N	TRANSFERENCIA	Cuenta-9265	TR-004	\N
PAG-113-1	BOLETA	0005	77292	2026-01-31	2026-05-22	CL-023	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-113	4014.89	822.33	4837.219999999999	EUR	3.6844409531205953	TRANSFERENCIA	Cuenta-9050	TR-002	\N
PAG-114-1	BOLETA	0003	91375	2026-03-17	\N	CL-009	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-114	20088.79	4114.57	24203.36	PEN	\N	DEPOSITO	Cuenta-9776	TR-002	\N
PAG-115-1	BOLETA	0005	13937	2026-01-01	2026-02-28	CL-010	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-115	6405.98	1312.07	7718.05	PEN	\N	TRANSFERENCIA	Cuenta-5569	TR-014	\N
PAG-115-2	FACTURA	0001	11436	2025-10-13	2026-06-06	CL-010	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-115	5052.18	1034.78	6086.96	PEN	\N	EFECTIVO	Cuenta-8776	TR-013	\N
PAG-116-1	BOLETA	0004	62749	2025-09-18	2025-08-20	CL-029	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-116	7889.43	1615.91	9505.34	USD	3.5517253914204034	YAPE	Cuenta-9870	TR-003	\N
PAG-116-2	RECIBO	0002	99683	2025-07-05	2026-03-02	CL-029	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-116	20750.81	4250.16	25000.969999999998	USD	3.65401537639618	TRANSFERENCIA	Cuenta-3698	TR-008	\N
PAG-117-1	BOLETA	0003	39780	2026-03-02	2026-05-06	CL-012	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-117	28879.34	5915.05	34794.39	PEN	\N	EFECTIVO	Cuenta-6048	TR-016	\N
PAG-118-1	RECIBO	0004	36507	2025-10-14	\N	CL-028	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-118	29228.19	5986.5	35214.69	EUR	3.679328152739662	TARJETA	Cuenta-3281	TR-010	\N
PAG-119-1	RECIBO	0005	36319	2026-02-17	2026-04-17	CL-018	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-119	9060.07	1855.68	10915.75	PEN	\N	DEPOSITO	Cuenta-4263	TR-009	\N
PAG-119-2	BOLETA	0005	14167	2026-01-30	2026-02-09	CL-018	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-119	6616.76	1355.24	7972	PEN	\N	DEPOSITO	Cuenta-6130	TR-004	\N
PAG-119-3	FACTURA	0003	99632	2025-06-28	2025-07-22	CL-018	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-119	8046.58	1648.09	9694.670000000002	PEN	\N	TRANSFERENCIA	Cuenta-5544	TR-004	\N
PAG-120-1	RECIBO	0003	72433	2025-11-29	\N	CL-026	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-120	1497.98	306.82	1804.8	EUR	3.7522303988852252	TARJETA	Cuenta-1376	TR-018	\N
PAG-121-1	BOLETA	0002	88253	2026-02-07	2026-02-09	CL-006	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-121	17902.66	3666.81	21569.47	USD	3.7368763272653815	YAPE	Cuenta-6608	TR-011	\N
PAG-122-1	RECIBO	0002	84604	2026-05-24	\N	CL-013	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-122	4068.29	833.27	4901.56	EUR	3.519408487794353	TRANSFERENCIA	Cuenta-7371	TR-019	\N
PAG-122-2	BOLETA	0004	55593	2025-07-16	\N	CL-013	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-122	1020.1	208.94	1229.04	EUR	3.6312087034916707	EFECTIVO	Cuenta-4744	TR-009	\N
PAG-122-3	FACTURA	0002	28723	2026-03-27	\N	CL-013	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-122	1874.73	383.98	2258.709999999999	EUR	3.6935026843484557	YAPE	Cuenta-9698	TR-007	\N
PAG-123-1	FACTURA	0003	71820	2026-01-27	\N	CL-025	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-123	12422.26	2544.32	14966.58	PEN	\N	DEPOSITO	Cuenta-3751	TR-008	\N
PAG-123-2	RECIBO	0001	08832	2026-07-01	\N	CL-025	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-123	11781.34	2413.04	14194.380000000003	PEN	\N	TRANSFERENCIA	Cuenta-5408	TR-006	\N
PAG-124-1	BOLETA	0002	93089	2025-07-27	\N	CL-018	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-124	17214.81	3525.93	20740.74	PEN	\N	TARJETA	Cuenta-3655	TR-020	\N
PAG-125-1	FACTURA	0001	28256	2026-01-09	\N	CL-005	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-125	36260.88	7426.93	43687.81	EUR	3.732521617349506	TARJETA	Cuenta-8371	TR-019	\N
PAG-126-1	BOLETA	0005	21751	2025-06-06	2025-08-21	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-126	16114.35	3300.53	19414.88	EUR	3.5437817083545124	YAPE	Cuenta-5417	TR-002	\N
PAG-127-1	BOLETA	0004	95873	2026-06-05	\N	CL-017	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-127	18164.56	3720.45	21885.01	PEN	\N	EFECTIVO	Cuenta-3358	TR-005	\N
PAG-127-2	BOLETA	0002	05491	2025-06-23	\N	CL-017	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-127	6042.89	1237.7	7280.59	PEN	\N	EFECTIVO	Cuenta-1198	TR-005	\N
PAG-127-3	FACTURA	0004	19877	2026-01-05	\N	CL-017	\N	RECEPTOR	CONCILIADO	Pago parcial 3 de PED-127	7483.45	1532.76	9016.21	PEN	\N	YAPE	Cuenta-5180	TR-007	\N
PAG-128-1	BOLETA	0001	77555	2025-11-01	\N	CL-002	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-128	24054.4	4926.81	28981.21	USD	3.7405021396200193	EFECTIVO	Cuenta-2744	TR-005	\N
PAG-129-1	RECIBO	0002	53126	2026-01-07	\N	CL-008	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-129	7774.46	1592.36	9366.82	EUR	3.7548350182960433	EFECTIVO	Cuenta-4985	TR-020	\N
PAG-129-2	RECIBO	0004	10864	2025-07-22	\N	CL-008	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-129	3116.97	638.42	3755.39	EUR	3.5246284591011188	TRANSFERENCIA	Cuenta-3458	TR-018	\N
PAG-129-3	RECIBO	0002	06732	2025-06-02	\N	CL-008	\N	RECEPTOR	EMITIDO	Pago parcial 3 de PED-129	8704.21	1782.79	10487	EUR	3.641362442473113	TRANSFERENCIA	Cuenta-3186	TR-010	\N
PAG-130-1	BOLETA	0002	84341	2026-07-03	2026-06-24	CL-003	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-130	517.88	106.07	623.95	EUR	3.654467436141044	DEPOSITO	Cuenta-4666	TR-010	\N
PAG-131-1	RECIBO	0001	37025	2026-06-30	\N	CL-022	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-131	20364.41	4171.02	24535.429999999997	PEN	\N	EFECTIVO	Cuenta-6242	TR-019	\N
PAG-134-1	RECIBO	0005	71713	2025-10-27	2026-04-02	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-134	23763.32	4867.19	28630.510000000002	USD	3.799037035008759	DEPOSITO	Cuenta-1729	TR-010	\N
PAG-135-1	BOLETA	0005	27973	2026-03-01	2026-06-04	CL-021	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-135	12590.65	2578.81	15169.46	USD	3.665707776593172	TRANSFERENCIA	Cuenta-4847	TR-013	\N
PAG-135-2	FACTURA	0005	85997	2025-09-11	2025-07-08	CL-021	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-135	14467.07	2963.14	17430.210000000003	USD	3.70552521220483	TRANSFERENCIA	Cuenta-6386	TR-008	\N
PAG-136-1	BOLETA	0001	81310	2026-06-28	2025-08-14	CL-009	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-136	8218.18	1683.24	9901.42	PEN	\N	TRANSFERENCIA	Cuenta-3658	TR-005	\N
PAG-136-2	RECIBO	0005	25451	2026-02-01	2026-05-20	CL-009	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-136	11436.8	2342.48	13779.279999999997	PEN	\N	EFECTIVO	Cuenta-1488	TR-011	\N
PAG-137-1	FACTURA	0005	17796	2026-01-29	\N	CL-020	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-137	10634.48	2178.15	12812.63	PEN	\N	DEPOSITO	Cuenta-6582	TR-004	\N
PAG-137-2	BOLETA	0002	40903	2026-03-02	\N	CL-020	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-137	13652.95	2796.39	16449.340000000004	PEN	\N	DEPOSITO	Cuenta-5807	TR-002	\N
PAG-138-1	RECIBO	0001	93430	2026-03-09	\N	CL-022	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-138	37174.87	7614.13	44789	PEN	\N	YAPE	Cuenta-9946	TR-010	\N
PAG-139-1	RECIBO	0005	32451	2025-07-12	\N	CL-022	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-139	737.12	150.98	888.1	PEN	\N	EFECTIVO	Cuenta-3758	TR-006	\N
PAG-140-1	RECIBO	0004	33424	2026-04-28	\N	CL-004	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-140	28839.55	5906.9	34746.45	PEN	\N	YAPE	Cuenta-9153	TR-001	\N
PAG-141-1	RECIBO	0002	94010	2025-07-27	\N	CL-024	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-141	19737.23	4042.57	23779.8	PEN	\N	TRANSFERENCIA	Cuenta-7772	TR-004	\N
PAG-142-1	RECIBO	0001	76872	2026-01-19	2025-12-26	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-142	19338.31	3960.86	23299.17	EUR	3.5909587069844826	TARJETA	Cuenta-8362	TR-007	\N
PAG-143-1	FACTURA	0003	90393	2026-06-30	2026-04-10	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-143	22597.7	4628.45	27226.15	EUR	3.6259178479789593	EFECTIVO	Cuenta-1023	TR-016	\N
PAG-144-1	FACTURA	0001	33615	2025-06-06	2026-04-27	CL-007	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-144	23142.39	4740.01	27882.4	USD	3.6227414543634895	EFECTIVO	Cuenta-8370	TR-007	\N
PAG-147-1	FACTURA	0005	22951	2026-05-17	\N	CL-025	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-147	23698.72	4853.96	28552.68	PEN	\N	DEPOSITO	Cuenta-2778	TR-003	\N
PAG-148-1	FACTURA	0005	23566	2026-03-03	2025-10-27	CL-023	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-148	15800.78	3236.3	19037.08	EUR	3.739682868405641	TARJETA	Cuenta-1831	TR-017	\N
PAG-148-2	FACTURA	0002	70649	2026-03-10	2025-08-12	CL-023	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-148	14199.84	2908.4	17108.239999999998	EUR	3.601733587365767	YAPE	Cuenta-2532	TR-009	\N
PAG-149-1	RECIBO	0001	94777	2025-06-16	2025-08-12	CL-027	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-149	1904.35	390.05	2294.4	EUR	3.5967489827385335	YAPE	Cuenta-2328	TR-003	\N
PAG-149-2	BOLETA	0001	57538	2026-07-07	2026-04-02	CL-027	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-149	1814.95	371.74	2186.69	EUR	3.6942643151541192	TRANSFERENCIA	Cuenta-1423	TR-005	\N
PAG-150-1	RECIBO	0001	00367	2026-05-05	\N	CL-004	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-150	19264.38	3945.72	23210.1	PEN	\N	EFECTIVO	Cuenta-5024	TR-013	\N
PAG-151-1	FACTURA	0005	83394	2026-02-25	\N	CL-019	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-151	12660.91	2593.2	15254.11	EUR	3.555429928285852	TRANSFERENCIA	Cuenta-1994	TR-009	\N
PAG-151-2	BOLETA	0005	16288	2026-03-12	\N	CL-019	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-151	20309.39	4159.76	24469.15	EUR	3.774570478191874	TRANSFERENCIA	Cuenta-5286	TR-009	\N
PAG-152-1	BOLETA	0003	05547	2025-09-04	2026-01-23	CL-016	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-152	27164.07	5563.72	32727.79	USD	3.7365977046543635	EFECTIVO	Cuenta-6569	TR-018	\N
PAG-153-1	RECIBO	0001	38192	2025-10-01	\N	CL-028	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-153	36821.94	7541.84	44363.78	EUR	3.561391962132944	TARJETA	Cuenta-4423	TR-012	\N
PAG-155-1	RECIBO	0005	01099	2025-06-06	2025-10-03	CL-029	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-155	2998.64	614.18	3612.82	USD	3.562611066148465	TRANSFERENCIA	Cuenta-1481	TR-019	\N
PAG-155-2	FACTURA	0005	16766	2026-04-02	2026-03-26	CL-029	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-155	1464.32	299.92	1764.24	USD	3.777297943859816	TARJETA	Cuenta-7181	TR-011	\N
PAG-155-3	BOLETA	0003	78129	2025-08-01	2026-07-07	CL-029	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-155	1398.74	286.49	1685.2299999999998	USD	3.7723810533035786	TRANSFERENCIA	Cuenta-4501	TR-013	\N
PAG-156-1	RECIBO	0002	09634	2025-10-01	2026-02-17	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-156	2800.54	573.61	3374.15	EUR	3.5825058989268346	EFECTIVO	Cuenta-7852	TR-003	\N
PAG-156-2	RECIBO	0003	17047	2026-02-22	2026-04-01	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-156	2022.51	414.25	2436.76	EUR	3.6221743790969274	TRANSFERENCIA	Cuenta-7010	TR-001	\N
PAG-156-3	BOLETA	0004	56187	2026-01-09	2025-07-24	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-156	1504.03	308.06	1812.0900000000001	EUR	3.655801776111915	TRANSFERENCIA	Cuenta-2908	TR-005	\N
PAG-157-1	RECIBO	0001	63621	2026-04-17	2026-03-06	CL-007	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-157	264.16	54.1	318.26	USD	3.627342067874339	YAPE	Cuenta-3336	TR-020	\N
PAG-157-2	BOLETA	0003	98260	2025-06-21	2025-08-29	CL-007	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-157	702.16	143.82	845.98	USD	3.5726300343215605	YAPE	Cuenta-1081	TR-017	\N
PAG-158-1	BOLETA	0001	79388	2025-06-25	\N	CL-008	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-158	2128.63	435.99	2564.62	EUR	3.6522198417072955	YAPE	Cuenta-2062	TR-010	\N
PAG-159-1	BOLETA	0002	56345	2025-12-24	\N	CL-001	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-159	10824.63	2217.09	13041.72	EUR	3.6691745412942365	TRANSFERENCIA	Cuenta-7681	TR-020	\N
PAG-159-2	FACTURA	0004	83918	2025-07-31	\N	CL-001	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-159	20060.81	4108.84	24169.65	EUR	3.6371544489945284	DEPOSITO	Cuenta-1500	TR-015	\N
PAG-159-3	RECIBO	0002	68157	2026-04-07	\N	CL-001	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-159	13597.76	2785.08	16382.839999999997	EUR	3.5661192044446874	YAPE	Cuenta-6927	TR-008	\N
PAG-160-1	FACTURA	0005	63168	2026-01-05	\N	CL-018	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-160	8368.76	1714.08	10082.84	PEN	\N	TRANSFERENCIA	Cuenta-3387	TR-007	\N
PAG-160-2	BOLETA	0001	33022	2025-09-07	\N	CL-018	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-160	6329.15	1296.33	7625.48	PEN	\N	EFECTIVO	Cuenta-7531	TR-018	\N
PAG-161-1	RECIBO	0005	09590	2026-06-13	\N	CL-025	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-161	3996.55	818.57	4815.12	PEN	\N	EFECTIVO	Cuenta-1890	TR-015	\N
PAG-161-2	RECIBO	0002	76345	2026-01-13	\N	CL-025	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-161	8825.27	1807.59	10632.859999999997	PEN	\N	DEPOSITO	Cuenta-3353	TR-002	\N
PAG-163-1	FACTURA	0001	49786	2025-07-28	2025-10-21	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-163	7316.42	1498.54	8814.96	USD	3.725101303507163	TARJETA	Cuenta-9409	TR-011	\N
PAG-163-2	BOLETA	0005	75162	2025-11-24	2026-01-09	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-163	24296.48	4976.39	29272.870000000003	USD	3.5363792639755918	TARJETA	Cuenta-8331	TR-003	\N
PAG-164-1	FACTURA	0001	01837	2025-08-22	2026-05-24	CL-009	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-164	1015.08	207.91	1222.99	PEN	\N	TRANSFERENCIA	Cuenta-9053	TR-019	\N
PAG-164-2	FACTURA	0002	34223	2026-02-21	2026-01-31	CL-009	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-164	2770.75	567.5	3338.25	PEN	\N	TARJETA	Cuenta-9947	TR-011	\N
PAG-165-1	FACTURA	0004	65073	2025-09-29	2026-01-24	CL-022	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-165	4366.14	894.27	5260.41	PEN	\N	YAPE	Cuenta-3400	TR-001	\N
PAG-166-1	FACTURA	0005	77416	2026-03-01	2026-06-15	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-166	6450.49	1321.18	7771.67	EUR	3.5805552443159057	DEPOSITO	Cuenta-9877	TR-010	\N
PAG-166-2	FACTURA	0001	43370	2025-06-18	2026-05-06	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-166	3719.6	761.84	4481.44	EUR	3.707537980518423	TARJETA	Cuenta-9884	TR-014	\N
PAG-166-3	RECIBO	0003	66501	2025-10-28	2026-05-28	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-166	2679.87	548.89	3228.7599999999993	EUR	3.5389964520144552	YAPE	Cuenta-6533	TR-020	\N
PAG-167-1	FACTURA	0005	08321	2026-06-04	2026-05-18	CL-021	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-167	2331.97	477.63	2809.6	USD	3.6991076595485746	DEPOSITO	Cuenta-9108	TR-020	\N
PAG-168-1	FACTURA	0002	36648	2026-03-05	2025-09-29	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-168	26763.55	5481.69	32245.239999999998	EUR	3.733513724237247	EFECTIVO	Cuenta-7136	TR-009	\N
PAG-169-1	FACTURA	0005	99812	2025-11-20	2026-07-05	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-169	17318.65	3547.19	20865.84	EUR	3.796814342436554	DEPOSITO	Cuenta-3914	TR-011	\N
PAG-169-2	RECIBO	0002	52908	2026-03-29	2025-10-22	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-169	13258.12	2715.52	15973.639999999996	EUR	3.76050028956219	TARJETA	Cuenta-6625	TR-017	\N
PAG-170-1	BOLETA	0002	51712	2025-11-05	2025-08-15	CL-021	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-170	13516.28	2768.39	16284.67	USD	3.5975737958259506	DEPOSITO	Cuenta-2761	TR-011	\N
PAG-171-1	RECIBO	0005	68646	2026-01-29	2026-04-14	CL-024	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-171	2419.78	495.62	2915.4	PEN	\N	TRANSFERENCIA	Cuenta-3156	TR-016	\N
PAG-171-2	BOLETA	0002	30804	2026-02-19	2026-03-27	CL-024	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-171	1619.67	331.74	1951.4100000000003	PEN	\N	YAPE	Cuenta-6706	TR-013	\N
PAG-172-1	BOLETA	0002	76852	2026-04-28	\N	CL-018	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-172	6195.16	1268.89	7464.05	PEN	\N	TARJETA	Cuenta-2191	TR-008	\N
PAG-172-2	FACTURA	0002	00731	2025-11-13	\N	CL-018	\N	RECEPTOR	PARCIAL	Pago parcial 2 de PED-172	11607.67	2377.48	13985.15	PEN	\N	EFECTIVO	Cuenta-8872	TR-002	\N
PAG-172-3	RECIBO	0004	72817	2026-06-13	\N	CL-018	\N	RECEPTOR	CONCILIADO	Pago parcial 3 de PED-172	10726.6	2197.01	12923.609999999999	PEN	\N	TARJETA	Cuenta-2644	TR-010	\N
PAG-173-1	BOLETA	0001	11777	2026-02-22	2025-11-03	CL-017	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-173	32539.44	6664.71	39204.15	PEN	\N	DEPOSITO	Cuenta-5299	TR-016	\N
PAG-175-1	BOLETA	0002	13214	2026-06-11	2026-02-04	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-175	6043.97	1237.92	7281.89	EUR	3.739820888624239	YAPE	Cuenta-2234	TR-010	\N
PAG-175-2	FACTURA	0002	42612	2026-05-01	2026-01-03	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-175	6352.49	1301.11	7653.6	EUR	3.710741075048189	TARJETA	Cuenta-9850	TR-007	\N
PAG-175-3	BOLETA	0003	54772	2025-08-02	2026-03-08	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-175	8762.99	1794.83	10557.820000000002	EUR	3.7174358188612904	DEPOSITO	Cuenta-9078	TR-008	\N
PAG-176-1	RECIBO	0002	17127	2025-08-16	2025-07-15	CL-001	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-176	5898.09	1208.04	7106.13	EUR	3.7436962299240095	TRANSFERENCIA	Cuenta-3207	TR-012	\N
PAG-176-2	RECIBO	0002	22711	2025-06-20	2025-07-23	CL-001	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-176	8034.69	1645.66	9680.349999999999	EUR	3.5795934701584207	YAPE	Cuenta-9010	TR-020	\N
PAG-177-1	FACTURA	0005	12265	2025-06-12	\N	CL-017	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-177	8703.59	1782.66	10486.25	PEN	\N	TARJETA	Cuenta-3743	TR-019	\N
PAG-178-1	FACTURA	0004	53755	2026-01-25	\N	CL-027	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-178	484.55	99.25	583.8	EUR	3.72579795642238	TARJETA	Cuenta-1876	TR-004	\N
PAG-178-2	FACTURA	0004	52783	2025-07-24	\N	CL-027	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-178	1483.38	303.83	1787.2100000000003	EUR	3.5388507446198583	TARJETA	Cuenta-1685	TR-004	\N
PAG-179-1	FACTURA	0002	36969	2025-08-30	\N	CL-024	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-179	2122.26	434.68	2556.94	PEN	\N	TRANSFERENCIA	Cuenta-2476	TR-010	\N
PAG-179-2	BOLETA	0005	18431	2025-11-20	\N	CL-024	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-179	4497.69	921.21	5418.9	PEN	\N	TRANSFERENCIA	Cuenta-6351	TR-005	\N
PAG-180-1	BOLETA	0005	42814	2026-03-04	2026-01-04	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-180	2264.51	463.81	2728.32	EUR	3.6162106245166328	TARJETA	Cuenta-4473	TR-001	\N
PAG-181-1	FACTURA	0001	29077	2026-05-26	2026-06-29	CL-025	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-181	17878.32	3661.83	21540.15	PEN	\N	EFECTIVO	Cuenta-1530	TR-008	\N
PAG-182-1	FACTURA	0004	67670	2025-06-22	2026-04-05	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-182	4202.52	860.76	5063.28	USD	3.5039387043942183	TRANSFERENCIA	Cuenta-7000	TR-015	\N
PAG-182-2	RECIBO	0001	94345	2025-07-26	2025-12-23	CL-014	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-182	13605.37	2786.64	16392.010000000002	USD	3.711291131513124	DEPOSITO	Cuenta-2383	TR-007	\N
PAG-183-1	RECIBO	0002	79556	2025-12-24	2025-09-19	CL-004	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-183	5783.17	1184.51	6967.68	PEN	\N	DEPOSITO	Cuenta-5165	TR-014	\N
PAG-183-2	FACTURA	0001	46300	2026-03-27	2025-08-02	CL-004	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-183	11557.42	2367.18	13924.600000000002	PEN	\N	YAPE	Cuenta-4941	TR-005	\N
PAG-184-1	BOLETA	0001	54340	2025-12-13	2026-05-05	CL-011	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-184	25200.08	5161.46	30361.54	PEN	\N	YAPE	Cuenta-5794	TR-004	\N
PAG-185-1	BOLETA	0001	67577	2026-01-22	2026-04-03	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-185	5680.63	1163.5	6844.129999999999	EUR	3.753275264437932	TRANSFERENCIA	Cuenta-2458	TR-014	\N
PAG-186-1	FACTURA	0004	46669	2026-02-23	2026-03-20	CL-022	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-186	19326.93	3958.53	23285.46	PEN	\N	TARJETA	Cuenta-8214	TR-017	\N
PAG-187-1	BOLETA	0002	93505	2025-07-31	2025-11-10	CL-018	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-187	19565.87	4007.47	23573.339999999997	PEN	\N	TRANSFERENCIA	Cuenta-7938	TR-004	\N
PAG-188-1	FACTURA	0004	18657	2025-08-21	\N	CL-029	\N	RECEPTOR	PARCIAL	Pago parcial 1 de PED-188	31845.7	6522.61	38368.31	USD	3.7943678861858343	EFECTIVO	Cuenta-4983	TR-014	\N
PAG-189-1	FACTURA	0003	86663	2026-06-22	\N	CL-001	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-189	3143.28	643.81	3787.09	EUR	3.7961407339565976	TARJETA	Cuenta-4351	TR-014	\N
PAG-189-2	BOLETA	0004	00056	2025-11-22	\N	CL-001	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-189	3109.82	636.95	3746.7700000000004	EUR	3.5559741101734623	TARJETA	Cuenta-1717	TR-009	\N
PAG-190-1	FACTURA	0005	70916	2026-06-09	2025-07-02	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-190	2307.68	472.66	2780.34	EUR	3.759889625908519	DEPOSITO	Cuenta-3383	TR-004	\N
PAG-190-2	BOLETA	0003	54225	2026-02-20	2025-08-23	CL-013	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-190	3204.54	656.35	3860.8900000000003	EUR	3.7361830597217547	EFECTIVO	Cuenta-4026	TR-013	\N
PAG-191-1	RECIBO	0005	98659	2026-06-30	2026-04-11	CL-018	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-191	6823.99	1397.68	8221.67	PEN	\N	DEPOSITO	Cuenta-4393	TR-014	\N
PAG-191-2	BOLETA	0002	13109	2026-02-19	2026-04-23	CL-018	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-191	23539.02	4821.24	28360.260000000002	PEN	\N	EFECTIVO	Cuenta-6368	TR-012	\N
PAG-192-1	FACTURA	0003	41255	2026-01-03	\N	CL-001	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-192	16367.48	3352.37	19719.85	EUR	3.7595535137448923	DEPOSITO	Cuenta-8259	TR-011	\N
PAG-193-1	BOLETA	0002	41420	2026-04-10	2025-08-04	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-193	9666.55	1979.89	11646.44	EUR	3.6170430541658747	TRANSFERENCIA	Cuenta-2295	TR-006	\N
PAG-193-2	FACTURA	0003	65977	2025-10-07	2026-03-31	CL-026	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-193	15146.24	3102.24	18248.479999999996	EUR	3.739064584338075	DEPOSITO	Cuenta-1982	TR-001	\N
PAG-194-1	BOLETA	0003	67379	2025-08-29	2025-12-06	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-194	4689.85	960.57	5650.42	EUR	3.5383750106172394	YAPE	Cuenta-4810	TR-017	\N
PAG-194-2	BOLETA	0001	04121	2026-05-13	2026-02-05	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 2 de PED-194	1943.06	397.98	2341.04	EUR	3.5763394042227485	EFECTIVO	Cuenta-5672	TR-015	\N
PAG-194-3	FACTURA	0001	14602	2025-08-11	2025-10-08	CL-005	\N	RECEPTOR	PAGADO	Pago parcial 3 de PED-194	3692.08	756.21	4448.29	EUR	3.5462491488486263	DEPOSITO	Cuenta-5677	TR-018	\N
PAG-196-1	BOLETA	0003	33344	2026-05-10	\N	CL-029	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-196	10324.99	2114.76	12439.75	USD	3.78665345167994	EFECTIVO	Cuenta-5290	TR-014	\N
PAG-196-2	RECIBO	0003	90235	2025-07-04	\N	CL-029	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-196	20210.02	4139.4	24349.42	USD	3.642533431059347	YAPE	Cuenta-4562	TR-015	\N
PAG-197-1	FACTURA	0005	13528	2025-08-17	\N	CL-005	\N	RECEPTOR	EMITIDO	Pago parcial 1 de PED-197	7901.15	1618.31	9519.46	EUR	3.7927357735769367	YAPE	Cuenta-9191	TR-001	\N
PAG-197-2	FACTURA	0002	67775	2026-02-19	\N	CL-005	\N	RECEPTOR	CONCILIADO	Pago parcial 2 de PED-197	21904	4486.36	26390.36	EUR	3.7772461281330347	YAPE	Cuenta-4474	TR-006	\N
PAG-198-1	RECIBO	0003	88642	2026-07-10	2025-08-20	CL-003	\N	RECEPTOR	PAGADO	Pago parcial 1 de PED-198	13420.18	2748.71	16168.89	EUR	3.510460762687735	TARJETA	Cuenta-1276	TR-015	\N
PAG-199-1	BOLETA	0001	68524	2026-04-11	\N	CL-011	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-199	9154.67	1875.05	11029.72	PEN	\N	TRANSFERENCIA	Cuenta-7017	TR-018	\N
PAG-199-2	BOLETA	0005	18459	2025-12-11	\N	CL-011	\N	RECEPTOR	EMITIDO	Pago parcial 2 de PED-199	4346	890.15	5236.15	PEN	\N	YAPE	Cuenta-7639	TR-006	\N
PAG-199-3	FACTURA	0005	30682	2026-03-04	\N	CL-011	\N	RECEPTOR	PARCIAL	Pago parcial 3 de PED-199	7467.78	1529.54	8997.32	PEN	\N	DEPOSITO	Cuenta-9520	TR-019	\N
PAG-200-1	BOLETA	0004	82715	2026-02-23	\N	CL-022	\N	RECEPTOR	CONCILIADO	Pago parcial 1 de PED-200	21910.56	4487.7	26398.260000000002	PEN	\N	YAPE	Cuenta-4060	TR-013	\N
PGP-001	FACTURA	P0005	48306	2025-11-23	2025-09-10	\N	PR-013	RECEPTOR	PAGADO	Compra COM-036	36076.06	7389.07	43465.13	PEN	\N	TRANSFERENCIA	Cuenta-8552	TR-012	2025-11-23
PGP-002	FACTURA	P0001	60368	2025-07-01	2026-03-07	\N	PR-010	RECEPTOR	PAGADO	Compra COM-033	15891.15	3254.81	19145.96	USD	3.64	TRANSFERENCIA	Cuenta-3260	TR-016	2025-07-01
PGP-003	FACTURA	P0001	12658	2026-03-27	2026-04-04	\N	PR-008	RECEPTOR	PAGADO	Compra COM-025	26639.3	5456.24	32095.54	USD	3.7	YAPE	Cuenta-3370	TR-009	2026-03-27
PGP-004	FACTURA	P0004	18058	2025-08-27	2026-02-09	\N	PR-010	RECEPTOR	PAGADO	Compra COM-039	30771.96	6302.69	37074.65	EUR	\N	EFECTIVO	Cuenta-3900	TR-006	2025-08-27
PGP-005	FACTURA	P0003	67139	2025-08-27	2026-04-27	\N	PR-010	RECEPTOR	PAGADO	Compra COM-039	39371.99	8064.14	47436.13	EUR	\N	TRANSFERENCIA	Cuenta-8360	TR-002	2025-08-27
PGP-006	FACTURA	P0003	17288	2026-03-30	2025-08-23	\N	PR-004	RECEPTOR	PAGADO	Compra COM-047	31468.21	6445.3	37913.51	PEN	\N	YAPE	Cuenta-6678	TR-010	2026-03-30
PGP-007	FACTURA	P0001	41807	2025-06-17	2026-02-08	\N	PR-003	RECEPTOR	PAGADO	Compra COM-032	35278.94	7225.81	42504.75	EUR	\N	YAPE	Cuenta-3071	TR-001	2025-06-17
PGP-008	FACTURA	P0003	65136	2026-01-09	2025-07-01	\N	PR-004	RECEPTOR	PAGADO	Compra COM-010	8868.37	1816.41	10684.78	USD	3.71	TRANSFERENCIA	Cuenta-1815	TR-003	2026-01-09
PGP-009	FACTURA	P0003	53741	2026-02-19	2025-11-18	\N	PR-008	RECEPTOR	PAGADO	Compra COM-015	38711.47	7928.86	46640.33	PEN	\N	TRANSFERENCIA	Cuenta-8526	TR-006	2026-02-19
PGP-010	FACTURA	P0004	23282	2025-12-04	2026-03-15	\N	PR-011	RECEPTOR	PAGADO	Compra COM-009	14549.97	2980.11	17530.08	USD	3.55	YAPE	Cuenta-6375	TR-009	2025-12-04
PGP-011	FACTURA	P0005	85453	2025-10-20	2026-03-22	\N	PR-004	RECEPTOR	PAGADO	Compra COM-004	7472.63	1530.54	9003.17	PEN	\N	TARJETA	Cuenta-3636	TR-009	2025-10-20
PGP-012	FACTURA	P0004	09502	2025-09-29	2026-01-16	\N	PR-002	RECEPTOR	PAGADO	Compra COM-016	7514.84	1539.19	9054.03	EUR	\N	YAPE	Cuenta-7113	TR-001	2025-09-29
PGP-013	FACTURA	P0003	73723	2025-07-28	2026-05-25	\N	PR-004	RECEPTOR	PAGADO	Compra COM-005	6350.57	1300.72	7651.29	PEN	\N	TRANSFERENCIA	Cuenta-2498	TR-004	2025-07-28
PGP-014	FACTURA	P0005	23331	2025-09-21	2026-02-23	\N	PR-015	RECEPTOR	PAGADO	Compra COM-024	40555.97	8306.64	48862.61	PEN	\N	TRANSFERENCIA	Cuenta-2411	TR-011	2025-09-21
PGP-015	FACTURA	P0001	97501	2025-12-16	2026-01-02	\N	PR-003	RECEPTOR	PAGADO	Compra COM-028	7170.53	1468.66	8639.19	USD	3.57	DEPOSITO	Cuenta-1872	TR-019	2025-12-16
PGP-016	FACTURA	P0004	09291	2026-03-03	2026-02-06	\N	PR-001	RECEPTOR	PAGADO	Compra COM-013	5787.81	1185.45	6973.26	PEN	\N	YAPE	Cuenta-6143	TR-001	2026-03-03
PGP-017	FACTURA	P0001	66084	2025-09-12	2026-04-20	\N	PR-005	RECEPTOR	PAGADO	Compra COM-031	13727.5	2811.66	16539.16	USD	3.74	YAPE	Cuenta-6361	TR-010	2025-09-12
PGP-018	FACTURA	P0005	68407	2025-09-19	2026-02-25	\N	PR-014	RECEPTOR	PAGADO	Compra COM-042	9410.72	1927.5	11338.22	EUR	\N	DEPOSITO	Cuenta-4495	TR-014	2025-09-19
PGP-019	FACTURA	P0003	61895	2025-12-04	2025-08-29	\N	PR-011	RECEPTOR	PAGADO	Compra COM-009	26379.9	5403.11	31783.01	USD	3.62	TRANSFERENCIA	Cuenta-9432	TR-005	2025-12-04
PGP-020	FACTURA	P0005	10833	2026-03-03	2025-10-18	\N	PR-001	RECEPTOR	PAGADO	Compra COM-013	34208.29	7006.52	41214.81	PEN	\N	TRANSFERENCIA	Cuenta-1581	TR-009	2026-03-03
PGP-021	FACTURA	P0005	87031	2026-04-17	2026-05-09	\N	PR-013	RECEPTOR	PAGADO	Compra COM-003	9891.78	2026.03	11917.81	EUR	\N	DEPOSITO	Cuenta-4633	TR-006	2026-04-17
PGP-022	FACTURA	P0002	95470	2026-04-20	2026-01-01	\N	PR-004	RECEPTOR	PAGADO	Compra COM-030	37481.21	7676.87	45158.08	USD	3.63	YAPE	Cuenta-4964	TR-011	2026-04-20
PGP-023	FACTURA	P0004	35784	2026-04-09	2026-04-06	\N	PR-004	RECEPTOR	PAGADO	Compra COM-027	23943.25	4904.04	28847.29	USD	3.63	DEPOSITO	Cuenta-8336	TR-007	2026-04-09
PGP-024	FACTURA	P0003	39266	2025-11-23	2026-04-04	\N	PR-013	RECEPTOR	PAGADO	Compra COM-036	12330.75	2525.57	14856.32	PEN	\N	YAPE	Cuenta-4198	TR-018	2025-11-23
PGP-025	FACTURA	P0002	50152	2025-07-24	2026-05-19	\N	PR-001	RECEPTOR	PAGADO	Compra COM-012	16024.3	3282.08	19306.38	EUR	\N	EFECTIVO	Cuenta-7650	TR-005	2025-07-24
PGP-026	FACTURA	P0001	58395	2025-10-20	2026-02-13	\N	PR-004	RECEPTOR	PAGADO	Compra COM-004	16507.18	3380.99	19888.17	PEN	\N	EFECTIVO	Cuenta-1821	TR-013	2025-10-20
PGP-027	FACTURA	P0003	10494	2026-01-21	2026-01-03	\N	PR-003	RECEPTOR	PAGADO	Compra COM-029	27302.32	5592.04	32894.36	EUR	\N	DEPOSITO	Cuenta-3612	TR-007	2026-01-21
PGP-028	FACTURA	P0001	77866	2025-07-24	2025-07-18	\N	PR-001	RECEPTOR	PAGADO	Compra COM-012	31385.11	6428.28	37813.39	EUR	\N	YAPE	Cuenta-6460	TR-011	2025-07-24
PGP-029	FACTURA	P0003	95764	2026-04-17	2025-07-15	\N	PR-013	RECEPTOR	PAGADO	Compra COM-003	22577.91	4624.39	27202.3	EUR	\N	YAPE	Cuenta-2666	TR-008	2026-04-17
PGP-030	FACTURA	P0004	66521	2026-01-29	2026-01-15	\N	PR-011	RECEPTOR	PAGADO	Compra COM-006	41379.78	8475.38	49855.16	USD	3.53	TRANSFERENCIA	Cuenta-3331	TR-011	2026-01-29
PGP-031	FACTURA	P0004	07076	2026-01-09	2026-06-17	\N	PR-006	RECEPTOR	PAGADO	Compra COM-046	39349.74	8059.59	47409.33	EUR	\N	TARJETA	Cuenta-3755	TR-001	2026-01-09
PGP-032	FACTURA	P0002	41305	2026-01-09	2025-11-15	\N	PR-006	RECEPTOR	PAGADO	Compra COM-046	27343.69	5600.52	32944.21	EUR	\N	TRANSFERENCIA	Cuenta-3902	TR-001	2026-01-09
PGP-033	FACTURA	P0004	41124	2026-01-23	2026-04-16	\N	PR-008	RECEPTOR	PAGADO	Compra COM-043	9200.96	1884.53	11085.49	USD	3.61	TRANSFERENCIA	Cuenta-1173	TR-006	2026-01-23
PGP-034	FACTURA	P0001	10347	2025-06-23	2025-12-11	\N	PR-007	RECEPTOR	PAGADO	Compra COM-049	34495.23	7065.29	41560.52	PEN	\N	TRANSFERENCIA	Cuenta-6525	TR-007	2025-06-23
PGP-035	FACTURA	P0005	34031	2025-09-11	2026-02-11	\N	PR-014	RECEPTOR	PAGADO	Compra COM-023	40252.97	8244.59	48497.56	USD	3.69	YAPE	Cuenta-6567	TR-002	2025-09-11
PGP-036	FACTURA	P0004	13094	2026-05-13	2026-02-12	\N	PR-012	RECEPTOR	PAGADO	Compra COM-019	5786.89	1185.27	6972.16	USD	3.71	TARJETA	Cuenta-8597	TR-020	2026-05-13
PGP-037	FACTURA	P0005	88352	2025-10-20	2026-01-04	\N	PR-004	RECEPTOR	PAGADO	Compra COM-004	38913.52	7970.24	46883.76	PEN	\N	TRANSFERENCIA	Cuenta-4778	TR-003	2025-10-20
PGP-038	FACTURA	P0003	88807	2025-12-03	2026-05-15	\N	PR-010	RECEPTOR	PAGADO	Compra COM-001	40848.88	8366.64	49215.52	EUR	\N	TARJETA	Cuenta-5981	TR-001	2025-12-03
PGP-039	FACTURA	P0001	00394	2025-10-05	2025-11-20	\N	PR-012	RECEPTOR	PAGADO	Compra COM-045	37662.75	7714.06	45376.81	PEN	\N	EFECTIVO	Cuenta-3065	TR-002	2025-10-05
PGP-040	FACTURA	P0005	91584	2025-12-16	2025-11-23	\N	PR-003	RECEPTOR	PAGADO	Compra COM-028	5853.43	1198.89	7052.32	USD	3.52	YAPE	Cuenta-5913	TR-020	2025-12-16
\.


--
-- Data for Name: despachos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.despachos (codigo_despacho, codigo_pedido, tipo_documento_comercial, numero_documento_comercial, guia_documento_despacho, transportista_agente, fecha_despacho, fecha_entrega, destino, pais_destino, conformidad_entrega, responsable_cierre) FROM stdin;
DES-001	PED-001	PROFORMA	PRO-0977-1606	GUI-5810	Reparto local	2025-09-26 00:00:00	2025-10-04 00:00:00	São Paulo	BR	SI	TR-014
DES-004	PED-004	OTRO	OTR-0082-9216	GUI-5231	Olmoc Trans	2025-11-10 00:00:00	2025-11-15 00:00:00	Berlín	DE	PENDIENTE	TR-015
DES-005	PED-005	COTIZACION	COT-0705-6318	GUI-4522	DHL Express	2025-10-13 00:00:00	2025-10-15 00:00:00	Miami	US	SI	TR-005
DES-006	PED-006	PROFORMA	PRO-0834-9775	GUI-8744	Reparto local	2025-11-26 00:00:00	2025-12-04 00:00:00	Tokio	JP	PENDIENTE	TR-005
DES-007	PED-007	OTRO	OTR-0199-4916	GUI-3203	Olmoc Trans	2026-02-04 00:00:00	2026-02-13 00:00:00	Milán	IT	SI	TR-020
DES-008	PED-008	FACTURA	FAC-0171-3169	GUI-5542	Olmoc Trans	2026-03-05 00:00:00	2026-03-13 00:00:00	Milán	IT	PENDIENTE	TR-014
DES-009	PED-009	COTIZACION	COT-0680-8070	GUI-4253	FedEx	2025-08-01 00:00:00	2025-08-07 00:00:00	Roma	IT	PENDIENTE	TR-010
DES-011	PED-011	PROFORMA	PRO-0977-1509	GUI-4534	DHL Express	2025-07-16 00:00:00	2025-07-26 00:00:00	Berlín	DE	SI	TR-003
DES-012	PED-012	COTIZACION	COT-0480-5903	GUI-7106	Olmoc Trans	2026-01-28 00:00:00	2026-02-05 00:00:00	Iquito	PE	PENDIENTE	TR-001
DES-013	PED-013	PROFORMA	PRO-0118-1200	GUI-100	DHL Express	2026-05-20 00:00:00	2026-05-29 00:00:00	Cajamarca	PE	PENDIENTE	TR-004
DES-020	PED-020	FACTURA	FAC-0355-1259	GUI-6919	Reparto local	2026-03-04 00:00:00	2026-03-07 00:00:00	São Paulo	BR	PENDIENTE	TR-009
DES-021	PED-021	PROFORMA	PRO-0833-1031	GUI-1355	Transportes Qhapaq	2026-03-28 00:00:00	2026-03-31 00:00:00	Milán	IT	PENDIENTE	TR-010
DES-022	PED-022	PROFORMA	PRO-0313-9159	GUI-3553	Transportes Qhapaq	2026-06-06 00:00:00	2026-06-07 00:00:00	New York	US	PENDIENTE	TR-008
DES-023	PED-023	FACTURA	FAC-0350-7211	GUI-7104	Transportes Qhapaq	2026-03-17 00:00:00	2026-03-22 00:00:00	Lima	GB	PENDIENTE	TR-018
DES-024	PED-024	FACTURA	FAC-0128-5128	GUI-9413	FedEx	2025-07-24 00:00:00	2025-08-01 00:00:00	Lyon	FR	PENDIENTE	TR-015
DES-030	PED-030	OTRO	OTR-0717-2305	GUI-3105	Reparto local	2026-01-16 00:00:00	2026-01-17 00:00:00	Lima	AU	PENDIENTE	TR-019
DES-031	PED-031	PROFORMA	PRO-0566-8434	GUI-2866	Transportes Qhapaq	2025-08-24 00:00:00	2025-08-25 00:00:00	Lima	AU	SI	TR-016
DES-032	PED-032	PROFORMA	PRO-0601-6263	GUI-3707	DHL Express	2026-07-07 00:00:00	2026-07-10 00:00:00	Lyon	FR	SI	TR-016
DES-034	PED-034	COTIZACION	COT-0268-5303	GUI-6837	Olmoc Trans	2025-09-17 00:00:00	2025-09-24 00:00:00	Roma	IT	PENDIENTE	TR-009
DES-036	PED-036	OTRO	OTR-0386-4871	GUI-7137	Transportes Qhapaq	2026-01-05 00:00:00	2026-01-14 00:00:00	Trujillo	PE	SI	TR-009
DES-045	PED-045	PROFORMA	PRO-0318-973	GUI-6314	FedEx	2025-09-15 00:00:00	2025-09-18 00:00:00	Cusco	PE	PENDIENTE	TR-019
DES-047	PED-047	FACTURA	FAC-0331-1813	GUI-5979	Transportes Qhapaq	2025-12-13 00:00:00	2025-12-21 00:00:00	Miami	US	PENDIENTE	TR-011
DES-051	PED-051	COTIZACION	COT-0115-3030	GUI-7047	Reparto local	2026-02-01 00:00:00	2026-02-04 00:00:00	Roma	IT	PENDIENTE	TR-001
DES-055	PED-055	PROFORMA	PRO-0284-8317	GUI-849	Reparto local	2026-05-03 00:00:00	2026-05-08 00:00:00	New York	US	SI	TR-009
DES-057	PED-057	COTIZACION	COT-0515-8875	GUI-8824	Olmoc Trans	2025-12-27 00:00:00	2026-01-04 00:00:00	Tokio	JP	PENDIENTE	TR-015
DES-058	PED-058	OTRO	OTR-0701-1590	GUI-6166	Transportes Qhapaq	2026-01-12 00:00:00	2026-01-15 00:00:00	Santiago	CL	PENDIENTE	TR-015
DES-059	PED-059	FACTURA	FAC-0450-7977	GUI-1079	FedEx	2026-01-20 00:00:00	2026-01-26 00:00:00	Roma	IT	PENDIENTE	TR-013
DES-060	PED-060	OTRO	OTR-0690-4931	GUI-2630	DHL Express	2025-12-07 00:00:00	2025-12-14 00:00:00	Lima	AU	PENDIENTE	TR-009
DES-061	PED-061	PROFORMA	PRO-0373-638	GUI-6628	Transportes Qhapaq	2026-02-11 00:00:00	2026-02-16 00:00:00	New York	US	SI	TR-018
DES-062	PED-062	FACTURA	FAC-0738-7352	GUI-3291	Reparto local	2026-06-30 00:00:00	2026-07-05 00:00:00	Roma	IT	PENDIENTE	TR-014
DES-064	PED-064	OTRO	OTR-0006-6720	GUI-1006	Olmoc Trans	2025-09-16 00:00:00	2025-09-24 00:00:00	Lima	GB	SI	TR-009
DES-065	PED-065	FACTURA	FAC-0104-1019	GUI-5714	FedEx	2026-04-01 00:00:00	2026-04-06 00:00:00	Berlín	DE	PENDIENTE	TR-004
DES-068	PED-068	PROFORMA	PRO-0599-5451	GUI-8822	Olmoc Trans	2025-06-27 00:00:00	2025-07-07 00:00:00	São Paulo	BR	PENDIENTE	TR-005
DES-070	PED-070	PROFORMA	PRO-0182-9350	GUI-251	DHL Express	2025-10-18 00:00:00	2025-10-26 00:00:00	Miami	US	SI	TR-002
DES-072	PED-072	OTRO	OTR-0685-9779	GUI-8618	Reparto local	2025-11-22 00:00:00	2025-11-28 00:00:00	Lyon	FR	SI	TR-014
DES-075	PED-075	FACTURA	FAC-0232-4625	GUI-2400	Olmoc Trans	2026-06-20 00:00:00	2026-06-24 00:00:00	Santiago	CL	SI	TR-015
DES-081	PED-081	PROFORMA	PRO-0423-3148	GUI-8596	Reparto local	2025-09-05 00:00:00	2025-09-10 00:00:00	Roma	IT	PENDIENTE	TR-012
DES-082	PED-082	PROFORMA	PRO-0406-3625	GUI-7507	FedEx	2025-10-31 00:00:00	2025-11-04 00:00:00	Roma	IT	PENDIENTE	TR-019
DES-083	PED-083	OTRO	OTR-0093-3123	GUI-4368	Olmoc Trans	2026-01-07 00:00:00	2026-01-13 00:00:00	Berlín	DE	SI	TR-003
DES-084	PED-084	PROFORMA	PRO-0520-2538	GUI-7392	Transportes Qhapaq	2026-03-24 00:00:00	2026-03-29 00:00:00	París	FR	PENDIENTE	TR-010
DES-085	PED-085	FACTURA	FAC-0680-5351	GUI-8739	Reparto local	2025-12-28 00:00:00	2026-01-02 00:00:00	São Paulo	BR	SI	TR-011
DES-087	PED-087	OTRO	OTR-0757-8429	GUI-8684	DHL Express	2026-03-11 00:00:00	2026-03-15 00:00:00	New York	US	SI	TR-004
DES-088	PED-088	COTIZACION	COT-0420-267	GUI-6913	Olmoc Trans	2025-09-12 00:00:00	2025-09-16 00:00:00	Lima	GB	SI	TR-016
DES-089	PED-089	FACTURA	FAC-0481-7944	GUI-1891	Transportes Qhapaq	2025-10-30 00:00:00	2025-11-06 00:00:00	París	FR	SI	TR-006
DES-092	PED-092	COTIZACION	COT-0214-6748	GUI-6999	Olmoc Trans	2026-02-20 00:00:00	2026-02-28 00:00:00	Santiago	CL	PENDIENTE	TR-013
DES-093	PED-093	PROFORMA	PRO-0676-6396	GUI-8578	Olmoc Trans	2025-12-23 00:00:00	2025-12-24 00:00:00	Miami	US	SI	TR-007
DES-094	PED-094	FACTURA	FAC-0321-5944	GUI-3426	DHL Express	2025-10-18 00:00:00	2025-10-20 00:00:00	Lima	GB	PENDIENTE	TR-012
DES-098	PED-098	OTRO	OTR-0647-5521	GUI-1833	Reparto local	2026-07-02 00:00:00	2026-07-05 00:00:00	París	FR	PENDIENTE	TR-007
DES-099	PED-099	PROFORMA	PRO-0544-214	GUI-4223	FedEx	2026-06-02 00:00:00	2026-06-03 00:00:00	São Paulo	BR	PENDIENTE	TR-003
DES-101	PED-101	PROFORMA	PRO-0608-3113	GUI-3655	Transportes Qhapaq	2026-04-14 00:00:00	2026-04-22 00:00:00	Miami	US	SI	TR-005
DES-102	PED-102	OTRO	OTR-0823-3645	GUI-6921	Olmoc Trans	2026-01-23 00:00:00	2026-01-26 00:00:00	Tokio	JP	PENDIENTE	TR-011
DES-107	PED-107	PROFORMA	PRO-0777-3911	GUI-2600	DHL Express	2026-06-06 00:00:00	2026-06-13 00:00:00	Lyon	FR	SI	TR-013
DES-108	PED-108	OTRO	OTR-0210-3128	GUI-1946	Transportes Qhapaq	2026-02-24 00:00:00	2026-02-28 00:00:00	Lima	AU	PENDIENTE	TR-007
DES-110	PED-110	OTRO	OTR-0443-7730	GUI-6857	DHL Express	2026-07-06 00:00:00	2026-07-08 00:00:00	Bogotá	CO	SI	TR-009
DES-112	PED-112	FACTURA	FAC-0261-9118	GUI-2798	DHL Express	2025-08-04 00:00:00	2025-08-06 00:00:00	New York	US	SI	TR-011
DES-113	PED-113	OTRO	OTR-0968-5957	GUI-6702	Transportes Qhapaq	2025-10-17 00:00:00	2025-10-24 00:00:00	São Paulo	BR	PENDIENTE	TR-012
DES-114	PED-114	PROFORMA	PRO-0629-6827	GUI-1655	Transportes Qhapaq	2025-12-19 00:00:00	2025-12-28 00:00:00	París	FR	PENDIENTE	TR-015
DES-115	PED-115	PROFORMA	PRO-0759-9320	GUI-487	Olmoc Trans	2025-12-03 00:00:00	2025-12-10 00:00:00	Santiago	CL	PENDIENTE	TR-001
DES-116	PED-116	COTIZACION	COT-0600-8792	GUI-245	FedEx	2025-08-16 00:00:00	2025-08-20 00:00:00	Lima	AU	PENDIENTE	TR-016
DES-117	PED-117	FACTURA	FAC-0428-1186	GUI-9302	Transportes Qhapaq	2025-10-19 00:00:00	2025-10-25 00:00:00	Miami	US	SI	TR-009
DES-119	PED-119	COTIZACION	COT-0128-6269	GUI-9122	Olmoc Trans	2025-09-20 00:00:00	2025-09-24 00:00:00	Santiago	CL	SI	TR-009
DES-121	PED-121	OTRO	OTR-0730-7376	GUI-7350	DHL Express	2025-09-30 00:00:00	2025-10-10 00:00:00	Ayacucho	PE	SI	TR-013
DES-126	PED-126	COTIZACION	COT-0364-8497	GUI-9137	Olmoc Trans	2025-10-15 00:00:00	2025-10-17 00:00:00	São Paulo	BR	PENDIENTE	TR-012
DES-128	PED-128	PROFORMA	PRO-0232-464	GUI-7208	Olmoc Trans	2026-06-23 00:00:00	2026-07-02 00:00:00	São Paulo	BR	PENDIENTE	TR-010
DES-130	PED-130	OTRO	OTR-0111-4479	GUI-9821	FedEx	2025-09-07 00:00:00	2025-09-10 00:00:00	Miami	US	PENDIENTE	TR-003
DES-134	PED-134	PROFORMA	PRO-0341-8373	GUI-4580	Reparto local	2025-08-26 00:00:00	2025-09-02 00:00:00	Tokio	JP	SI	TR-002
DES-135	PED-135	FACTURA	FAC-0441-882	GUI-1346	FedEx	2026-02-03 00:00:00	2026-02-12 00:00:00	Santiago	CL	PENDIENTE	TR-010
DES-136	PED-136	FACTURA	FAC-0493-4659	GUI-1464	FedEx	2025-09-07 00:00:00	2025-09-10 00:00:00	París	FR	SI	TR-013
DES-138	PED-138	COTIZACION	COT-0910-2127	GUI-3092	Reparto local	2026-05-30 00:00:00	2026-06-03 00:00:00	Lima	GB	PENDIENTE	TR-002
DES-142	PED-142	FACTURA	FAC-0903-4805	GUI-2405	FedEx	2025-12-16 00:00:00	2025-12-23 00:00:00	São Paulo	BR	SI	TR-001
DES-143	PED-143	COTIZACION	COT-0830-4102	GUI-9208	Reparto local	2025-09-11 00:00:00	2025-09-20 00:00:00	Berlín	DE	PENDIENTE	TR-001
DES-144	PED-144	OTRO	OTR-0548-1289	GUI-1781	Reparto local	2026-05-18 00:00:00	2026-05-22 00:00:00	New York	US	SI	TR-007
DES-147	PED-147	PROFORMA	PRO-0376-5008	GUI-7174	DHL Express	2026-03-22 00:00:00	2026-03-30 00:00:00	Lima	AU	PENDIENTE	TR-013
DES-148	PED-148	FACTURA	FAC-0816-2177	GUI-981	DHL Express	2026-06-21 00:00:00	2026-06-28 00:00:00	São Paulo	BR	SI	TR-019
DES-149	PED-149	FACTURA	FAC-0756-5373	GUI-7651	DHL Express	2025-07-08 00:00:00	2025-07-09 00:00:00	Roma	IT	PENDIENTE	TR-002
DES-150	PED-150	COTIZACION	COT-0514-795	GUI-5246	Olmoc Trans	2026-05-03 00:00:00	2026-05-12 00:00:00	Huancayo	PE	PENDIENTE	TR-014
DES-152	PED-152	FACTURA	FAC-0318-4226	GUI-1446	Olmoc Trans	2025-10-23 00:00:00	2025-10-28 00:00:00	Tokio	JP	PENDIENTE	TR-013
DES-155	PED-155	FACTURA	FAC-0941-8372	GUI-8237	FedEx	2026-03-14 00:00:00	2026-03-22 00:00:00	Lima	AU	SI	TR-017
DES-156	PED-156	COTIZACION	COT-0859-532	GUI-9710	DHL Express	2025-07-21 00:00:00	2025-07-24 00:00:00	São Paulo	BR	SI	TR-006
DES-157	PED-157	PROFORMA	PRO-0103-2975	GUI-3681	FedEx	2026-03-10 00:00:00	2026-03-11 00:00:00	New York	US	PENDIENTE	TR-014
DES-160	PED-160	PROFORMA	PRO-0445-4458	GUI-1631	Reparto local	2025-11-10 00:00:00	2025-11-16 00:00:00	Santiago	CL	PENDIENTE	TR-014
DES-163	PED-163	OTRO	OTR-0112-7754	GUI-9024	Transportes Qhapaq	2026-04-07 00:00:00	2026-04-11 00:00:00	Roma	IT	SI	TR-006
DES-164	PED-164	COTIZACION	COT-0852-1764	GUI-6626	Olmoc Trans	2025-07-05 00:00:00	2025-07-13 00:00:00	París	FR	PENDIENTE	TR-016
DES-165	PED-165	OTRO	OTR-0983-475	GUI-8174	Reparto local	2026-01-28 00:00:00	2026-01-30 00:00:00	Lima	GB	PENDIENTE	TR-015
DES-166	PED-166	FACTURA	FAC-0536-2954	GUI-1291	Reparto local	2026-05-19 00:00:00	2026-05-29 00:00:00	São Paulo	BR	SI	TR-013
DES-167	PED-167	OTRO	OTR-0459-6497	GUI-7925	DHL Express	2025-10-29 00:00:00	2025-11-08 00:00:00	Santiago	CL	SI	TR-015
DES-168	PED-168	FACTURA	FAC-0680-6004	GUI-6492	Olmoc Trans	2026-04-10 00:00:00	2026-04-20 00:00:00	São Paulo	BR	PENDIENTE	TR-002
DES-169	PED-169	PROFORMA	PRO-0560-9481	GUI-1789	FedEx	2026-04-10 00:00:00	2026-04-15 00:00:00	Berlín	DE	SI	TR-003
DES-170	PED-170	OTRO	OTR-0169-868	GUI-3362	Reparto local	2026-03-05 00:00:00	2026-03-10 00:00:00	Santiago	CL	PENDIENTE	TR-002
DES-171	PED-171	COTIZACION	COT-0974-1527	GUI-676	FedEx	2025-08-08 00:00:00	2025-08-15 00:00:00	Miami	US	SI	TR-020
DES-172	PED-172	PROFORMA	PRO-0312-2044	GUI-1459	Olmoc Trans	2026-01-05 00:00:00	2026-01-08 00:00:00	Santiago	CL	PENDIENTE	TR-001
DES-173	PED-173	PROFORMA	PRO-0857-1130	GUI-2169	DHL Express	2025-12-19 00:00:00	2025-12-24 00:00:00	São Paulo	BR	SI	TR-020
DES-175	PED-175	PROFORMA	PRO-0980-579	GUI-5438	DHL Express	2026-03-29 00:00:00	2026-04-08 00:00:00	Berlín	DE	SI	TR-019
DES-176	PED-176	OTRO	OTR-0778-8734	GUI-8254	Transportes Qhapaq	2025-12-08 00:00:00	2025-12-14 00:00:00	Bogotá	CO	SI	TR-005
DES-180	PED-180	OTRO	OTR-0844-379	GUI-1692	DHL Express	2026-04-07 00:00:00	2026-04-10 00:00:00	São Paulo	BR	SI	TR-009
DES-181	PED-181	FACTURA	FAC-0423-3838	GUI-2229	DHL Express	2025-06-22 00:00:00	2025-06-28 00:00:00	Lima	AU	SI	TR-011
DES-182	PED-182	PROFORMA	PRO-0028-6859	GUI-9174	DHL Express	2026-05-04 00:00:00	2026-05-11 00:00:00	Milán	IT	SI	TR-009
DES-183	PED-183	OTRO	OTR-0437-7136	GUI-9867	FedEx	2025-07-03 00:00:00	2025-07-07 00:00:00	Huancayo	PE	SI	TR-004
DES-184	PED-184	COTIZACION	COT-0663-9896	GUI-8241	Olmoc Trans	2025-06-25 00:00:00	2025-06-27 00:00:00	Lima	GB	SI	TR-007
DES-185	PED-185	FACTURA	FAC-0626-7408	GUI-340	Transportes Qhapaq	2026-02-14 00:00:00	2026-02-21 00:00:00	São Paulo	BR	SI	TR-005
DES-186	PED-186	COTIZACION	COT-0951-8426	GUI-600	Transportes Qhapaq	2026-05-02 00:00:00	2026-05-07 00:00:00	Lima	GB	SI	TR-018
DES-187	PED-187	OTRO	OTR-0574-8368	GUI-2564	Olmoc Trans	2025-07-22 00:00:00	2025-07-23 00:00:00	Santiago	CL	SI	TR-009
DES-189	PED-189	FACTURA	FAC-0436-461	GUI-1138	Transportes Qhapaq	2026-03-28 00:00:00	2026-04-01 00:00:00	Bogotá	CO	PENDIENTE	TR-004
DES-190	PED-190	OTRO	OTR-0774-8033	GUI-1170	Reparto local	2026-07-18 00:00:00	2026-07-28 00:00:00	Berlín	DE	PENDIENTE	TR-018
DES-191	PED-191	OTRO	OTR-0911-828	GUI-5855	Transportes Qhapaq	2026-05-02 00:00:00	2026-05-04 00:00:00	Santiago	CL	PENDIENTE	TR-014
DES-193	PED-193	PROFORMA	PRO-0122-2965	GUI-2592	FedEx	2026-07-18 00:00:00	2026-07-25 00:00:00	París	FR	SI	TR-016
DES-194	PED-194	OTRO	OTR-0355-9745	GUI-6422	Reparto local	2025-07-30 00:00:00	2025-08-08 00:00:00	São Paulo	BR	PENDIENTE	TR-012
DES-196	PED-196	FACTURA	FAC-0528-1232	GUI-6593	Olmoc Trans	2025-12-13 00:00:00	2025-12-22 00:00:00	Lima	AU	PENDIENTE	TR-003
DES-197	PED-197	OTRO	OTR-0728-4239	GUI-2967	FedEx	2026-01-31 00:00:00	2026-02-09 00:00:00	São Paulo	BR	PENDIENTE	TR-008
DES-198	PED-198	FACTURA	FAC-0806-8006	GUI-4627	Olmoc Trans	2025-12-26 00:00:00	2026-01-01 00:00:00	Miami	US	PENDIENTE	TR-010
\.


--
-- Data for Name: documento_cambios; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.documento_cambios (id_cambio, codigo_formato, version, fecha, descripcion_cambio, responsable, aprobo) FROM stdin;
1	TRZ-PRO-001	1.0	2022-11-29	Versión 1.0 del formato	TR-003	TR-005
2	TRZ-PRO-001	2.0	2022-06-16	Versión 2.0 del formato	TR-004	TR-001
3	TRZ-PRO-001	3.0	2024-05-09	Versión 3.0 del formato	TR-008	TR-001
4	TRZ-PRO-001	4.0	2024-10-23	Versión 4.0 del formato	TR-001	TR-003
5	TRZ-PRO-001	5.0	2024-04-11	Versión 5.0 del formato	TR-009	TR-003
6	TRZ-CLI-001	1.0	2024-03-16	Versión 1.0 del formato	TR-008	TR-001
7	TRZ-CLI-001	2.0	2024-02-24	Versión 2.0 del formato	TR-004	TR-004
8	TRZ-CLI-001	3.0	2022-11-10	Versión 3.0 del formato	TR-002	TR-005
9	TRZ-CLI-001	4.0	2024-11-14	Versión 4.0 del formato	TR-007	TR-003
10	TRZ-CLI-001	5.0	2024-01-11	Versión 5.0 del formato	TR-001	TR-003
11	TRZ-PRD-001	1.0	2023-08-11	Versión 1.0 del formato	TR-005	TR-003
12	TRZ-PRD-001	2.0	2025-09-05	Versión 2.0 del formato	TR-001	TR-004
13	TRZ-PRD-001	3.0	2024-06-02	Versión 3.0 del formato	TR-007	TR-002
14	TRZ-PRD-001	4.0	2025-11-03	Versión 4.0 del formato	TR-005	TR-005
15	TRZ-PRD-001	5.0	2026-04-27	Versión 5.0 del formato	TR-004	TR-002
16	TRZ-PRD-001	6.0	2025-03-08	Versión 6.0 del formato	TR-007	TR-003
17	TRZ-PED-001	1.0	2023-09-12	Versión 1.0 del formato	TR-010	TR-004
18	TRZ-PED-001	2.0	2022-12-09	Versión 2.0 del formato	TR-008	TR-002
19	TRZ-PAG-001	1.0	2022-12-12	Versión 1.0 del formato	TR-007	TR-002
20	TRZ-PAG-001	2.0	2024-06-07	Versión 2.0 del formato	TR-002	TR-001
21	TRZ-PAG-001	3.0	2023-08-29	Versión 3.0 del formato	TR-003	TR-003
22	TRZ-INV-001	1.0	2026-05-29	Versión 1.0 del formato	TR-007	TR-002
23	TRZ-INV-001	2.0	2026-02-22	Versión 2.0 del formato	TR-006	TR-005
24	TRZ-INV-001	3.0	2025-11-25	Versión 3.0 del formato	TR-006	TR-003
25	TRZ-RRHH-001	1.0	2022-07-27	Versión 1.0 del formato	TR-009	TR-005
26	TRZ-RRHH-001	2.0	2025-07-27	Versión 2.0 del formato	TR-001	TR-005
27	TRZ-RRHH-001	3.0	2026-02-14	Versión 3.0 del formato	TR-008	TR-005
\.


--
-- Data for Name: documentos_maestros; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.documentos_maestros (codigo_formato, nombre, version_actual, fecha_vigencia, responsable) FROM stdin;
TRZ-PRO-001	Formato maestro de proveedores	1.0	\N	\N
TRZ-CLI-001	Formato maestro de clientes	1.0	\N	\N
TRZ-PRD-001	Formato maestro de productos terminados	1.0	\N	\N
TRZ-PED-001	Formato de gestión de pedidos	1.0	\N	\N
TRZ-PAG-001	Formato de comprobantes de pago	1.0	\N	\N
TRZ-INV-001	Formato de control de inventario y lotes	1.0	\N	\N
TRZ-RRHH-001	Formato de personal, cargos y roles	1.0	\N	\N
\.


--
-- Data for Name: familias_producto; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.familias_producto (codigo, nombre) FROM stdin;
PASHMINAS	Pashminas
RUANAS	Ruanas
ACCESORIOS	Accesorios
OTRO	Otro
\.


--
-- Data for Name: incidencias_registro; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.incidencias_registro (id_incidencia, modulo, codigo_registro, fecha, descripcion, accion_realizada, responsable, estado) FROM stdin;
1	PEDIDO	PED-002	2025-11-13 12:50:00	Retraso en producción	Pendiente	TR-008	RESUELTO
2	PEDIDO	PED-003	2026-01-18 08:38:00	Falta de stock, reasignación de lote	Resuelto	TR-013	RESUELTO
3	PEDIDO	PED-029	2025-10-13 18:35:00	Pedido modificado por el cliente	Resuelto	TR-004	RESUELTO
4	PEDIDO	PED-044	2026-01-25 15:53:00	Cambio de color en el pedido	Resuelto	TR-015	RESUELTO
5	PEDIDO	PED-051	2026-02-06 13:23:00	Cambio de color en el pedido	Resuelto	TR-012	EN_SEGUIMIENTO
6	PEDIDO	PED-054	2026-04-08 17:40:00	Cambio de color en el pedido	Pendiente	TR-017	ABIERTO
7	PEDIDO	PED-055	2025-11-14 09:04:00	Incidencia en calidad del tejido	Pendiente	TR-020	EN_SEGUIMIENTO
8	PEDIDO	PED-074	2025-11-01 06:04:00	Falta de stock, reasignación de lote	Resuelto	TR-018	ABIERTO
9	PEDIDO	PED-077	2026-02-04 09:37:00	Pedido modificado por el cliente	Reasignado	TR-019	EN_SEGUIMIENTO
10	PEDIDO	PED-082	2026-02-09 17:07:00	Falta de stock, reasignación de lote	Reasignado	TR-004	EN_SEGUIMIENTO
11	PEDIDO	PED-083	2026-02-26 06:00:00	Falta de stock, reasignación de lote	Pendiente	TR-010	RESUELTO
12	PEDIDO	PED-087	2025-12-13 09:57:00	Cambio de color en el pedido	Pendiente	TR-001	RESUELTO
13	PEDIDO	PED-088	2026-02-06 07:11:00	Incidencia en calidad del tejido	Pendiente	TR-006	ABIERTO
14	PEDIDO	PED-097	2026-01-17 16:05:00	Falta de stock, reasignación de lote	Resuelto	TR-004	RESUELTO
15	PEDIDO	PED-107	2025-09-26 15:31:00	Cambio de color en el pedido	Pendiente	TR-003	ABIERTO
16	PEDIDO	PED-111	2026-05-11 18:56:00	Pedido modificado por el cliente	Resuelto	TR-018	EN_SEGUIMIENTO
17	PEDIDO	PED-114	2026-02-20 13:11:00	Pedido modificado por el cliente	Pendiente	TR-006	RESUELTO
18	PEDIDO	PED-135	2026-06-19 17:16:00	Retraso en producción	Resuelto	TR-010	ABIERTO
19	PEDIDO	PED-136	2026-02-18 18:51:00	Pedido modificado por el cliente	Reasignado	TR-006	RESUELTO
20	PEDIDO	PED-138	2025-12-24 18:59:00	Cambio de color en el pedido	Pendiente	TR-014	RESUELTO
21	PEDIDO	PED-143	2025-11-04 17:48:00	Pedido modificado por el cliente	Pendiente	TR-009	ABIERTO
22	PEDIDO	PED-147	2025-12-30 07:27:00	Retraso en producción	Resuelto	TR-006	EN_SEGUIMIENTO
23	PEDIDO	PED-150	2026-06-06 14:17:00	Incidencia en calidad del tejido	Reasignado	TR-013	EN_SEGUIMIENTO
24	PEDIDO	PED-169	2026-02-14 07:35:00	Pedido modificado por el cliente	Pendiente	TR-012	RESUELTO
25	PEDIDO	PED-170	2026-06-09 08:23:00	Incidencia en calidad del tejido	Reasignado	TR-014	EN_SEGUIMIENTO
26	PEDIDO	PED-177	2025-09-10 13:17:00	Incidencia en calidad del tejido	Reasignado	TR-002	ABIERTO
27	PEDIDO	PED-181	2025-12-03 12:31:00	Incidencia en calidad del tejido	Resuelto	TR-015	EN_SEGUIMIENTO
28	PEDIDO	PED-183	2025-06-30 10:25:00	Pedido modificado por el cliente	Pendiente	TR-004	EN_SEGUIMIENTO
29	PEDIDO	PED-187	2026-03-10 16:15:00	Retraso en producción	Pendiente	TR-010	ABIERTO
30	PEDIDO	PED-193	2026-03-29 14:25:00	Pedido modificado por el cliente	Resuelto	TR-016	ABIERTO
31	PEDIDO	PED-196	2026-04-25 16:41:00	Falta de stock, reasignación de lote	Reasignado	TR-020	RESUELTO
32	PEDIDO	PED-197	2025-07-30 06:11:00	Retraso en producción	Reasignado	TR-001	RESUELTO
33	PEDIDO	PED-198	2025-10-21 11:47:00	Incidencia en calidad del tejido	Pendiente	TR-015	RESUELTO
34	CLIENTE	PRO-002	2025-11-20 15:39:00	Retraso en entrega	Notificado	TR-012	EN_SEGUIMIENTO
35	PRODUCTO	PRO-004	2026-03-18 11:09:00	Error en registro	Notificado	TR-013	RESUELTO
36	PROVEEDOR	PR-004	2025-12-26 13:36:00	Error en registro	Corregido	TR-013	CERRADO
37	INVENTARIO	PR-004	2025-07-08 14:24:00	Certificado vencido	Resuelto	TR-009	RESUELTO
38	RRHH	PRO-018	2025-10-02 13:32:00	Actualización de datos	Pendiente	TR-023	EN_SEGUIMIENTO
39	RRHH	PR-013	2026-03-19 10:19:00	Falta de stock	Pendiente	TR-001	RESUELTO
40	PAGO	CL-017	2026-01-21 12:48:00	Retraso en entrega	Notificado	TR-011	RESUELTO
41	CLIENTE	PR-011	2026-04-21 11:53:00	Error en registro	Corregido	TR-016	EN_SEGUIMIENTO
42	PAGO	CL-006	2025-10-09 08:57:00	Pago pendiente	Pendiente	TR-010	RESUELTO
43	PAGO	CL-020	2025-10-09 08:37:00	Error en registro	Pendiente	TR-022	EN_SEGUIMIENTO
44	CLIENTE	PRO-011	2025-09-22 10:21:00	Falta de documentación	Corregido	TR-001	RESUELTO
45	INVENTARIO	PR-003	2026-04-26 12:53:00	Error en registro	Notificado	TR-008	RESUELTO
46	RRHH	PRO-009	2026-03-04 14:58:00	Pago pendiente	Notificado	TR-008	RESUELTO
47	CLIENTE	PRO-017	2025-07-30 07:24:00	Pago pendiente	Resuelto	TR-008	EN_SEGUIMIENTO
48	INVENTARIO	PRO-020	2025-06-04 10:57:00	Falta de stock	Resuelto	TR-011	CERRADO
49	PRODUCTO	PRO-015	2026-03-17 08:05:00	Retraso en entrega	Resuelto	TR-010	EN_SEGUIMIENTO
50	PAGO	PR-003	2025-09-27 09:26:00	Retraso en entrega	Corregido	TR-029	EN_SEGUIMIENTO
51	PAGO	CL-009	2025-11-29 14:11:00	Falta de documentación	Notificado	TR-015	CERRADO
52	PROVEEDOR	PRO-005	2026-04-02 08:00:00	Certificado vencido	Corregido	TR-003	ABIERTO
53	CLIENTE	PR-015	2026-06-01 18:35:00	Error en registro	Pendiente	TR-007	CERRADO
54	RRHH	PR-011	2025-07-21 16:50:00	Retraso en entrega	Corregido	TR-012	RESUELTO
55	INVENTARIO	CL-022	2026-02-06 17:00:00	Falta de stock	Corregido	TR-014	RESUELTO
56	PROVEEDOR	CL-018	2026-01-10 09:34:00	Falta de stock	Notificado	TR-018	RESUELTO
57	RRHH	CL-023	2025-11-08 15:47:00	Certificado vencido	Resuelto	TR-006	RESUELTO
58	PAGO	CL-021	2026-02-20 06:45:00	Error en registro	Notificado	TR-030	EN_SEGUIMIENTO
59	PAGO	CL-020	2026-06-27 18:44:00	Problema de calidad	Corregido	TR-018	CERRADO
60	INVENTARIO	PR-010	2026-02-16 15:30:00	Retraso en entrega	Notificado	TR-011	ABIERTO
61	PROVEEDOR	PRO-003	2025-07-20 14:08:00	Retraso en entrega	Resuelto	TR-006	RESUELTO
62	PROVEEDOR	PR-012	2026-03-10 09:39:00	Actualización de datos	Pendiente	TR-021	EN_SEGUIMIENTO
63	CLIENTE	PRO-003	2025-08-19 06:16:00	Falta de documentación	Notificado	TR-009	CERRADO
64	PRODUCTO	PRO-002	2025-09-17 17:08:00	Incidencia menor	Corregido	TR-003	CERRADO
65	PRODUCTO	CL-022	2026-04-05 17:12:00	Error en registro	Pendiente	TR-024	RESUELTO
66	CLIENTE	PR-003	2026-04-21 09:03:00	Actualización de datos	Pendiente	TR-008	EN_SEGUIMIENTO
67	CLIENTE	PRO-006	2026-01-11 13:22:00	Retraso en entrega	Corregido	TR-008	ABIERTO
68	RRHH	PR-013	2025-06-22 18:48:00	Retraso en entrega	Corregido	TR-014	ABIERTO
69	PROVEEDOR	CL-012	2025-10-08 12:12:00	Error en registro	Corregido	TR-012	EN_SEGUIMIENTO
70	PAGO	CL-015	2026-01-22 11:25:00	Falta de documentación	Pendiente	TR-005	RESUELTO
71	RRHH	PR-002	2026-04-30 08:38:00	Falta de documentación	Resuelto	TR-022	RESUELTO
72	PAGO	CL-005	2025-12-11 15:02:00	Retraso en entrega	Pendiente	TR-004	RESUELTO
73	PRODUCTO	CL-001	2026-06-15 14:52:00	Actualización de datos	Corregido	TR-020	CERRADO
\.


--
-- Data for Name: inventario_saldos_iniciales; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.inventario_saldos_iniciales (codigo_lote, codigo_ubicacion, cantidad_inicial, unidad_codigo) FROM stdin;
LOT-MP-001	ALM-MP-02	149.9	KG
LOT-MP-002	ALM-MP-02	264	KG
LOT-MP-003	ALM-MP-01	195.6	KG
LOT-MP-004	ALM-MP-02	103	KG
LOT-MP-005	ALM-MP-02	242.5	KG
LOT-MP-006	ALM-MP-01	164.1	KG
LOT-MP-007	ALM-MP-01	150.3	KG
LOT-MP-008	ALM-MP-02	176.5	KG
LOT-MP-009	ALM-MP-02	58.8	KG
LOT-MP-010	ALM-MP-02	154	KG
LOT-MP-011	ALM-MP-01	233	KG
LOT-MP-012	ALM-MP-02	138.4	KG
LOT-MP-013	ALM-MP-01	156.1	KG
LOT-MP-014	ALM-MP-01	209.9	KG
LOT-MP-015	ALM-MP-02	244	KG
LOT-MP-016	ALM-MP-01	129.4	KG
LOT-MP-017	ALM-MP-02	97.3	KG
LOT-MP-018	ALM-MP-02	165.8	KG
LOT-MP-019	ALM-MP-01	280.9	KG
LOT-MP-020	ALM-MP-01	200.5	KG
LOT-MP-021	ALM-MP-02	244.6	KG
LOT-MP-022	ALM-MP-02	116	KG
LOT-MP-023	ALM-MP-01	168.4	KG
LOT-MP-024	ALM-MP-01	56.9	KG
LOT-MP-025	ALM-MP-01	155.6	KG
LOT-MP-026	ALM-MP-02	99.6	KG
LOT-MP-027	ALM-MP-01	99.9	KG
LOT-MP-028	ALM-MP-02	242.4	KG
LOT-MP-029	ALM-MP-01	180.9	KG
LOT-MP-030	ALM-MP-02	177.5	KG
LOT-MP-031	ALM-MP-01	124.4	KG
LOT-MP-032	ALM-MP-02	277.7	KG
LOT-MP-033	ALM-MP-02	279.8	KG
LOT-MP-034	ALM-MP-02	112.8	KG
LOT-MP-035	ALM-MP-02	206.7	KG
LOT-MP-036	ALM-MP-02	51.4	KG
LOT-MP-037	ALM-MP-02	52.7	KG
LOT-MP-038	ALM-MP-02	144.9	KG
LOT-MP-039	ALM-MP-02	74.6	KG
LOT-MP-040	ALM-MP-02	97.8	KG
LOT-MP-041	ALM-MP-01	209.6	KG
LOT-MP-042	ALM-MP-01	109	KG
LOT-MP-043	ALM-MP-01	121.1	KG
LOT-MP-044	ALM-MP-02	124.4	KG
LOT-MP-045	ALM-MP-02	264.8	KG
LOT-MP-046	ALM-MP-01	227.6	KG
LOT-MP-047	ALM-MP-01	223.8	KG
LOT-MP-048	ALM-MP-01	184.4	KG
LOT-MP-049	ALM-MP-02	296.7	KG
LOT-MP-050	ALM-MP-02	231.7	KG
LOT-MP-051	ALM-MP-01	136.1	KG
LOT-MP-052	ALM-MP-01	276.2	KG
LOT-MP-053	ALM-MP-02	157.4	KG
LOT-MP-054	ALM-MP-01	227.2	KG
LOT-MP-055	ALM-MP-02	93.5	KG
LOT-MP-056	ALM-MP-01	136.8	KG
LOT-MP-057	ALM-MP-01	53.4	KG
LOT-MP-058	ALM-MP-02	121.3	KG
LOT-MP-059	ALM-MP-02	195.8	KG
LOT-MP-060	ALM-MP-01	225.2	KG
LOT-MP-061	ALM-MP-01	60.9	KG
LOT-MP-062	ALM-MP-01	34.8	KG
LOT-MP-063	ALM-MP-02	33.6	KG
LOT-MP-064	ALM-MP-02	163.9	KG
LOT-MP-065	ALM-MP-02	66.8	KG
LOT-MP-066	ALM-MP-02	96	KG
LOT-MP-067	ALM-MP-02	250.5	KG
LOT-MP-068	ALM-MP-02	238.1	KG
LOT-MP-069	ALM-MP-01	63.3	KG
LOT-MP-070	ALM-MP-01	191.8	KG
LOT-MP-071	ALM-MP-01	231.8	KG
LOT-MP-072	ALM-MP-02	52.6	KG
LOT-MP-073	ALM-MP-01	213.5	KG
LOT-MP-074	ALM-MP-02	291.6	KG
LOT-MP-075	ALM-MP-02	248.1	KG
LOT-MP-076	ALM-MP-01	83.4	KG
LOT-MP-077	ALM-MP-01	213.4	KG
LOT-MP-078	ALM-MP-02	232.1	KG
LOT-MP-079	ALM-MP-01	204.7	KG
LOT-MP-080	ALM-MP-01	32.1	KG
LOT-PT-001	ALM-EXP	46	PIEZA
LOT-PT-002	ALM-PT-02	62	PIEZA
LOT-PT-003	ALM-PT-01	104	PIEZA
LOT-PT-004	ALM-PT-01	76	PIEZA
LOT-PT-005	ALM-PT-02	18	PIEZA
LOT-PT-006	ALM-PT-02	58	PIEZA
LOT-PT-007	ALM-EXP	144	PIEZA
LOT-PT-008	ALM-PT-02	127	PIEZA
LOT-PT-009	ALM-EXP	69	PIEZA
LOT-PT-010	ALM-PT-02	46	PIEZA
LOT-PT-011	ALM-PT-02	107	PIEZA
LOT-PT-012	ALM-PT-02	44	PIEZA
LOT-PT-013	ALM-PT-02	128	PIEZA
LOT-PT-014	ALM-EXP	63	PIEZA
LOT-PT-015	ALM-EXP	18	PIEZA
LOT-PT-016	ALM-PT-01	36	PIEZA
LOT-PT-017	ALM-PT-01	41	PIEZA
LOT-PT-018	ALM-EXP	66	PIEZA
LOT-PT-019	ALM-EXP	142	PIEZA
LOT-PT-020	ALM-PT-02	106	PIEZA
LOT-PT-021	ALM-PT-02	52	PIEZA
LOT-PT-022	ALM-EXP	142	PIEZA
LOT-PT-023	ALM-PT-02	32	PIEZA
LOT-PT-024	ALM-PT-01	98	PIEZA
LOT-PT-025	ALM-EXP	34	PIEZA
LOT-PT-026	ALM-PT-02	90	PIEZA
LOT-PT-027	ALM-PT-01	102	PIEZA
LOT-PT-028	ALM-EXP	45	PIEZA
LOT-PT-029	ALM-EXP	128	PIEZA
LOT-PT-030	ALM-EXP	92	PIEZA
LOT-PT-031	ALM-PT-02	114	PIEZA
LOT-PT-032	ALM-PT-02	135	PIEZA
LOT-PT-033	ALM-PT-01	82	PIEZA
LOT-PT-034	ALM-PT-02	87	PIEZA
LOT-PT-035	ALM-PT-02	47	PIEZA
LOT-PT-036	ALM-EXP	21	PIEZA
LOT-PT-037	ALM-PT-01	106	PIEZA
LOT-PT-038	ALM-EXP	78	PIEZA
LOT-PT-039	ALM-PT-02	93	PIEZA
LOT-PT-040	ALM-EXP	98	PIEZA
LOT-PT-041	ALM-PT-02	146	PIEZA
LOT-PT-042	ALM-EXP	20	PIEZA
LOT-PT-043	ALM-PT-01	40	PIEZA
LOT-PT-044	ALM-PT-01	101	PIEZA
LOT-PT-045	ALM-EXP	57	PIEZA
LOT-PT-046	ALM-PT-01	142	PIEZA
LOT-PT-047	ALM-EXP	91	PIEZA
LOT-PT-048	ALM-EXP	38	PIEZA
LOT-PT-049	ALM-EXP	32	PIEZA
LOT-PT-050	ALM-PT-02	103	PIEZA
LOT-PT-051	ALM-EXP	125	PIEZA
LOT-PT-052	ALM-EXP	79	PIEZA
LOT-PT-053	ALM-PT-01	61	PIEZA
LOT-PT-054	ALM-EXP	69	PIEZA
LOT-PT-055	ALM-EXP	126	PIEZA
LOT-PT-056	ALM-PT-01	133	PIEZA
LOT-PT-057	ALM-PT-01	126	PIEZA
LOT-PT-058	ALM-EXP	120	PIEZA
LOT-PT-059	ALM-EXP	75	PIEZA
LOT-PT-060	ALM-EXP	22	PIEZA
LOT-PT-061	ALM-PT-01	126	PIEZA
LOT-PT-062	ALM-EXP	49	PIEZA
LOT-PT-063	ALM-EXP	60	PIEZA
LOT-PT-064	ALM-PT-01	36	PIEZA
LOT-PT-065	ALM-PT-02	108	PIEZA
LOT-PT-066	ALM-EXP	75	PIEZA
LOT-PT-067	ALM-PT-01	149	PIEZA
LOT-PT-068	ALM-PT-01	46	PIEZA
LOT-PT-069	ALM-EXP	75	PIEZA
LOT-PT-070	ALM-EXP	69	PIEZA
LOT-PT-071	ALM-PT-01	29	PIEZA
LOT-PT-072	ALM-PT-01	96	PIEZA
LOT-PT-073	ALM-PT-02	86	PIEZA
LOT-PT-074	ALM-PT-01	93	PIEZA
LOT-PT-075	ALM-PT-01	76	PIEZA
LOT-PT-076	ALM-EXP	46	PIEZA
LOT-PT-077	ALM-EXP	115	PIEZA
LOT-PT-078	ALM-PT-02	91	PIEZA
LOT-PT-079	ALM-PT-01	119	PIEZA
LOT-PT-080	ALM-EXP	135	PIEZA
\.


--
-- Data for Name: lote_proveedores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.lote_proveedores (codigo_lote, codigo_proveedor) FROM stdin;
LOT-MP-001	PR-015
LOT-MP-002	PR-015
LOT-MP-003	PR-014
LOT-MP-004	PR-002
LOT-MP-005	PR-014
LOT-MP-006	PR-003
LOT-MP-007	PR-012
LOT-MP-008	PR-005
LOT-MP-009	PR-009
LOT-MP-010	PR-002
LOT-MP-011	PR-006
LOT-MP-012	PR-007
LOT-MP-013	PR-010
LOT-MP-014	PR-012
LOT-MP-015	PR-014
LOT-MP-016	PR-009
LOT-MP-017	PR-012
LOT-MP-018	PR-006
LOT-MP-019	PR-008
LOT-MP-020	PR-012
LOT-MP-021	PR-001
LOT-MP-022	PR-013
LOT-MP-023	PR-001
LOT-MP-024	PR-011
LOT-MP-025	PR-011
LOT-MP-026	PR-003
LOT-MP-027	PR-011
LOT-MP-028	PR-008
LOT-MP-029	PR-013
LOT-MP-030	PR-011
LOT-MP-031	PR-003
LOT-MP-032	PR-001
LOT-MP-033	PR-007
LOT-MP-034	PR-004
LOT-MP-035	PR-011
LOT-MP-036	PR-005
LOT-MP-037	PR-006
LOT-MP-038	PR-010
LOT-MP-039	PR-002
LOT-MP-040	PR-002
LOT-MP-041	PR-003
LOT-MP-042	PR-004
LOT-MP-043	PR-009
LOT-MP-044	PR-012
LOT-MP-045	PR-013
LOT-MP-046	PR-014
LOT-MP-047	PR-011
LOT-MP-048	PR-013
LOT-MP-049	PR-003
LOT-MP-050	PR-014
LOT-MP-051	PR-010
LOT-MP-052	PR-011
LOT-MP-053	PR-007
LOT-MP-054	PR-013
LOT-MP-055	PR-006
LOT-MP-056	PR-008
LOT-MP-057	PR-008
LOT-MP-058	PR-014
LOT-MP-059	PR-012
LOT-MP-060	PR-003
LOT-MP-061	PR-005
LOT-MP-062	PR-003
LOT-MP-063	PR-011
LOT-MP-064	PR-010
LOT-MP-065	PR-014
LOT-MP-066	PR-006
LOT-MP-067	PR-013
LOT-MP-068	PR-005
LOT-MP-069	PR-004
LOT-MP-070	PR-002
LOT-MP-071	PR-007
LOT-MP-072	PR-006
LOT-MP-073	PR-003
LOT-MP-074	PR-007
LOT-MP-075	PR-015
LOT-MP-076	PR-007
LOT-MP-077	PR-014
LOT-MP-078	PR-015
LOT-MP-079	PR-010
LOT-MP-080	PR-004
\.


--
-- Data for Name: lote_relaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.lote_relaciones (lote_destino, lote_origen, cantidad_usada, unidad_codigo) FROM stdin;
LOT-PT-001	LOT-MP-003	94.6	KG
LOT-PT-002	LOT-MP-012	18.4	KG
LOT-PT-002	LOT-MP-060	25.5	KG
LOT-PT-003	LOT-MP-007	26	KG
LOT-PT-003	LOT-MP-052	47.3	KG
LOT-PT-004	LOT-MP-012	16.2	KG
LOT-PT-004	LOT-MP-048	25.7	KG
LOT-PT-005	LOT-MP-068	60.5	KG
LOT-PT-006	LOT-MP-064	20	KG
LOT-PT-006	LOT-MP-016	11.3	KG
LOT-PT-006	LOT-MP-029	8.8	KG
LOT-PT-006	LOT-MP-027	3.2	KG
LOT-PT-007	LOT-MP-049	35.9	KG
LOT-PT-007	LOT-MP-017	12.3	KG
LOT-PT-007	LOT-MP-056	11.3	KG
LOT-PT-007	LOT-MP-027	12.5	KG
LOT-PT-008	LOT-MP-024	14	KG
LOT-PT-008	LOT-MP-053	15	KG
LOT-PT-008	LOT-MP-019	10.6	KG
LOT-PT-008	LOT-MP-004	10.7	KG
LOT-PT-009	LOT-MP-075	10.7	KG
LOT-PT-009	LOT-MP-059	10	KG
LOT-PT-009	LOT-MP-011	10	KG
LOT-PT-010	LOT-MP-028	11.3	KG
LOT-PT-010	LOT-MP-050	10.5	KG
LOT-PT-010	LOT-MP-055	11	KG
LOT-PT-010	LOT-MP-077	15.1	KG
LOT-PT-011	LOT-MP-061	47.5	KG
LOT-PT-011	LOT-MP-046	52.3	KG
LOT-PT-012	LOT-MP-001	47.8	KG
LOT-PT-013	LOT-MP-039	31.8	KG
LOT-PT-013	LOT-MP-051	23.4	KG
LOT-PT-013	LOT-MP-048	12.9	KG
LOT-PT-013	LOT-MP-017	29.7	KG
LOT-PT-014	LOT-MP-044	18.5	KG
LOT-PT-014	LOT-MP-060	11	KG
LOT-PT-014	LOT-MP-017	10.2	KG
LOT-PT-014	LOT-MP-012	12.5	KG
LOT-PT-015	LOT-MP-017	64.9	KG
LOT-PT-016	LOT-MP-047	19.6	KG
LOT-PT-016	LOT-MP-056	32.2	KG
LOT-PT-016	LOT-MP-037	41.4	KG
LOT-PT-017	LOT-MP-067	21.4	KG
LOT-PT-017	LOT-MP-041	35.4	KG
LOT-PT-017	LOT-MP-056	35.7	KG
LOT-PT-018	LOT-MP-072	11	KG
LOT-PT-018	LOT-MP-057	22.7	KG
LOT-PT-019	LOT-MP-024	13.5	KG
LOT-PT-019	LOT-MP-005	49.4	KG
LOT-PT-020	LOT-MP-056	30.2	KG
LOT-PT-020	LOT-MP-015	13	KG
LOT-PT-020	LOT-MP-064	9.5	KG
LOT-PT-020	LOT-MP-006	8.2	KG
LOT-PT-021	LOT-MP-019	38.7	KG
LOT-PT-022	LOT-MP-027	90.8	KG
LOT-PT-023	LOT-MP-022	29	KG
LOT-PT-023	LOT-MP-066	58.6	KG
LOT-PT-024	LOT-MP-075	23.4	KG
LOT-PT-024	LOT-MP-001	43.4	KG
LOT-PT-025	LOT-MP-010	10.9	KG
LOT-PT-025	LOT-MP-032	30.8	KG
LOT-PT-025	LOT-MP-064	20.3	KG
LOT-PT-025	LOT-MP-013	30.1	KG
LOT-PT-026	LOT-MP-048	10.8	KG
LOT-PT-026	LOT-MP-076	14.2	KG
LOT-PT-026	LOT-MP-014	8.6	KG
LOT-PT-026	LOT-MP-042	7.2	KG
LOT-PT-027	LOT-MP-035	35.6	KG
LOT-PT-027	LOT-MP-077	30.1	KG
LOT-PT-027	LOT-MP-001	12	KG
LOT-PT-027	LOT-MP-043	20.2	KG
LOT-PT-028	LOT-MP-028	19.4	KG
LOT-PT-028	LOT-MP-007	66.7	KG
LOT-PT-029	LOT-MP-010	68.3	KG
LOT-PT-030	LOT-MP-012	20.3	KG
LOT-PT-030	LOT-MP-052	11.3	KG
LOT-PT-030	LOT-MP-033	10	KG
LOT-PT-030	LOT-MP-023	5.2	KG
LOT-PT-031	LOT-MP-021	19.2	KG
LOT-PT-031	LOT-MP-050	65.4	KG
LOT-PT-032	LOT-MP-016	19.6	KG
LOT-PT-032	LOT-MP-039	44.8	KG
LOT-PT-033	LOT-MP-078	33.5	KG
LOT-PT-033	LOT-MP-017	15.9	KG
LOT-PT-033	LOT-MP-046	27.2	KG
LOT-PT-034	LOT-MP-058	20.4	KG
LOT-PT-034	LOT-MP-050	21	KG
LOT-PT-034	LOT-MP-061	13.2	KG
LOT-PT-034	LOT-MP-035	14.8	KG
LOT-PT-035	LOT-MP-056	14.2	KG
LOT-PT-035	LOT-MP-055	22.3	KG
LOT-PT-036	LOT-MP-029	24.2	KG
LOT-PT-036	LOT-MP-020	14.3	KG
LOT-PT-036	LOT-MP-064	13.4	KG
LOT-PT-036	LOT-MP-068	22.2	KG
LOT-PT-037	LOT-MP-039	16.9	KG
LOT-PT-037	LOT-MP-020	10.7	KG
LOT-PT-037	LOT-MP-017	10.7	KG
LOT-PT-037	LOT-MP-032	28.3	KG
LOT-PT-038	LOT-MP-066	37.5	KG
LOT-PT-039	LOT-MP-053	21.9	KG
LOT-PT-039	LOT-MP-013	23.2	KG
LOT-PT-039	LOT-MP-060	18.4	KG
LOT-PT-039	LOT-MP-073	23.4	KG
LOT-PT-040	LOT-MP-015	81.8	KG
LOT-PT-041	LOT-MP-023	16.9	KG
LOT-PT-041	LOT-MP-024	9.8	KG
LOT-PT-041	LOT-MP-051	6.8	KG
LOT-PT-041	LOT-MP-006	2.3	KG
LOT-PT-042	LOT-MP-058	43.9	KG
LOT-PT-042	LOT-MP-080	13.2	KG
LOT-PT-042	LOT-MP-034	11.9	KG
LOT-PT-042	LOT-MP-044	28.7	KG
LOT-PT-043	LOT-MP-014	12.2	KG
LOT-PT-043	LOT-MP-056	10	KG
LOT-PT-043	LOT-MP-069	9.1	KG
LOT-PT-044	LOT-MP-059	22.7	KG
LOT-PT-044	LOT-MP-052	12.6	KG
LOT-PT-044	LOT-MP-078	8.6	KG
LOT-PT-044	LOT-MP-063	7.3	KG
LOT-PT-045	LOT-MP-039	10.6	KG
LOT-PT-045	LOT-MP-012	10	KG
LOT-PT-045	LOT-MP-017	5.3	KG
LOT-PT-045	LOT-MP-018	5.1	KG
LOT-PT-046	LOT-MP-027	63.7	KG
LOT-PT-047	LOT-MP-031	39.6	KG
LOT-PT-047	LOT-MP-056	49.3	KG
LOT-PT-048	LOT-MP-012	14.7	KG
LOT-PT-048	LOT-MP-039	69.2	KG
LOT-PT-049	LOT-MP-003	23.7	KG
LOT-PT-049	LOT-MP-015	19.2	KG
LOT-PT-049	LOT-MP-022	10.2	KG
LOT-PT-049	LOT-MP-020	28.6	KG
LOT-PT-050	LOT-MP-075	30.8	KG
LOT-PT-050	LOT-MP-032	10.5	KG
LOT-PT-050	LOT-MP-026	10	KG
LOT-PT-050	LOT-MP-038	18.6	KG
LOT-PT-051	LOT-MP-054	40.6	KG
LOT-PT-051	LOT-MP-064	10.4	KG
LOT-PT-051	LOT-MP-075	12	KG
LOT-PT-051	LOT-MP-077	18.2	KG
LOT-PT-052	LOT-MP-030	16.2	KG
LOT-PT-052	LOT-MP-008	10.7	KG
LOT-PT-052	LOT-MP-068	15.6	KG
LOT-PT-052	LOT-MP-003	17	KG
LOT-PT-053	LOT-MP-061	23.1	KG
LOT-PT-053	LOT-MP-015	28.3	KG
LOT-PT-053	LOT-MP-064	10.3	KG
LOT-PT-053	LOT-MP-080	34	KG
LOT-PT-054	LOT-MP-025	20.3	KG
LOT-PT-054	LOT-MP-061	16	KG
LOT-PT-054	LOT-MP-045	24.4	KG
LOT-PT-055	LOT-MP-078	36	KG
LOT-PT-055	LOT-MP-060	17	KG
LOT-PT-055	LOT-MP-017	38.8	KG
LOT-PT-056	LOT-MP-047	18.5	KG
LOT-PT-056	LOT-MP-061	10.3	KG
LOT-PT-056	LOT-MP-021	9	KG
LOT-PT-056	LOT-MP-080	6.7	KG
LOT-PT-057	LOT-MP-026	12.6	KG
LOT-PT-057	LOT-MP-021	59.8	KG
LOT-PT-058	LOT-MP-064	34.5	KG
LOT-PT-058	LOT-MP-039	12.6	KG
LOT-PT-058	LOT-MP-031	10.2	KG
LOT-PT-058	LOT-MP-027	11.7	KG
LOT-PT-059	LOT-MP-023	10.4	KG
LOT-PT-059	LOT-MP-065	21.8	KG
LOT-PT-060	LOT-MP-015	22	KG
LOT-PT-060	LOT-MP-080	23.6	KG
LOT-PT-060	LOT-MP-030	11.5	KG
LOT-PT-060	LOT-MP-016	12.2	KG
LOT-PT-061	LOT-MP-072	48.7	KG
LOT-PT-062	LOT-MP-066	30.1	KG
LOT-PT-062	LOT-MP-078	46.8	KG
LOT-PT-063	LOT-MP-059	32.6	KG
LOT-PT-063	LOT-MP-015	11	KG
LOT-PT-063	LOT-MP-014	12.6	KG
LOT-PT-063	LOT-MP-079	16.5	KG
LOT-PT-064	LOT-MP-022	74.1	KG
LOT-PT-065	LOT-MP-047	31.6	KG
LOT-PT-065	LOT-MP-021	49.4	KG
LOT-PT-066	LOT-MP-013	14.1	KG
LOT-PT-066	LOT-MP-020	15.4	KG
LOT-PT-066	LOT-MP-047	28.3	KG
LOT-PT-066	LOT-MP-043	29.5	KG
LOT-PT-067	LOT-MP-032	88.4	KG
LOT-PT-068	LOT-MP-044	13	KG
LOT-PT-068	LOT-MP-037	11.1	KG
LOT-PT-068	LOT-MP-065	8.5	KG
LOT-PT-068	LOT-MP-022	3.4	KG
LOT-PT-069	LOT-MP-020	14.5	KG
LOT-PT-069	LOT-MP-068	45	KG
LOT-PT-070	LOT-MP-053	26.8	KG
LOT-PT-070	LOT-MP-059	29	KG
LOT-PT-070	LOT-MP-067	17.3	KG
LOT-PT-070	LOT-MP-047	23	KG
LOT-PT-071	LOT-MP-011	53.7	KG
LOT-PT-072	LOT-MP-022	30.8	KG
LOT-PT-072	LOT-MP-056	20.4	KG
LOT-PT-072	LOT-MP-008	15.4	KG
LOT-PT-072	LOT-MP-051	16.5	KG
LOT-PT-073	LOT-MP-067	98.1	KG
LOT-PT-074	LOT-MP-052	10.3	KG
LOT-PT-074	LOT-MP-071	18.9	KG
LOT-PT-074	LOT-MP-039	21.7	KG
LOT-PT-074	LOT-MP-041	42.7	KG
LOT-PT-075	LOT-MP-052	34.5	KG
LOT-PT-075	LOT-MP-058	40.6	KG
LOT-PT-076	LOT-MP-045	14.3	KG
LOT-PT-076	LOT-MP-052	10.3	KG
LOT-PT-076	LOT-MP-026	6.9	KG
LOT-PT-076	LOT-MP-039	4.4	KG
LOT-PT-077	LOT-MP-067	11.4	KG
LOT-PT-077	LOT-MP-070	38.5	KG
LOT-PT-078	LOT-MP-067	15.2	KG
LOT-PT-078	LOT-MP-044	9	KG
LOT-PT-078	LOT-MP-021	7.4	KG
LOT-PT-079	LOT-MP-031	14.4	KG
LOT-PT-079	LOT-MP-039	11.9	KG
LOT-PT-079	LOT-MP-055	72.8	KG
LOT-PT-080	LOT-MP-034	17.1	KG
LOT-PT-080	LOT-MP-065	10.8	KG
LOT-PT-080	LOT-MP-046	10.8	KG
\.


--
-- Data for Name: lotes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.lotes (codigo_lote, tipo_lote, codigo_producto, codigo_materia, fecha_produccion_recepcion, cantidad_inicial, unidad_codigo, estado) FROM stdin;
LOT-MP-001	MATERIA_PRIMA	\N	ALPACA_ROYAL	2026-05-27 12:11:00	149.9	KG	DISPONIBLE
LOT-MP-002	MATERIA_PRIMA	\N	SEDA	2026-05-27 16:00:00	264	KG	DISPONIBLE
LOT-MP-003	MATERIA_PRIMA	\N	SEDA	2026-05-20 11:33:00	195.6	KG	DISPONIBLE
LOT-MP-004	MATERIA_PRIMA	\N	ALPACA	2026-05-24 15:34:00	103	KG	DISPONIBLE
LOT-MP-005	MATERIA_PRIMA	\N	MERINO	2026-04-14 11:47:00	242.5	KG	DISPONIBLE
LOT-MP-006	MATERIA_PRIMA	\N	ALPACA	2025-06-27 07:24:00	164.1	KG	DISPONIBLE
LOT-MP-007	MATERIA_PRIMA	\N	MEZCLA	2025-12-05 11:11:00	150.3	KG	DISPONIBLE
LOT-MP-008	MATERIA_PRIMA	\N	ALGODON	2026-03-15 17:49:00	176.5	KG	DISPONIBLE
LOT-MP-009	MATERIA_PRIMA	\N	BABY_ALPACA	2025-10-01 14:07:00	58.8	KG	DISPONIBLE
LOT-MP-010	MATERIA_PRIMA	\N	ALGODON	2026-05-26 09:48:00	154	KG	CUARENTENA
LOT-MP-011	MATERIA_PRIMA	\N	ALGODON	2025-11-28 10:32:00	233	KG	DISPONIBLE
LOT-MP-012	MATERIA_PRIMA	\N	ALGODON	2025-07-03 11:22:00	138.4	KG	DISPONIBLE
LOT-MP-013	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-08-02 13:45:00	156.1	KG	RESERVADO
LOT-MP-014	MATERIA_PRIMA	\N	MERINO	2025-10-28 13:39:00	209.9	KG	RESERVADO
LOT-MP-015	MATERIA_PRIMA	\N	MEZCLA	2025-09-05 13:05:00	244	KG	DISPONIBLE
LOT-MP-016	MATERIA_PRIMA	\N	ALPACA	2025-10-26 07:06:00	129.4	KG	DISPONIBLE
LOT-MP-017	MATERIA_PRIMA	\N	BABY_ALPACA	2026-02-10 08:55:00	97.3	KG	DISPONIBLE
LOT-MP-018	MATERIA_PRIMA	\N	BABY_ALPACA	2025-10-29 12:43:00	165.8	KG	DISPONIBLE
LOT-MP-019	MATERIA_PRIMA	\N	MERINO	2025-11-25 12:28:00	280.9	KG	RESERVADO
LOT-MP-020	MATERIA_PRIMA	\N	ALGODON	2025-09-05 07:01:00	200.5	KG	DISPONIBLE
LOT-MP-021	MATERIA_PRIMA	\N	SEDA	2026-04-27 11:26:00	244.6	KG	RESERVADO
LOT-MP-022	MATERIA_PRIMA	\N	MERINO	2026-02-04 15:42:00	116	KG	DISPONIBLE
LOT-MP-023	MATERIA_PRIMA	\N	ALGODON	2026-01-14 13:19:00	168.4	KG	CUARENTENA
LOT-MP-024	MATERIA_PRIMA	\N	MERINO	2025-08-27 18:16:00	56.9	KG	DISPONIBLE
LOT-MP-025	MATERIA_PRIMA	\N	BABY_ALPACA	2026-06-30 06:09:00	155.6	KG	DISPONIBLE
LOT-MP-026	MATERIA_PRIMA	\N	MEZCLA	2026-04-13 08:45:00	99.6	KG	DISPONIBLE
LOT-MP-027	MATERIA_PRIMA	\N	MERINO	2026-05-29 17:57:00	99.9	KG	DISPONIBLE
LOT-MP-028	MATERIA_PRIMA	\N	ALGODON	2025-09-30 07:02:00	242.4	KG	DISPONIBLE
LOT-MP-029	MATERIA_PRIMA	\N	MEZCLA	2025-10-12 11:11:00	180.9	KG	DISPONIBLE
LOT-MP-030	MATERIA_PRIMA	\N	BABY_ALPACA	2026-05-07 11:22:00	177.5	KG	DISPONIBLE
LOT-MP-031	MATERIA_PRIMA	\N	BABY_ALPACA	2025-08-23 14:19:00	124.4	KG	RESERVADO
LOT-MP-032	MATERIA_PRIMA	\N	ALPACA	2026-02-11 18:09:00	277.7	KG	DISPONIBLE
LOT-MP-033	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-06-03 17:34:00	279.8	KG	DISPONIBLE
LOT-MP-034	MATERIA_PRIMA	\N	MERINO	2026-01-29 10:48:00	112.8	KG	DISPONIBLE
LOT-MP-035	MATERIA_PRIMA	\N	MERINO	2026-06-09 13:21:00	206.7	KG	CUARENTENA
LOT-MP-036	MATERIA_PRIMA	\N	ALGODON	2025-06-21 08:43:00	51.4	KG	RESERVADO
LOT-MP-037	MATERIA_PRIMA	\N	MERINO	2025-12-23 15:53:00	52.7	KG	DISPONIBLE
LOT-MP-038	MATERIA_PRIMA	\N	BABY_ALPACA	2025-11-15 06:38:00	144.9	KG	DISPONIBLE
LOT-MP-039	MATERIA_PRIMA	\N	ALGODON	2025-09-22 18:59:00	74.6	KG	RESERVADO
LOT-MP-040	MATERIA_PRIMA	\N	SEDA	2025-07-13 14:54:00	97.8	KG	DISPONIBLE
LOT-MP-041	MATERIA_PRIMA	\N	ALPACA_ROYAL	2026-02-18 12:12:00	209.6	KG	DISPONIBLE
LOT-MP-042	MATERIA_PRIMA	\N	ALPACA_ROYAL	2026-02-17 06:58:00	109	KG	BLOQUEADO
LOT-MP-043	MATERIA_PRIMA	\N	ALGODON	2026-06-02 12:23:00	121.1	KG	DISPONIBLE
LOT-MP-044	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-11-24 11:19:00	124.4	KG	DISPONIBLE
LOT-MP-045	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-09-19 17:56:00	264.8	KG	DISPONIBLE
LOT-MP-046	MATERIA_PRIMA	\N	ALPACA_ROYAL	2026-01-13 10:10:00	227.6	KG	DISPONIBLE
LOT-MP-047	MATERIA_PRIMA	\N	SEDA	2026-06-09 12:08:00	223.8	KG	DISPONIBLE
LOT-MP-048	MATERIA_PRIMA	\N	SEDA	2025-08-13 09:19:00	184.4	KG	DISPONIBLE
LOT-MP-049	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-11-19 07:59:00	296.7	KG	RESERVADO
LOT-MP-050	MATERIA_PRIMA	\N	MERINO	2025-06-04 12:40:00	231.7	KG	DISPONIBLE
LOT-MP-051	MATERIA_PRIMA	\N	MEZCLA	2026-01-23 17:36:00	136.1	KG	CUARENTENA
LOT-MP-052	MATERIA_PRIMA	\N	SEDA	2025-09-04 12:18:00	276.2	KG	DISPONIBLE
LOT-MP-053	MATERIA_PRIMA	\N	MERINO	2026-03-27 10:31:00	157.4	KG	DISPONIBLE
LOT-MP-054	MATERIA_PRIMA	\N	MERINO	2025-06-14 18:00:00	227.2	KG	DISPONIBLE
LOT-MP-055	MATERIA_PRIMA	\N	BABY_ALPACA	2025-08-03 16:42:00	93.5	KG	RESERVADO
LOT-MP-056	MATERIA_PRIMA	\N	MEZCLA	2026-05-19 16:15:00	136.8	KG	RESERVADO
LOT-MP-057	MATERIA_PRIMA	\N	ALPACA	2026-02-08 07:38:00	53.4	KG	DISPONIBLE
LOT-MP-058	MATERIA_PRIMA	\N	ALGODON	2026-03-17 12:55:00	121.3	KG	RESERVADO
LOT-MP-059	MATERIA_PRIMA	\N	MEZCLA	2026-05-22 07:23:00	195.8	KG	RESERVADO
LOT-MP-060	MATERIA_PRIMA	\N	MERINO	2025-10-11 08:37:00	225.2	KG	DISPONIBLE
LOT-MP-061	MATERIA_PRIMA	\N	ALPACA	2026-05-21 08:22:00	60.9	KG	DISPONIBLE
LOT-MP-062	MATERIA_PRIMA	\N	BABY_ALPACA	2026-01-01 16:58:00	34.8	KG	DISPONIBLE
LOT-MP-063	MATERIA_PRIMA	\N	MEZCLA	2026-02-27 16:59:00	33.6	KG	DISPONIBLE
LOT-MP-064	MATERIA_PRIMA	\N	ALPACA	2026-06-27 07:38:00	163.9	KG	DISPONIBLE
LOT-MP-065	MATERIA_PRIMA	\N	SEDA	2025-11-09 16:51:00	66.8	KG	DISPONIBLE
LOT-MP-066	MATERIA_PRIMA	\N	MEZCLA	2025-07-20 14:37:00	96	KG	DISPONIBLE
LOT-MP-067	MATERIA_PRIMA	\N	MEZCLA	2025-08-10 14:18:00	250.5	KG	DISPONIBLE
LOT-MP-068	MATERIA_PRIMA	\N	MEZCLA	2025-11-22 08:06:00	238.1	KG	DISPONIBLE
LOT-MP-069	MATERIA_PRIMA	\N	BABY_ALPACA	2025-09-05 18:57:00	63.3	KG	DISPONIBLE
LOT-MP-070	MATERIA_PRIMA	\N	MERINO	2026-02-28 17:35:00	191.8	KG	RESERVADO
LOT-MP-071	MATERIA_PRIMA	\N	ALGODON	2025-12-31 13:58:00	231.8	KG	DISPONIBLE
LOT-MP-072	MATERIA_PRIMA	\N	ALPACA	2025-06-09 13:22:00	52.6	KG	DISPONIBLE
LOT-MP-073	MATERIA_PRIMA	\N	MEZCLA	2026-01-13 15:33:00	213.5	KG	DISPONIBLE
LOT-MP-074	MATERIA_PRIMA	\N	SEDA	2026-05-30 10:01:00	291.6	KG	DISPONIBLE
LOT-MP-075	MATERIA_PRIMA	\N	ALGODON	2025-08-05 17:09:00	248.1	KG	DISPONIBLE
LOT-MP-076	MATERIA_PRIMA	\N	ALGODON	2025-09-16 08:05:00	83.4	KG	DISPONIBLE
LOT-MP-077	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-07-10 06:49:00	213.4	KG	DISPONIBLE
LOT-MP-078	MATERIA_PRIMA	\N	ALPACA_ROYAL	2025-09-09 07:02:00	232.1	KG	DISPONIBLE
LOT-MP-079	MATERIA_PRIMA	\N	SEDA	2025-07-01 13:07:00	204.7	KG	BLOQUEADO
LOT-MP-080	MATERIA_PRIMA	\N	MEZCLA	2026-05-08 06:48:00	32.1	KG	DISPONIBLE
LOT-PT-001	PRODUCTO_TERMINADO	PRO-004	\N	2026-01-14 15:57:00	46	PIEZA	CUARENTENA
LOT-PT-002	PRODUCTO_TERMINADO	PRO-007	\N	2025-10-15 07:09:00	62	PIEZA	DISPONIBLE
LOT-PT-003	PRODUCTO_TERMINADO	PRO-009	\N	2025-12-22 14:49:00	104	PIEZA	DISPONIBLE
LOT-PT-004	PRODUCTO_TERMINADO	PRO-020	\N	2025-11-04 07:52:00	76	PIEZA	RESERVADO
LOT-PT-005	PRODUCTO_TERMINADO	PRO-019	\N	2026-01-20 17:12:00	18	PIEZA	DESPACHADO
LOT-PT-006	PRODUCTO_TERMINADO	PRO-010	\N	2025-10-03 17:06:00	58	PIEZA	DESPACHADO
LOT-PT-007	PRODUCTO_TERMINADO	PRO-007	\N	2026-04-06 17:37:00	144	PIEZA	RESERVADO
LOT-PT-008	PRODUCTO_TERMINADO	PRO-006	\N	2026-01-01 11:24:00	127	PIEZA	DISPONIBLE
LOT-PT-009	PRODUCTO_TERMINADO	PRO-014	\N	2026-01-25 12:07:00	69	PIEZA	DESPACHADO
LOT-PT-010	PRODUCTO_TERMINADO	PRO-011	\N	2025-11-26 14:08:00	46	PIEZA	RESERVADO
LOT-PT-011	PRODUCTO_TERMINADO	PRO-016	\N	2025-10-21 07:20:00	107	PIEZA	DISPONIBLE
LOT-PT-012	PRODUCTO_TERMINADO	PRO-016	\N	2026-02-23 13:38:00	44	PIEZA	DISPONIBLE
LOT-PT-013	PRODUCTO_TERMINADO	PRO-010	\N	2026-04-27 10:54:00	128	PIEZA	DISPONIBLE
LOT-PT-014	PRODUCTO_TERMINADO	PRO-014	\N	2026-06-01 16:23:00	63	PIEZA	DISPONIBLE
LOT-PT-015	PRODUCTO_TERMINADO	PRO-006	\N	2025-11-23 12:28:00	18	PIEZA	RESERVADO
LOT-PT-016	PRODUCTO_TERMINADO	PRO-017	\N	2025-12-13 12:25:00	36	PIEZA	DISPONIBLE
LOT-PT-017	PRODUCTO_TERMINADO	PRO-019	\N	2025-11-03 11:12:00	41	PIEZA	DISPONIBLE
LOT-PT-018	PRODUCTO_TERMINADO	PRO-011	\N	2026-04-25 07:14:00	66	PIEZA	CUARENTENA
LOT-PT-019	PRODUCTO_TERMINADO	PRO-014	\N	2026-02-17 18:50:00	142	PIEZA	DISPONIBLE
LOT-PT-020	PRODUCTO_TERMINADO	PRO-013	\N	2026-04-26 13:32:00	106	PIEZA	RESERVADO
LOT-PT-021	PRODUCTO_TERMINADO	PRO-009	\N	2025-11-25 07:16:00	52	PIEZA	RESERVADO
LOT-PT-022	PRODUCTO_TERMINADO	PRO-016	\N	2025-12-08 06:06:00	142	PIEZA	DISPONIBLE
LOT-PT-023	PRODUCTO_TERMINADO	PRO-002	\N	2025-10-14 08:24:00	32	PIEZA	RESERVADO
LOT-PT-024	PRODUCTO_TERMINADO	PRO-020	\N	2026-03-05 15:39:00	98	PIEZA	DISPONIBLE
LOT-PT-025	PRODUCTO_TERMINADO	PRO-004	\N	2026-06-10 18:29:00	34	PIEZA	DESPACHADO
LOT-PT-026	PRODUCTO_TERMINADO	PRO-007	\N	2026-06-09 14:16:00	90	PIEZA	RESERVADO
LOT-PT-027	PRODUCTO_TERMINADO	PRO-018	\N	2025-10-10 18:02:00	102	PIEZA	DESPACHADO
LOT-PT-028	PRODUCTO_TERMINADO	PRO-014	\N	2026-05-19 11:54:00	45	PIEZA	DISPONIBLE
LOT-PT-029	PRODUCTO_TERMINADO	PRO-013	\N	2025-10-19 06:11:00	128	PIEZA	RESERVADO
LOT-PT-030	PRODUCTO_TERMINADO	PRO-018	\N	2026-06-09 12:08:00	92	PIEZA	DISPONIBLE
LOT-PT-031	PRODUCTO_TERMINADO	PRO-010	\N	2025-11-26 15:43:00	114	PIEZA	RESERVADO
LOT-PT-032	PRODUCTO_TERMINADO	PRO-016	\N	2025-12-20 14:03:00	135	PIEZA	RESERVADO
LOT-PT-033	PRODUCTO_TERMINADO	PRO-013	\N	2026-04-12 15:43:00	82	PIEZA	RESERVADO
LOT-PT-034	PRODUCTO_TERMINADO	PRO-012	\N	2025-11-01 06:37:00	87	PIEZA	DISPONIBLE
LOT-PT-035	PRODUCTO_TERMINADO	PRO-002	\N	2026-03-28 18:47:00	47	PIEZA	DISPONIBLE
LOT-PT-036	PRODUCTO_TERMINADO	PRO-019	\N	2026-04-13 07:27:00	21	PIEZA	DISPONIBLE
LOT-PT-037	PRODUCTO_TERMINADO	PRO-012	\N	2026-03-29 06:42:00	106	PIEZA	DISPONIBLE
LOT-PT-038	PRODUCTO_TERMINADO	PRO-008	\N	2026-03-09 15:05:00	78	PIEZA	DISPONIBLE
LOT-PT-039	PRODUCTO_TERMINADO	PRO-003	\N	2026-03-22 08:01:00	93	PIEZA	DISPONIBLE
LOT-PT-040	PRODUCTO_TERMINADO	PRO-018	\N	2026-05-24 16:55:00	98	PIEZA	DISPONIBLE
LOT-PT-041	PRODUCTO_TERMINADO	PRO-014	\N	2026-02-14 06:44:00	146	PIEZA	DISPONIBLE
LOT-PT-042	PRODUCTO_TERMINADO	PRO-016	\N	2026-04-12 15:24:00	20	PIEZA	DISPONIBLE
LOT-PT-043	PRODUCTO_TERMINADO	PRO-011	\N	2025-11-21 17:43:00	40	PIEZA	RESERVADO
LOT-PT-044	PRODUCTO_TERMINADO	PRO-007	\N	2026-06-15 18:48:00	101	PIEZA	RESERVADO
LOT-PT-045	PRODUCTO_TERMINADO	PRO-011	\N	2026-03-03 11:27:00	57	PIEZA	CUARENTENA
LOT-PT-046	PRODUCTO_TERMINADO	PRO-007	\N	2026-01-18 10:16:00	142	PIEZA	DISPONIBLE
LOT-PT-047	PRODUCTO_TERMINADO	PRO-002	\N	2026-04-24 18:14:00	91	PIEZA	DESPACHADO
LOT-PT-048	PRODUCTO_TERMINADO	PRO-020	\N	2025-11-18 15:21:00	38	PIEZA	DESPACHADO
LOT-PT-049	PRODUCTO_TERMINADO	PRO-009	\N	2026-06-29 13:27:00	32	PIEZA	DESPACHADO
LOT-PT-050	PRODUCTO_TERMINADO	PRO-007	\N	2026-03-04 14:51:00	103	PIEZA	DISPONIBLE
LOT-PT-051	PRODUCTO_TERMINADO	PRO-010	\N	2026-03-10 09:26:00	125	PIEZA	DESPACHADO
LOT-PT-052	PRODUCTO_TERMINADO	PRO-013	\N	2026-06-21 13:42:00	79	PIEZA	CUARENTENA
LOT-PT-053	PRODUCTO_TERMINADO	PRO-018	\N	2026-06-22 08:36:00	61	PIEZA	DISPONIBLE
LOT-PT-054	PRODUCTO_TERMINADO	PRO-016	\N	2026-02-15 16:34:00	69	PIEZA	RESERVADO
LOT-PT-055	PRODUCTO_TERMINADO	PRO-020	\N	2025-10-31 14:12:00	126	PIEZA	DESPACHADO
LOT-PT-056	PRODUCTO_TERMINADO	PRO-012	\N	2026-02-01 08:47:00	133	PIEZA	DISPONIBLE
LOT-PT-057	PRODUCTO_TERMINADO	PRO-010	\N	2026-03-13 07:40:00	126	PIEZA	DISPONIBLE
LOT-PT-058	PRODUCTO_TERMINADO	PRO-007	\N	2026-02-24 16:10:00	120	PIEZA	DISPONIBLE
LOT-PT-059	PRODUCTO_TERMINADO	PRO-009	\N	2026-01-31 07:09:00	75	PIEZA	DISPONIBLE
LOT-PT-060	PRODUCTO_TERMINADO	PRO-007	\N	2026-03-08 13:31:00	22	PIEZA	DISPONIBLE
LOT-PT-061	PRODUCTO_TERMINADO	PRO-018	\N	2025-10-19 09:10:00	126	PIEZA	DISPONIBLE
LOT-PT-062	PRODUCTO_TERMINADO	PRO-009	\N	2026-02-10 18:51:00	49	PIEZA	DISPONIBLE
LOT-PT-063	PRODUCTO_TERMINADO	PRO-009	\N	2026-06-06 18:01:00	60	PIEZA	DISPONIBLE
LOT-PT-064	PRODUCTO_TERMINADO	PRO-002	\N	2026-03-02 07:57:00	36	PIEZA	DISPONIBLE
LOT-PT-065	PRODUCTO_TERMINADO	PRO-014	\N	2026-04-22 17:53:00	108	PIEZA	DISPONIBLE
LOT-PT-066	PRODUCTO_TERMINADO	PRO-005	\N	2026-06-14 07:33:00	75	PIEZA	DISPONIBLE
LOT-PT-067	PRODUCTO_TERMINADO	PRO-019	\N	2026-06-12 07:15:00	149	PIEZA	DISPONIBLE
LOT-PT-068	PRODUCTO_TERMINADO	PRO-020	\N	2026-03-18 15:47:00	46	PIEZA	DISPONIBLE
LOT-PT-069	PRODUCTO_TERMINADO	PRO-013	\N	2026-01-20 08:06:00	75	PIEZA	DISPONIBLE
LOT-PT-070	PRODUCTO_TERMINADO	PRO-006	\N	2026-05-14 12:16:00	69	PIEZA	DISPONIBLE
LOT-PT-071	PRODUCTO_TERMINADO	PRO-019	\N	2026-07-01 11:44:00	29	PIEZA	RESERVADO
LOT-PT-072	PRODUCTO_TERMINADO	PRO-004	\N	2026-05-05 13:43:00	96	PIEZA	DESPACHADO
LOT-PT-073	PRODUCTO_TERMINADO	PRO-008	\N	2026-04-04 13:45:00	86	PIEZA	DISPONIBLE
LOT-PT-074	PRODUCTO_TERMINADO	PRO-012	\N	2025-10-18 17:42:00	93	PIEZA	DISPONIBLE
LOT-PT-075	PRODUCTO_TERMINADO	PRO-002	\N	2026-04-15 10:40:00	76	PIEZA	DISPONIBLE
LOT-PT-076	PRODUCTO_TERMINADO	PRO-012	\N	2026-01-30 13:24:00	46	PIEZA	DESPACHADO
LOT-PT-077	PRODUCTO_TERMINADO	PRO-001	\N	2026-03-04 07:59:00	115	PIEZA	DISPONIBLE
LOT-PT-078	PRODUCTO_TERMINADO	PRO-008	\N	2025-12-22 13:40:00	91	PIEZA	DISPONIBLE
LOT-PT-079	PRODUCTO_TERMINADO	PRO-011	\N	2026-02-18 07:52:00	119	PIEZA	DISPONIBLE
LOT-PT-080	PRODUCTO_TERMINADO	PRO-016	\N	2026-03-20 17:27:00	135	PIEZA	DISPONIBLE
\.


--
-- Data for Name: materias_primas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.materias_primas (codigo_materia, nombre, unidad_base) FROM stdin;
ALPACA	Alpaca	KG
BABY_ALPACA	Baby Alpaca	KG
MEZCLA	Mezcla	KG
OTRO	Otro	KG
ALPACA_ROYAL	Alpaca Royal	KG
MERINO	Lana Merino	KG
ALGODON	Algodón Pima	KG
SEDA	Seda Peruana	KG
OVINO	Lana Ovina	KG
\.


--
-- Data for Name: monedas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.monedas (codigo, nombre) FROM stdin;
PEN	Sol peruano
USD	Dólar estadounidense
OTRO	Otra moneda
EUR	Euro
GBP	Libra esterlina
JPY	Yen japonés
\.


--
-- Data for Name: movimientos_inventario; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.movimientos_inventario (id_movimiento, fecha_hora, tipo_movimiento, sentido, codigo_lote, codigo_ubicacion, cantidad, unidad_codigo, responsable, referencia) FROM stdin;
1	2025-06-12 11:27:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-078	ALM-MP-02	25.1	KG	TR-012	COM-003
2	2025-10-10 07:07:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-054	ALM-MP-01	16.6	KG	TR-007	\N
3	2025-07-16 08:19:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-070	ALM-MP-01	13.5	KG	TR-027	COM-012
4	2026-06-01 06:19:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-022	ALM-MP-01	9.9	KG	TR-025	COM-021
5	2025-08-01 06:12:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-013	ALM-MP-02	13.6	KG	TR-016	COM-021
6	2025-12-15 07:17:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-077	ALM-CUARENTENA	37.9	KG	TR-004	COM-033
7	2025-12-26 16:14:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-041	ALM-MP-02	24.7	KG	TR-002	COM-005
8	2025-10-05 18:35:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-035	ALM-CUARENTENA	34.1	KG	TR-042	\N
9	2026-04-22 14:13:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-017	ALM-MP-02	5.1	KG	TR-010	COM-029
10	2026-03-03 12:58:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-048	ALM-CUARENTENA	39.3	KG	TR-036	\N
11	2026-04-14 10:41:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-058	ALM-MP-01	48.1	KG	TR-011	COM-030
12	2026-04-03 10:53:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-001	ALM-MP-01	24.6	KG	TR-044	\N
13	2026-02-17 10:02:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-049	ALM-MP-02	11.4	KG	TR-011	\N
14	2025-08-02 08:46:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-069	ALM-CUARENTENA	20.4	KG	TR-036	COM-006
15	2025-11-10 16:21:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-036	ALM-MP-02	47.9	KG	TR-041	COM-033
16	2025-11-12 11:13:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-034	ALM-CUARENTENA	33.5	KG	TR-030	COM-016
17	2025-06-02 15:30:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-077	ALM-MP-02	7.6	KG	TR-001	COM-045
18	2026-05-27 13:48:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-002	ALM-CUARENTENA	44.9	KG	TR-026	COM-036
19	2026-03-03 06:57:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-069	ALM-MP-01	32.9	KG	TR-043	COM-042
20	2025-12-01 12:11:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-057	ALM-CUARENTENA	41.5	KG	TR-045	COM-025
21	2025-09-22 17:01:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-002	ALM-MP-01	22.8	KG	TR-018	COM-013
22	2026-06-03 09:14:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-046	ALM-MP-01	31.6	KG	TR-032	COM-040
23	2025-09-16 06:12:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-047	ALM-MP-01	35.6	KG	TR-041	COM-046
24	2026-02-08 08:35:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-051	ALM-MP-01	28.9	KG	TR-013	\N
25	2026-03-29 08:47:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-073	ALM-CUARENTENA	9.6	KG	TR-005	COM-037
26	2026-02-23 17:50:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-017	ALM-MP-02	42.9	KG	TR-018	\N
27	2026-04-11 10:43:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-025	ALM-CUARENTENA	34.2	KG	TR-036	COM-045
28	2026-04-29 06:54:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-059	ALM-MP-01	32.4	KG	TR-021	\N
29	2026-02-09 11:33:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-056	ALM-MP-02	26.4	KG	TR-003	COM-044
30	2025-11-09 06:25:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-029	ALM-MP-01	27.1	KG	TR-013	COM-027
31	2026-06-13 09:44:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-043	ALM-MP-01	40.6	KG	TR-028	\N
32	2026-04-17 16:06:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-010	ALM-MP-01	16.2	KG	TR-002	COM-022
33	2026-04-17 11:53:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-062	ALM-MP-02	30	KG	TR-017	\N
34	2025-11-18 14:50:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-032	ALM-MP-01	41.8	KG	TR-016	COM-022
35	2026-01-15 15:07:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-010	ALM-CUARENTENA	5.7	KG	TR-006	COM-049
36	2025-08-05 06:58:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-008	ALM-MP-01	4.2	KG	TR-029	COM-045
37	2026-05-13 06:35:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-008	ALM-MP-02	4.2	KG	TR-004	COM-028
38	2025-09-28 15:50:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-038	ALM-MP-02	37.8	KG	TR-043	COM-040
39	2026-04-14 15:06:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-080	ALM-MP-01	40	KG	TR-022	COM-030
40	2025-07-23 06:38:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-004	ALM-MP-02	10.4	KG	TR-046	COM-038
41	2025-08-04 16:32:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-CUARENTENA	45.3	KG	TR-017	COM-013
42	2025-10-03 08:51:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-046	ALM-MP-02	22.8	KG	TR-003	COM-040
43	2026-04-30 18:22:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-008	ALM-MP-01	26.1	KG	TR-020	COM-028
44	2026-04-05 11:18:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-075	ALM-CUARENTENA	24	KG	TR-024	COM-010
45	2025-09-30 14:52:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-002	ALM-CUARENTENA	8.1	KG	TR-036	COM-044
46	2025-09-12 18:04:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-007	ALM-MP-02	32.4	KG	TR-022	COM-013
47	2026-04-04 17:21:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-025	ALM-CUARENTENA	49.1	KG	TR-038	COM-045
48	2025-07-24 13:56:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-073	ALM-MP-02	17.1	KG	TR-003	COM-027
49	2026-05-21 09:29:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-064	ALM-MP-01	32.3	KG	TR-040	\N
50	2025-11-17 18:47:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-028	ALM-MP-01	47.7	KG	TR-025	COM-050
51	2025-07-08 11:01:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-027	ALM-MP-02	18.8	KG	TR-036	COM-001
52	2026-06-27 11:02:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-015	ALM-MP-01	31.9	KG	TR-002	COM-013
53	2026-06-04 08:21:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-026	ALM-MP-01	44.4	KG	TR-036	COM-015
54	2025-07-22 06:53:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-032	ALM-MP-01	42.3	KG	TR-044	COM-012
55	2025-09-16 10:29:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-018	ALM-MP-02	17.6	KG	TR-016	COM-008
56	2026-04-16 12:56:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-048	ALM-MP-02	48.9	KG	TR-046	COM-034
57	2025-09-07 14:24:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-MP-01	40	KG	TR-045	COM-009
58	2025-06-24 18:39:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-048	ALM-MP-02	13	KG	TR-038	COM-041
59	2025-06-28 16:50:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-025	ALM-CUARENTENA	17.1	KG	TR-018	COM-010
60	2025-09-16 17:05:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-017	ALM-CUARENTENA	44.4	KG	TR-031	\N
61	2026-04-27 18:32:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-079	ALM-MP-01	37.8	KG	TR-024	COM-025
62	2026-02-25 17:30:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-064	ALM-CUARENTENA	35.9	KG	TR-046	COM-021
63	2026-03-26 16:02:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-064	ALM-MP-02	32.3	KG	TR-014	COM-026
64	2025-11-04 12:56:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-029	ALM-MP-01	20.4	KG	TR-025	COM-016
65	2026-03-09 07:08:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-074	ALM-MP-01	19.3	KG	TR-006	\N
66	2026-01-25 14:39:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-038	ALM-MP-02	29.6	KG	TR-022	COM-015
67	2026-02-10 11:17:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-055	ALM-MP-02	19	KG	TR-025	COM-027
68	2025-12-01 07:18:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-004	ALM-MP-01	32.6	KG	TR-033	COM-017
69	2025-07-21 07:04:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-066	ALM-CUARENTENA	46.4	KG	TR-024	COM-018
70	2025-10-07 10:47:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-005	ALM-CUARENTENA	34.1	KG	TR-044	COM-013
71	2026-06-21 17:47:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-036	ALM-MP-01	49.9	KG	TR-035	COM-009
72	2025-12-24 12:52:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-034	ALM-MP-01	41.3	KG	TR-038	COM-019
73	2025-12-21 09:14:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-002	ALM-MP-02	47.6	KG	TR-047	COM-049
74	2026-06-23 13:46:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-027	ALM-MP-02	39.5	KG	TR-030	COM-038
75	2026-05-24 12:13:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-044	ALM-MP-01	22	KG	TR-029	COM-013
76	2025-08-05 10:47:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-058	ALM-CUARENTENA	29.3	KG	TR-001	COM-009
77	2026-01-01 12:43:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-064	ALM-CUARENTENA	17.7	KG	TR-026	\N
78	2025-06-17 08:09:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-069	ALM-MP-02	28.8	KG	TR-022	COM-002
79	2025-12-18 12:13:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-073	ALM-CUARENTENA	29.1	KG	TR-026	COM-039
80	2026-03-19 13:40:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-CUARENTENA	6.3	KG	TR-020	COM-031
81	2026-05-19 15:31:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-012	ALM-MP-01	9.7	KG	TR-002	COM-036
82	2025-09-28 10:42:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-024	ALM-MP-01	14.9	KG	TR-034	COM-025
83	2025-11-15 12:25:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-MP-02	1.5	KG	TR-011	COM-034
84	2025-12-17 09:08:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-015	ALM-MP-01	37.4	KG	TR-014	COM-031
85	2025-08-21 15:36:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-040	ALM-MP-02	33.6	KG	TR-020	\N
86	2025-09-12 06:09:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-076	ALM-MP-01	23.5	KG	TR-029	COM-044
87	2026-03-19 13:29:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-MP-02	26.8	KG	TR-030	COM-016
88	2026-01-20 11:44:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-074	ALM-MP-01	32.7	KG	TR-046	COM-019
89	2025-08-31 15:46:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-039	ALM-MP-02	21.3	KG	TR-028	COM-012
90	2026-03-19 07:25:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-059	ALM-MP-02	10	KG	TR-045	\N
91	2026-04-18 14:18:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-006	ALM-MP-01	8.7	KG	TR-043	\N
92	2025-12-28 18:35:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-CUARENTENA	45.5	KG	TR-008	COM-014
93	2025-11-14 12:28:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-048	ALM-MP-01	38.6	KG	TR-011	COM-033
94	2026-04-24 17:43:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-033	ALM-MP-01	2.3	KG	TR-048	COM-030
95	2025-12-21 06:00:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-060	ALM-MP-02	42.9	KG	TR-017	COM-026
96	2026-06-19 13:31:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-015	ALM-CUARENTENA	17	KG	TR-030	\N
97	2026-01-11 08:30:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-MP-01	36	KG	TR-018	COM-016
98	2025-08-30 10:07:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-021	ALM-MP-01	30.7	KG	TR-035	\N
99	2025-10-18 08:28:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-051	ALM-MP-01	1.5	KG	TR-023	COM-049
100	2026-01-13 17:03:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-023	ALM-MP-01	27.1	KG	TR-041	COM-044
101	2025-12-17 17:19:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-067	ALM-CUARENTENA	45	KG	TR-029	COM-043
102	2025-09-12 09:23:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-007	ALM-CUARENTENA	19.5	KG	TR-016	COM-050
103	2025-11-20 09:43:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-026	ALM-MP-01	49.5	KG	TR-043	COM-002
104	2026-05-07 08:46:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-MP-01	5.7	KG	TR-011	\N
105	2026-04-17 09:39:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-006	ALM-MP-02	16.8	KG	TR-014	COM-021
106	2025-09-18 07:22:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-070	ALM-MP-02	6.9	KG	TR-021	\N
107	2025-09-17 13:14:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-023	ALM-MP-01	1.6	KG	TR-005	COM-021
108	2025-09-20 12:19:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-036	ALM-CUARENTENA	4.3	KG	TR-039	COM-003
109	2025-07-19 15:20:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-064	ALM-MP-01	9.4	KG	TR-041	COM-037
110	2025-08-08 11:11:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-050	ALM-CUARENTENA	38.8	KG	TR-041	\N
111	2026-03-27 13:24:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-041	ALM-CUARENTENA	1.9	KG	TR-033	COM-022
112	2026-04-12 18:57:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-030	ALM-CUARENTENA	12.4	KG	TR-008	COM-001
113	2025-07-11 06:08:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-040	ALM-MP-01	12.9	KG	TR-024	COM-049
114	2025-06-20 09:59:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-064	ALM-MP-02	11	KG	TR-047	COM-025
115	2025-11-10 16:50:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-077	ALM-MP-02	7.6	KG	TR-003	COM-022
116	2025-09-26 17:21:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-067	ALM-MP-02	37.8	KG	TR-022	COM-019
117	2026-05-18 17:46:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-032	ALM-MP-01	49.4	KG	TR-015	COM-043
118	2025-06-04 07:55:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-078	ALM-MP-02	22.7	KG	TR-032	COM-012
119	2025-08-04 07:11:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-009	ALM-MP-01	47	KG	TR-038	COM-010
120	2026-01-26 10:10:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-071	ALM-MP-01	21.9	KG	TR-047	COM-006
121	2025-10-25 15:28:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-026	ALM-MP-01	13.2	KG	TR-041	COM-039
122	2025-12-02 12:24:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-026	ALM-MP-02	24.6	KG	TR-011	\N
123	2026-06-25 08:52:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-061	ALM-MP-02	37	KG	TR-031	COM-040
124	2025-11-01 15:34:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-003	ALM-MP-02	38.2	KG	TR-010	COM-006
125	2026-01-19 10:24:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-071	ALM-CUARENTENA	23.7	KG	TR-036	COM-025
126	2025-09-09 08:58:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-078	ALM-MP-02	36	KG	TR-013	COM-009
127	2025-12-09 13:25:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-001	ALM-MP-01	36.8	KG	TR-027	\N
128	2026-03-29 07:26:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-051	ALM-CUARENTENA	16.1	KG	TR-003	COM-032
129	2026-06-26 12:16:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-016	ALM-MP-02	9	KG	TR-047	\N
130	2026-05-23 06:41:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-045	ALM-CUARENTENA	34.7	KG	TR-025	COM-041
131	2025-12-03 16:45:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-055	ALM-CUARENTENA	2.7	KG	TR-044	COM-031
132	2026-01-20 16:09:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-004	ALM-CUARENTENA	13.8	KG	TR-017	COM-010
133	2025-06-07 07:49:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-032	ALM-CUARENTENA	42.2	KG	TR-006	COM-043
134	2025-09-05 12:10:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-050	ALM-MP-02	26.4	KG	TR-028	COM-006
135	2025-12-13 15:19:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-033	ALM-CUARENTENA	33.3	KG	TR-047	COM-035
136	2026-03-21 18:51:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-053	ALM-CUARENTENA	6.4	KG	TR-023	\N
137	2025-11-05 06:10:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-019	ALM-MP-02	20.5	KG	TR-032	COM-048
138	2025-12-31 16:18:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-001	ALM-MP-01	21.5	KG	TR-047	COM-045
139	2025-09-10 13:11:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-056	ALM-MP-01	35.5	KG	TR-033	COM-012
140	2025-07-01 17:11:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-015	ALM-MP-02	10.1	KG	TR-013	COM-014
141	2026-04-22 08:05:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-034	ALM-MP-02	6.4	KG	TR-019	COM-040
142	2026-03-27 09:30:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-011	ALM-MP-02	17.8	KG	TR-032	COM-005
143	2026-05-07 15:50:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-013	ALM-MP-01	47.8	KG	TR-003	COM-049
144	2026-02-22 18:17:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-013	ALM-MP-01	19.4	KG	TR-032	COM-001
145	2025-11-23 11:52:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-061	ALM-MP-02	19.2	KG	TR-016	COM-022
146	2025-11-30 11:51:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-047	ALM-CUARENTENA	3.8	KG	TR-007	COM-040
147	2025-08-11 06:38:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-001	ALM-MP-02	20.7	KG	TR-008	\N
148	2025-10-06 11:28:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-068	ALM-MP-02	37.8	KG	TR-040	\N
149	2026-04-23 11:01:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-061	ALM-CUARENTENA	1.2	KG	TR-041	COM-013
150	2026-05-14 13:14:00	RECEPCION_COMPRA	ENTRADA	LOT-MP-047	ALM-MP-01	37.1	KG	TR-039	\N
151	2026-01-30 16:54:00	PRODUCCION	ENTRADA	LOT-PT-063	ALM-PT-02	35.5	PIEZA	TR-045	\N
152	2025-09-08 17:09:00	REUBICACION	ENTRADA	LOT-PT-013	ALM-EXP	30.1	PIEZA	TR-034	\N
153	2025-07-15 10:53:00	PRODUCCION	ENTRADA	LOT-PT-074	ALM-EXP	13.7	PIEZA	TR-044	\N
154	2025-07-30 13:42:00	ETIQUETADO	ENTRADA	LOT-PT-071	ALM-PT-02	89.7	PIEZA	TR-035	\N
155	2026-05-04 17:05:00	ETIQUETADO	ENTRADA	LOT-PT-031	ALM-PT-01	17.9	PIEZA	TR-007	\N
156	2025-11-15 12:49:00	PRODUCCION	ENTRADA	LOT-PT-056	ALM-EXP	16.9	PIEZA	TR-018	\N
157	2026-05-10 07:42:00	EMPAQUE	ENTRADA	LOT-PT-029	ALM-EXP	66.9	PIEZA	TR-009	\N
158	2026-05-21 11:55:00	REUBICACION	ENTRADA	LOT-PT-069	ALM-EXP	10	PIEZA	TR-015	\N
159	2025-12-11 17:47:00	PRODUCCION	ENTRADA	LOT-PT-074	ALM-EXP	64.8	PIEZA	TR-048	\N
160	2025-09-23 10:07:00	REUBICACION	ENTRADA	LOT-PT-049	ALM-EXP	81	PIEZA	TR-019	\N
161	2026-03-31 09:47:00	PRODUCCION	ENTRADA	LOT-PT-012	ALM-PT-01	34.7	PIEZA	TR-008	\N
162	2025-12-12 15:47:00	ETIQUETADO	ENTRADA	LOT-PT-074	ALM-PT-02	85.5	PIEZA	TR-001	\N
163	2026-01-03 11:49:00	ETIQUETADO	ENTRADA	LOT-PT-040	ALM-PT-01	84.9	PIEZA	TR-024	\N
164	2025-06-05 14:54:00	ETIQUETADO	ENTRADA	LOT-PT-017	ALM-EXP	11.6	PIEZA	TR-030	\N
165	2026-02-11 16:29:00	EMPAQUE	ENTRADA	LOT-PT-041	ALM-PT-01	83.9	PIEZA	TR-010	\N
166	2026-05-26 06:38:00	ETIQUETADO	ENTRADA	LOT-PT-077	ALM-PT-02	75	PIEZA	TR-021	\N
167	2026-05-28 15:30:00	PRODUCCION	ENTRADA	LOT-PT-040	ALM-EXP	28.1	PIEZA	TR-041	\N
168	2025-12-10 06:51:00	EMPAQUE	ENTRADA	LOT-PT-028	ALM-PT-02	70.7	PIEZA	TR-022	\N
169	2025-09-24 17:47:00	ETIQUETADO	ENTRADA	LOT-PT-020	ALM-EXP	85	PIEZA	TR-004	\N
170	2026-05-04 08:01:00	REUBICACION	ENTRADA	LOT-PT-023	ALM-PT-02	30.6	PIEZA	TR-036	\N
171	2025-11-26 18:25:00	REUBICACION	ENTRADA	LOT-PT-051	ALM-PT-02	68.1	PIEZA	TR-026	\N
172	2025-09-08 17:54:00	EMPAQUE	ENTRADA	LOT-PT-010	ALM-EXP	29	PIEZA	TR-036	\N
173	2026-03-25 18:03:00	ETIQUETADO	ENTRADA	LOT-PT-051	ALM-PT-01	33	PIEZA	TR-046	\N
174	2026-01-13 17:30:00	ETIQUETADO	ENTRADA	LOT-PT-039	ALM-PT-02	58.1	PIEZA	TR-019	\N
175	2025-09-09 17:41:00	ETIQUETADO	ENTRADA	LOT-PT-019	ALM-PT-01	80.6	PIEZA	TR-001	\N
176	2025-08-15 12:27:00	PRODUCCION	ENTRADA	LOT-PT-047	ALM-EXP	68.2	PIEZA	TR-044	\N
177	2026-01-29 08:03:00	PRODUCCION	ENTRADA	LOT-PT-022	ALM-PT-01	36.2	PIEZA	TR-008	\N
178	2025-08-16 16:46:00	EMPAQUE	ENTRADA	LOT-PT-066	ALM-EXP	59.7	PIEZA	TR-026	\N
179	2026-02-06 10:44:00	PRODUCCION	ENTRADA	LOT-PT-032	ALM-PT-01	24.8	PIEZA	TR-039	\N
180	2026-05-10 16:05:00	REUBICACION	ENTRADA	LOT-PT-023	ALM-EXP	77.8	PIEZA	TR-030	\N
181	2025-08-01 07:05:00	REUBICACION	ENTRADA	LOT-PT-049	ALM-PT-02	37.4	PIEZA	TR-008	\N
182	2026-03-21 15:30:00	ETIQUETADO	ENTRADA	LOT-PT-063	ALM-EXP	3.3	PIEZA	TR-018	\N
183	2026-04-27 17:27:00	ETIQUETADO	ENTRADA	LOT-PT-013	ALM-EXP	39	PIEZA	TR-020	\N
184	2026-06-01 18:34:00	PRODUCCION	ENTRADA	LOT-PT-074	ALM-PT-01	33.2	PIEZA	TR-012	\N
185	2026-03-02 18:51:00	PRODUCCION	ENTRADA	LOT-PT-052	ALM-EXP	40	PIEZA	TR-034	\N
186	2025-09-15 16:57:00	PRODUCCION	ENTRADA	LOT-PT-063	ALM-PT-01	75.6	PIEZA	TR-008	\N
187	2026-01-15 18:20:00	ETIQUETADO	ENTRADA	LOT-PT-024	ALM-EXP	1.5	PIEZA	TR-008	\N
188	2025-07-15 14:16:00	ETIQUETADO	ENTRADA	LOT-PT-006	ALM-PT-01	65.6	PIEZA	TR-003	\N
189	2026-03-06 08:27:00	EMPAQUE	ENTRADA	LOT-PT-011	ALM-PT-01	37	PIEZA	TR-043	\N
190	2026-02-21 18:18:00	EMPAQUE	ENTRADA	LOT-PT-001	ALM-PT-01	5.6	PIEZA	TR-043	\N
191	2026-05-22 11:33:00	ETIQUETADO	ENTRADA	LOT-PT-069	ALM-PT-02	58.1	PIEZA	TR-023	\N
192	2026-05-06 06:15:00	ETIQUETADO	ENTRADA	LOT-PT-078	ALM-EXP	69.1	PIEZA	TR-003	\N
193	2025-09-19 08:38:00	EMPAQUE	ENTRADA	LOT-PT-025	ALM-PT-01	85.8	PIEZA	TR-036	\N
194	2026-06-09 15:27:00	EMPAQUE	ENTRADA	LOT-PT-028	ALM-EXP	28.5	PIEZA	TR-005	\N
195	2025-08-23 12:29:00	EMPAQUE	ENTRADA	LOT-PT-071	ALM-PT-02	38.8	PIEZA	TR-006	\N
196	2025-08-13 14:13:00	REUBICACION	ENTRADA	LOT-PT-033	ALM-EXP	94.1	PIEZA	TR-005	\N
197	2026-03-16 16:41:00	ETIQUETADO	ENTRADA	LOT-PT-035	ALM-EXP	71.7	PIEZA	TR-033	\N
198	2025-11-09 18:27:00	REUBICACION	ENTRADA	LOT-PT-078	ALM-PT-01	82.3	PIEZA	TR-025	\N
199	2025-08-03 14:07:00	ETIQUETADO	ENTRADA	LOT-PT-004	ALM-EXP	8.7	PIEZA	TR-044	\N
200	2025-07-16 11:58:00	PRODUCCION	ENTRADA	LOT-PT-071	ALM-PT-02	33.6	PIEZA	TR-022	\N
201	2025-07-21 12:14:00	ETIQUETADO	ENTRADA	LOT-PT-035	ALM-PT-01	28.1	PIEZA	TR-025	\N
202	2025-11-04 15:52:00	ETIQUETADO	ENTRADA	LOT-PT-014	ALM-PT-01	53.1	PIEZA	TR-032	\N
203	2025-10-23 14:17:00	EMPAQUE	ENTRADA	LOT-PT-013	ALM-EXP	70.3	PIEZA	TR-039	\N
204	2026-06-20 12:11:00	ETIQUETADO	ENTRADA	LOT-PT-013	ALM-PT-01	32.5	PIEZA	TR-023	\N
205	2025-08-05 10:00:00	REUBICACION	ENTRADA	LOT-PT-069	ALM-EXP	48.2	PIEZA	TR-044	\N
206	2025-08-13 12:36:00	ETIQUETADO	ENTRADA	LOT-PT-066	ALM-EXP	66.1	PIEZA	TR-048	\N
207	2025-10-06 16:38:00	EMPAQUE	ENTRADA	LOT-PT-035	ALM-PT-01	71	PIEZA	TR-027	\N
208	2026-01-26 14:18:00	REUBICACION	ENTRADA	LOT-PT-059	ALM-PT-01	98.6	PIEZA	TR-018	\N
209	2025-07-15 10:26:00	ETIQUETADO	ENTRADA	LOT-PT-055	ALM-EXP	31.2	PIEZA	TR-021	\N
210	2025-10-01 07:10:00	PRODUCCION	ENTRADA	LOT-PT-012	ALM-EXP	8.6	PIEZA	TR-037	\N
211	2026-02-08 18:55:00	EMPAQUE	ENTRADA	LOT-PT-008	ALM-PT-01	55.9	PIEZA	TR-001	\N
212	2026-02-19 16:43:00	ETIQUETADO	ENTRADA	LOT-PT-055	ALM-EXP	48.5	PIEZA	TR-035	\N
213	2026-06-17 06:45:00	PRODUCCION	ENTRADA	LOT-PT-016	ALM-PT-02	62	PIEZA	TR-028	\N
214	2026-06-14 16:58:00	EMPAQUE	ENTRADA	LOT-PT-069	ALM-EXP	25.2	PIEZA	TR-034	\N
215	2026-05-12 18:33:00	REUBICACION	ENTRADA	LOT-PT-078	ALM-PT-01	96.5	PIEZA	TR-015	\N
216	2026-02-19 11:03:00	EMPAQUE	ENTRADA	LOT-PT-023	ALM-PT-01	84.1	PIEZA	TR-028	\N
217	2025-07-28 11:58:00	ETIQUETADO	ENTRADA	LOT-PT-064	ALM-PT-02	38	PIEZA	TR-044	\N
218	2026-02-03 10:16:00	PRODUCCION	ENTRADA	LOT-PT-032	ALM-EXP	29.7	PIEZA	TR-014	\N
219	2025-11-04 16:32:00	REUBICACION	ENTRADA	LOT-PT-001	ALM-EXP	22.5	PIEZA	TR-003	\N
220	2025-06-04 15:29:00	REUBICACION	ENTRADA	LOT-PT-060	ALM-EXP	6.7	PIEZA	TR-022	\N
221	2026-06-05 08:25:00	DESPACHO	SALIDA	LOT-PT-039	ALM-PT-02	35.6	PIEZA	TR-023	PED-002
222	2026-02-26 14:57:00	TRASLADO	SALIDA	LOT-PT-002	ALM-PT-01	20.6	PIEZA	TR-010	PED-126
223	2026-05-03 10:14:00	TRASLADO	SALIDA	LOT-PT-053	ALM-PT-01	16.4	PIEZA	TR-031	PED-002
224	2025-09-02 14:51:00	TRASLADO	SALIDA	LOT-PT-051	ALM-PT-02	43.4	PIEZA	TR-018	PED-094
225	2025-11-29 17:27:00	DEVOLUCION	SALIDA	LOT-PT-014	ALM-PT-02	17	PIEZA	TR-001	PED-113
226	2025-06-21 08:25:00	DESPACHO	SALIDA	LOT-PT-046	ALM-EXP	19.8	PIEZA	TR-027	PED-029
227	2026-02-01 16:17:00	DESPACHO	SALIDA	LOT-PT-043	ALM-PT-01	20.7	PIEZA	TR-008	PED-171
228	2026-06-01 08:20:00	DEVOLUCION	SALIDA	LOT-PT-054	ALM-PT-02	80.2	PIEZA	TR-026	PED-127
229	2025-07-26 18:01:00	DEVOLUCION	SALIDA	LOT-PT-065	ALM-EXP	14	PIEZA	TR-009	PED-100
230	2025-09-30 06:43:00	DEVOLUCION	SALIDA	LOT-PT-020	ALM-PT-02	77	PIEZA	TR-022	PED-004
231	2025-10-27 10:31:00	DEVOLUCION	SALIDA	LOT-PT-055	ALM-EXP	44	PIEZA	TR-006	PED-003
232	2025-09-04 09:17:00	DEVOLUCION	SALIDA	LOT-PT-055	ALM-PT-01	73.2	PIEZA	TR-008	PED-040
233	2025-09-10 13:45:00	DESPACHO	SALIDA	LOT-PT-034	ALM-EXP	82.2	PIEZA	TR-007	PED-171
234	2026-03-30 16:40:00	DESPACHO	SALIDA	LOT-PT-065	ALM-EXP	99.3	PIEZA	TR-010	PED-049
235	2025-09-07 08:27:00	DESPACHO	SALIDA	LOT-PT-030	ALM-PT-01	4.8	PIEZA	TR-002	PED-103
236	2026-02-24 10:44:00	DESPACHO	SALIDA	LOT-PT-079	ALM-PT-01	38.7	PIEZA	TR-041	PED-014
237	2026-02-17 12:41:00	TRASLADO	SALIDA	LOT-PT-030	ALM-PT-01	48.4	PIEZA	TR-004	PED-110
238	2025-11-27 17:26:00	TRASLADO	SALIDA	LOT-PT-039	ALM-PT-01	28.8	PIEZA	TR-016	PED-094
239	2026-05-05 17:20:00	DESPACHO	SALIDA	LOT-PT-041	ALM-PT-01	1.1	PIEZA	TR-014	PED-011
240	2025-09-03 10:31:00	TRASLADO	SALIDA	LOT-PT-037	ALM-PT-02	11	PIEZA	TR-024	PED-156
241	2026-05-16 14:49:00	DESPACHO	SALIDA	LOT-PT-043	ALM-PT-02	67.2	PIEZA	TR-009	PED-025
242	2026-03-29 14:38:00	DEVOLUCION	SALIDA	LOT-PT-043	ALM-PT-02	74.6	PIEZA	TR-024	PED-093
243	2025-07-15 07:08:00	TRASLADO	SALIDA	LOT-PT-031	ALM-EXP	58.8	PIEZA	TR-041	PED-054
244	2026-05-02 09:12:00	DESPACHO	SALIDA	LOT-PT-078	ALM-PT-01	96.9	PIEZA	TR-046	PED-151
245	2025-11-02 17:30:00	DESPACHO	SALIDA	LOT-PT-058	ALM-PT-01	62.3	PIEZA	TR-013	PED-140
246	2026-01-01 14:45:00	DESPACHO	SALIDA	LOT-PT-069	ALM-EXP	13.7	PIEZA	TR-017	PED-012
247	2025-07-31 12:04:00	TRASLADO	SALIDA	LOT-PT-072	ALM-PT-02	63.4	PIEZA	TR-031	PED-115
248	2025-10-19 17:08:00	DEVOLUCION	SALIDA	LOT-PT-054	ALM-EXP	17.5	PIEZA	TR-019	PED-006
249	2025-12-21 13:43:00	DESPACHO	SALIDA	LOT-PT-006	ALM-EXP	19.8	PIEZA	TR-035	PED-178
250	2025-12-14 14:49:00	DESPACHO	SALIDA	LOT-PT-066	ALM-PT-01	75.3	PIEZA	TR-025	PED-113
251	2025-08-21 15:13:00	TRASLADO	SALIDA	LOT-PT-052	ALM-EXP	19.2	PIEZA	TR-038	PED-053
252	2026-02-24 10:19:00	TRASLADO	SALIDA	LOT-PT-002	ALM-EXP	71.1	PIEZA	TR-015	PED-129
253	2025-09-23 06:34:00	TRASLADO	SALIDA	LOT-PT-038	ALM-EXP	12.8	PIEZA	TR-016	PED-142
254	2025-10-21 08:17:00	DEVOLUCION	SALIDA	LOT-PT-038	ALM-PT-01	94.3	PIEZA	TR-004	PED-038
255	2025-11-25 16:38:00	DEVOLUCION	SALIDA	LOT-PT-032	ALM-PT-01	1.1	PIEZA	TR-024	PED-030
256	2025-08-08 12:57:00	DEVOLUCION	SALIDA	LOT-PT-042	ALM-PT-01	27.1	PIEZA	TR-040	PED-141
257	2025-11-30 09:46:00	DESPACHO	SALIDA	LOT-PT-038	ALM-PT-02	81.8	PIEZA	TR-018	PED-161
258	2026-03-26 07:46:00	DESPACHO	SALIDA	LOT-PT-023	ALM-PT-02	66.1	PIEZA	TR-048	PED-138
259	2026-03-10 09:52:00	TRASLADO	SALIDA	LOT-PT-049	ALM-EXP	63.8	PIEZA	TR-029	PED-161
260	2026-06-21 12:09:00	TRASLADO	SALIDA	LOT-PT-029	ALM-PT-02	58.6	PIEZA	TR-029	PED-053
261	2026-02-01 07:31:00	DEVOLUCION	SALIDA	LOT-PT-030	ALM-EXP	37.5	PIEZA	TR-012	PED-112
262	2026-06-09 08:41:00	DESPACHO	SALIDA	LOT-PT-059	ALM-PT-01	57.4	PIEZA	TR-019	PED-049
263	2026-05-18 15:12:00	DESPACHO	SALIDA	LOT-PT-003	ALM-PT-02	81.9	PIEZA	TR-005	PED-046
264	2026-04-27 12:06:00	TRASLADO	SALIDA	LOT-PT-019	ALM-PT-01	46	PIEZA	TR-047	PED-063
265	2026-04-05 07:24:00	DEVOLUCION	SALIDA	LOT-PT-068	ALM-PT-01	81	PIEZA	TR-025	PED-193
266	2025-06-23 08:15:00	DESPACHO	SALIDA	LOT-PT-003	ALM-PT-01	83.2	PIEZA	TR-006	PED-196
267	2025-06-05 18:06:00	DEVOLUCION	SALIDA	LOT-PT-035	ALM-PT-01	2.3	PIEZA	TR-035	PED-154
268	2026-06-24 15:57:00	DESPACHO	SALIDA	LOT-PT-044	ALM-EXP	14.8	PIEZA	TR-029	PED-052
269	2025-06-29 14:44:00	TRASLADO	SALIDA	LOT-PT-021	ALM-PT-02	16.3	PIEZA	TR-018	PED-123
270	2025-10-30 07:32:00	DESPACHO	SALIDA	LOT-PT-070	ALM-PT-01	11.2	PIEZA	TR-027	PED-012
271	2025-12-15 08:22:00	DESPACHO	SALIDA	LOT-PT-019	ALM-PT-01	23.4	PIEZA	TR-042	PED-007
272	2026-06-02 07:31:00	DEVOLUCION	SALIDA	LOT-PT-037	ALM-PT-01	69	PIEZA	TR-011	PED-099
273	2026-04-12 11:07:00	DESPACHO	SALIDA	LOT-PT-015	ALM-PT-01	36.4	PIEZA	TR-024	PED-073
274	2026-02-27 11:38:00	DEVOLUCION	SALIDA	LOT-PT-011	ALM-PT-01	18.6	PIEZA	TR-012	PED-039
275	2025-10-25 11:56:00	DEVOLUCION	SALIDA	LOT-PT-055	ALM-PT-01	30.9	PIEZA	TR-007	PED-176
276	2026-05-31 18:04:00	DEVOLUCION	SALIDA	LOT-PT-035	ALM-PT-02	93.4	PIEZA	TR-001	PED-095
277	2026-01-15 17:50:00	DESPACHO	SALIDA	LOT-PT-020	ALM-EXP	15.6	PIEZA	TR-031	PED-082
278	2025-10-21 08:05:00	DEVOLUCION	SALIDA	LOT-PT-009	ALM-PT-01	96	PIEZA	TR-021	PED-110
279	2026-01-04 13:44:00	TRASLADO	SALIDA	LOT-PT-017	ALM-PT-01	32.6	PIEZA	TR-027	PED-091
280	2026-05-01 09:24:00	TRASLADO	SALIDA	LOT-PT-078	ALM-EXP	80.4	PIEZA	TR-027	PED-036
281	2026-03-02 09:24:00	DEVOLUCION	SALIDA	LOT-PT-071	ALM-PT-02	49.8	PIEZA	TR-006	PED-137
282	2026-05-22 18:47:00	TRASLADO	SALIDA	LOT-PT-075	ALM-EXP	58.2	PIEZA	TR-015	PED-135
283	2025-06-09 11:35:00	TRASLADO	SALIDA	LOT-PT-012	ALM-PT-01	21.1	PIEZA	TR-031	PED-001
284	2025-08-11 10:29:00	DESPACHO	SALIDA	LOT-PT-018	ALM-PT-01	36.7	PIEZA	TR-010	PED-090
285	2025-06-29 17:08:00	DESPACHO	SALIDA	LOT-PT-071	ALM-PT-02	83	PIEZA	TR-008	PED-054
286	2026-01-04 11:03:00	DEVOLUCION	SALIDA	LOT-PT-019	ALM-PT-02	69.9	PIEZA	TR-045	PED-007
287	2026-04-01 08:01:00	DEVOLUCION	SALIDA	LOT-PT-014	ALM-EXP	48.2	PIEZA	TR-010	PED-019
288	2026-03-19 12:09:00	DESPACHO	SALIDA	LOT-PT-047	ALM-PT-01	8.6	PIEZA	TR-012	PED-063
289	2025-11-01 13:26:00	DESPACHO	SALIDA	LOT-PT-061	ALM-EXP	53.2	PIEZA	TR-047	PED-192
290	2025-07-27 08:03:00	DEVOLUCION	SALIDA	LOT-PT-044	ALM-PT-02	2.3	PIEZA	TR-042	PED-178
291	2025-12-20 12:43:00	DESPACHO	SALIDA	LOT-PT-005	ALM-EXP	16.9	PIEZA	TR-030	PED-129
292	2026-05-30 09:27:00	TRASLADO	SALIDA	LOT-PT-071	ALM-EXP	50.7	PIEZA	TR-011	PED-147
293	2025-08-04 17:13:00	DEVOLUCION	SALIDA	LOT-PT-035	ALM-PT-01	97.8	PIEZA	TR-026	PED-097
294	2026-06-17 14:38:00	DESPACHO	SALIDA	LOT-PT-080	ALM-PT-01	19.2	PIEZA	TR-005	PED-101
295	2025-12-12 08:03:00	TRASLADO	SALIDA	LOT-PT-060	ALM-PT-02	64.5	PIEZA	TR-024	PED-168
296	2025-12-03 15:49:00	TRASLADO	SALIDA	LOT-PT-055	ALM-PT-01	11.3	PIEZA	TR-022	PED-028
297	2025-07-04 09:38:00	TRASLADO	SALIDA	LOT-PT-004	ALM-PT-01	54.6	PIEZA	TR-001	PED-042
298	2025-06-17 09:17:00	DEVOLUCION	SALIDA	LOT-PT-040	ALM-PT-01	64.2	PIEZA	TR-006	PED-052
299	2026-02-03 06:03:00	DESPACHO	SALIDA	LOT-PT-073	ALM-EXP	98.7	PIEZA	TR-021	PED-145
300	2025-12-21 14:12:00	DESPACHO	SALIDA	LOT-PT-012	ALM-PT-02	75.4	PIEZA	TR-021	PED-092
\.


--
-- Data for Name: paises; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.paises (codigo_iso2, nombre) FROM stdin;
PE	Perú
US	Estados Unidos
MX	México
CL	Chile
AR	Argentina
BR	Brasil
CO	Colombia
FR	Francia
JP	Japón
DE	Alemania
IT	Italia
ES	España
GB	Reino Unido
AU	Australia
ZA	Sudáfrica
AE	Emiratos Árabes
EG	Egipto
DK	Dinamarca
NL	Países Bajos
PT	Portugal
\.


--
-- Data for Name: pedido_detalle; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedido_detalle (codigo_pedido, item, codigo_producto, descripcion, cantidad, unidad_codigo, precio_unitario) FROM stdin;
PED-001	1	PRO-012	Gorro Baby Alpaca Tejido - Vino Tinto	19	PIEZA	218.94
PED-001	2	PRO-001	Pashmina Alpaca Royal Classic - Gris	46	PIEZA	85.26
PED-002	1	PRO-006	Bufanda Lana Puna - Gris	9	PIEZA	159.75
PED-002	2	PRO-019	Pañuelo Seda Peruana - Gris	57	PIEZA	200.08
PED-002	3	PRO-020	Poncho Infantil Alpaca - Crema	87	PIEZA	124.79
PED-002	4	PRO-012	Gorro Baby Alpaca Tejido - Camel	55	PIEZA	218.94
PED-003	1	PRO-011	Rebozo Andino Largo - Lavanda	32	PIEZA	137.71
PED-004	1	PRO-005	Chaleco Andino Merino - Camel	56	PIEZA	165.42
PED-004	2	PRO-018	Manta Decorativa Alpaca - Natural	72	PIEZA	181.5
PED-004	3	PRO-011	Rebozo Andino Largo - Natural	87	PIEZA	137.71
PED-005	1	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	10	PIEZA	145.31
PED-006	1	PRO-003	Pashmina Baby Alpaca Suave - Crema	50	PIEZA	208.63
PED-006	2	PRO-008	Mantón Seda-Alpaca - Vino Tinto	89	PIEZA	219.43
PED-006	3	PRO-003	Pashmina Baby Alpaca Suave - Lavanda	14	PIEZA	208.63
PED-007	1	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	20	PIEZA	145.31
PED-007	2	PRO-012	Gorro Baby Alpaca Tejido - Vino Tinto	60	PIEZA	218.94
PED-007	3	PRO-005	Chaleco Andino Merino - Perlado	55	PIEZA	165.42
PED-008	1	PRO-013	Pashmina Mezcla Seda - Beige	17	PIEZA	48.51
PED-008	2	PRO-009	Chompa Baby Alpaca Zip - Verde Oliva	68	PIEZA	145.31
PED-008	3	PRO-006	Bufanda Lana Puna - Miel	31	PIEZA	159.75
PED-008	4	PRO-010	Pañuelo Alpaca Heritage - Gris	95	PIEZA	212.02
PED-009	1	PRO-017	Chaleco Tejido Liviano - Burdeos	69	PIEZA	194.83
PED-009	2	PRO-005	Chaleco Andino Merino - Verde Oliva	17	PIEZA	165.42
PED-010	1	PRO-012	Gorro Baby Alpaca Tejido - Perlado	47	PIEZA	218.94
PED-010	2	PRO-019	Pañuelo Seda Peruana - Gris	58	PIEZA	200.08
PED-010	3	PRO-010	Pañuelo Alpaca Heritage - Camel	29	PIEZA	212.02
PED-011	1	PRO-009	Chompa Baby Alpaca Zip - Arena	22	PIEZA	145.31
PED-012	1	PRO-005	Chaleco Andino Merino - Vino Tinto	58	PIEZA	165.42
PED-012	2	PRO-010	Pañuelo Alpaca Heritage - Verde Oliva	44	PIEZA	212.02
PED-012	3	PRO-010	Pañuelo Alpaca Heritage - Topacio	77	PIEZA	212.02
PED-013	1	PRO-018	Manta Decorativa Alpaca - Arena	99	PIEZA	181.5
PED-013	2	PRO-005	Chaleco Andino Merino - Burdeos	33	PIEZA	165.42
PED-014	1	PRO-005	Chaleco Andino Merino - Camel	86	PIEZA	165.42
PED-014	2	PRO-006	Bufanda Lana Puna - Vino Tinto	23	PIEZA	159.75
PED-014	3	PRO-006	Bufanda Lana Puna - Vino Tinto	70	PIEZA	159.75
PED-014	4	PRO-016	Pashmina Ultra Light - Rosa Polvo	66	PIEZA	88.81
PED-015	1	PRO-015	Bolso Alpaca Artesanal - Burdeos	96	PIEZA	175.6
PED-015	2	PRO-009	Chompa Baby Alpaca Zip - Natural	89	PIEZA	145.31
PED-015	3	PRO-013	Pashmina Mezcla Seda - Lavanda	13	PIEZA	48.51
PED-016	1	PRO-006	Bufanda Lana Puna - Perlado	98	PIEZA	159.75
PED-017	1	PRO-009	Chompa Baby Alpaca Zip - Nogal	67	PIEZA	145.31
PED-017	2	PRO-010	Pañuelo Alpaca Heritage - Vino Tinto	33	PIEZA	212.02
PED-018	1	PRO-007	Poncho Alpaca Travel - Lavanda	78	PIEZA	75.43
PED-018	2	PRO-017	Chaleco Tejido Liviano - Miel	50	PIEZA	194.83
PED-019	1	PRO-017	Chaleco Tejido Liviano - Verde Oliva	43	PIEZA	194.83
PED-019	2	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	68	PIEZA	37.6
PED-020	1	PRO-009	Chompa Baby Alpaca Zip - Gris Oxford	88	PIEZA	145.31
PED-020	2	PRO-002	Ruana Térmica Premium - Chocolate	48	PIEZA	148.46
PED-020	3	PRO-009	Chompa Baby Alpaca Zip - Arena	30	PIEZA	145.31
PED-020	4	PRO-002	Ruana Térmica Premium - Verde Oliva	22	PIEZA	148.46
PED-021	1	PRO-007	Poncho Alpaca Travel - Plata	48	PIEZA	75.43
PED-021	2	PRO-002	Ruana Térmica Premium - Verde Oliva	35	PIEZA	148.46
PED-021	3	PRO-003	Pashmina Baby Alpaca Suave - Natural	80	PIEZA	208.63
PED-022	1	PRO-018	Manta Decorativa Alpaca - Gris	42	PIEZA	181.5
PED-022	2	PRO-017	Chaleco Tejido Liviano - Miel	39	PIEZA	194.83
PED-022	3	PRO-018	Manta Decorativa Alpaca - Natural	69	PIEZA	181.5
PED-023	1	PRO-020	Poncho Infantil Alpaca - Rosa Polvo	48	PIEZA	124.79
PED-024	1	PRO-020	Poncho Infantil Alpaca - Celeste	40	PIEZA	124.79
PED-025	1	PRO-016	Pashmina Ultra Light - Beige	21	PIEZA	88.81
PED-025	2	PRO-006	Bufanda Lana Puna - Camel	23	PIEZA	159.75
PED-025	3	PRO-008	Mantón Seda-Alpaca - Camel	19	PIEZA	219.43
PED-026	1	PRO-020	Poncho Infantil Alpaca - Celeste	32	PIEZA	124.79
PED-027	1	PRO-013	Pashmina Mezcla Seda - Camel	88	PIEZA	48.51
PED-027	2	PRO-003	Pashmina Baby Alpaca Suave - Caramelo	33	PIEZA	208.63
PED-028	1	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	93	PIEZA	37.6
PED-028	2	PRO-015	Bolso Alpaca Artesanal - Perlado	98	PIEZA	175.6
PED-028	3	PRO-012	Gorro Baby Alpaca Tejido - Miel	15	PIEZA	218.94
PED-029	1	PRO-018	Manta Decorativa Alpaca - Arena	36	PIEZA	181.5
PED-029	2	PRO-019	Pañuelo Seda Peruana - Burdeos	90	PIEZA	200.08
PED-030	1	PRO-012	Gorro Baby Alpaca Tejido - Perlado	21	PIEZA	218.94
PED-030	2	PRO-018	Manta Decorativa Alpaca - Beige	35	PIEZA	181.5
PED-030	3	PRO-004	Cuello Alpaca Trenzado - Miel	48	PIEZA	37.6
PED-030	4	PRO-019	Pañuelo Seda Peruana - Verde Oliva	82	PIEZA	200.08
PED-031	1	PRO-017	Chaleco Tejido Liviano - Miel	40	PIEZA	194.83
PED-031	2	PRO-004	Cuello Alpaca Trenzado - Gris	49	PIEZA	37.6
PED-031	3	PRO-006	Bufanda Lana Puna - Gris	20	PIEZA	159.75
PED-031	4	PRO-009	Chompa Baby Alpaca Zip - Nogal	67	PIEZA	145.31
PED-032	1	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	63	PIEZA	145.31
PED-032	2	PRO-011	Rebozo Andino Largo - Plata	9	PIEZA	137.71
PED-032	3	PRO-004	Cuello Alpaca Trenzado - Miel	95	PIEZA	37.6
PED-033	1	PRO-020	Poncho Infantil Alpaca - Crema	50	PIEZA	124.79
PED-033	2	PRO-016	Pashmina Ultra Light - Camel	42	PIEZA	88.81
PED-033	3	PRO-008	Mantón Seda-Alpaca - Gris	19	PIEZA	219.43
PED-033	4	PRO-014	Ruana Classic Wool - Arena	62	PIEZA	32.84
PED-034	1	PRO-016	Pashmina Ultra Light - Caramelo	67	PIEZA	88.81
PED-034	2	PRO-014	Ruana Classic Wool - Verde Oliva	92	PIEZA	32.84
PED-035	1	PRO-007	Poncho Alpaca Travel - Beige	75	PIEZA	75.43
PED-035	2	PRO-001	Pashmina Alpaca Royal Classic - Natural	9	PIEZA	85.26
PED-035	3	PRO-017	Chaleco Tejido Liviano - Perlado	18	PIEZA	194.83
PED-035	4	PRO-016	Pashmina Ultra Light - Gris	10	PIEZA	88.81
PED-036	1	PRO-010	Pañuelo Alpaca Heritage - Topacio	40	PIEZA	212.02
PED-037	1	PRO-019	Pañuelo Seda Peruana - Gris	18	PIEZA	200.08
PED-037	2	PRO-011	Rebozo Andino Largo - Camel	23	PIEZA	137.71
PED-037	3	PRO-004	Cuello Alpaca Trenzado - Burdeos	76	PIEZA	37.6
PED-037	4	PRO-007	Poncho Alpaca Travel - Caramelo	67	PIEZA	75.43
PED-038	1	PRO-016	Pashmina Ultra Light - Crema	70	PIEZA	88.81
PED-038	2	PRO-003	Pashmina Baby Alpaca Suave - Plata	18	PIEZA	208.63
PED-038	3	PRO-003	Pashmina Baby Alpaca Suave - Gris	53	PIEZA	208.63
PED-038	4	PRO-001	Pashmina Alpaca Royal Classic - Crema	25	PIEZA	85.26
PED-039	1	PRO-011	Rebozo Andino Largo - Gris	58	PIEZA	137.71
PED-040	1	PRO-019	Pañuelo Seda Peruana - Gris	80	PIEZA	200.08
PED-040	2	PRO-020	Poncho Infantil Alpaca - Lavanda	90	PIEZA	124.79
PED-040	3	PRO-007	Poncho Alpaca Travel - Natural	26	PIEZA	75.43
PED-041	1	PRO-002	Ruana Térmica Premium - Nogal	22	PIEZA	148.46
PED-042	1	PRO-018	Manta Decorativa Alpaca - Arena	61	PIEZA	181.5
PED-042	2	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	92	PIEZA	145.31
PED-042	3	PRO-018	Manta Decorativa Alpaca - Beige	60	PIEZA	181.5
PED-042	4	PRO-006	Bufanda Lana Puna - Miel	8	PIEZA	159.75
PED-043	1	PRO-002	Ruana Térmica Premium - Natural	94	PIEZA	148.46
PED-043	2	PRO-009	Chompa Baby Alpaca Zip - Gris Oxford	85	PIEZA	145.31
PED-043	3	PRO-019	Pañuelo Seda Peruana - Topacio	8	PIEZA	200.08
PED-043	4	PRO-020	Poncho Infantil Alpaca - Lavanda	85	PIEZA	124.79
PED-044	1	PRO-006	Bufanda Lana Puna - Miel	80	PIEZA	159.75
PED-044	2	PRO-017	Chaleco Tejido Liviano - Perlado	6	PIEZA	194.83
PED-044	3	PRO-014	Ruana Classic Wool - Gris Oxford	90	PIEZA	32.84
PED-045	1	PRO-001	Pashmina Alpaca Royal Classic - Celeste	32	PIEZA	85.26
PED-045	2	PRO-015	Bolso Alpaca Artesanal - Vino Tinto	15	PIEZA	175.6
PED-046	1	PRO-019	Pañuelo Seda Peruana - Burdeos	54	PIEZA	200.08
PED-047	1	PRO-003	Pashmina Baby Alpaca Suave - Beige	70	PIEZA	208.63
PED-047	2	PRO-009	Chompa Baby Alpaca Zip - Nogal	32	PIEZA	145.31
PED-047	3	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	9	PIEZA	145.31
PED-048	1	PRO-016	Pashmina Ultra Light - Plata	91	PIEZA	88.81
PED-048	2	PRO-010	Pañuelo Alpaca Heritage - Vino Tinto	10	PIEZA	212.02
PED-048	3	PRO-017	Chaleco Tejido Liviano - Perlado	18	PIEZA	194.83
PED-049	1	PRO-008	Mantón Seda-Alpaca - Perlado	17	PIEZA	219.43
PED-049	2	PRO-005	Chaleco Andino Merino - Burdeos	45	PIEZA	165.42
PED-049	3	PRO-013	Pashmina Mezcla Seda - Rosa Polvo	46	PIEZA	48.51
PED-049	4	PRO-014	Ruana Classic Wool - Chocolate	81	PIEZA	32.84
PED-050	1	PRO-013	Pashmina Mezcla Seda - Lavanda	91	PIEZA	48.51
PED-050	2	PRO-002	Ruana Térmica Premium - Chocolate	38	PIEZA	148.46
PED-050	3	PRO-006	Bufanda Lana Puna - Perlado	25	PIEZA	159.75
PED-051	1	PRO-001	Pashmina Alpaca Royal Classic - Celeste	25	PIEZA	85.26
PED-051	2	PRO-005	Chaleco Andino Merino - Perlado	78	PIEZA	165.42
PED-051	3	PRO-015	Bolso Alpaca Artesanal - Topacio	6	PIEZA	175.6
PED-051	4	PRO-013	Pashmina Mezcla Seda - Natural	59	PIEZA	48.51
PED-052	1	PRO-010	Pañuelo Alpaca Heritage - Perlado	50	PIEZA	212.02
PED-052	2	PRO-001	Pashmina Alpaca Royal Classic - Celeste	62	PIEZA	85.26
PED-053	1	PRO-006	Bufanda Lana Puna - Verde Oliva	15	PIEZA	159.75
PED-053	2	PRO-005	Chaleco Andino Merino - Burdeos	98	PIEZA	165.42
PED-054	1	PRO-003	Pashmina Baby Alpaca Suave - Celeste	46	PIEZA	208.63
PED-055	1	PRO-003	Pashmina Baby Alpaca Suave - Camel	60	PIEZA	208.63
PED-055	2	PRO-007	Poncho Alpaca Travel - Rosa Polvo	78	PIEZA	75.43
PED-055	3	PRO-010	Pañuelo Alpaca Heritage - Vino Tinto	83	PIEZA	212.02
PED-056	1	PRO-011	Rebozo Andino Largo - Celeste	45	PIEZA	137.71
PED-056	2	PRO-015	Bolso Alpaca Artesanal - Topacio	24	PIEZA	175.6
PED-056	3	PRO-016	Pashmina Ultra Light - Crema	31	PIEZA	88.81
PED-057	1	PRO-007	Poncho Alpaca Travel - Camel	32	PIEZA	75.43
PED-057	2	PRO-019	Pañuelo Seda Peruana - Burdeos	42	PIEZA	200.08
PED-057	3	PRO-006	Bufanda Lana Puna - Perlado	99	PIEZA	159.75
PED-057	4	PRO-018	Manta Decorativa Alpaca - Beige	57	PIEZA	181.5
PED-058	1	PRO-020	Poncho Infantil Alpaca - Crema	84	PIEZA	124.79
PED-058	2	PRO-003	Pashmina Baby Alpaca Suave - Caramelo	81	PIEZA	208.63
PED-059	1	PRO-006	Bufanda Lana Puna - Topacio	36	PIEZA	159.75
PED-059	2	PRO-003	Pashmina Baby Alpaca Suave - Natural	5	PIEZA	208.63
PED-059	3	PRO-014	Ruana Classic Wool - Nogal	71	PIEZA	32.84
PED-060	1	PRO-020	Poncho Infantil Alpaca - Gris	9	PIEZA	124.79
PED-060	2	PRO-005	Chaleco Andino Merino - Gris	71	PIEZA	165.42
PED-060	3	PRO-001	Pashmina Alpaca Royal Classic - Celeste	33	PIEZA	85.26
PED-061	1	PRO-013	Pashmina Mezcla Seda - Camel	6	PIEZA	48.51
PED-061	2	PRO-011	Rebozo Andino Largo - Rosa Polvo	33	PIEZA	137.71
PED-061	3	PRO-007	Poncho Alpaca Travel - Gris	33	PIEZA	75.43
PED-061	4	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	82	PIEZA	145.31
PED-062	1	PRO-003	Pashmina Baby Alpaca Suave - Lavanda	30	PIEZA	208.63
PED-062	2	PRO-004	Cuello Alpaca Trenzado - Verde Oliva	61	PIEZA	37.6
PED-062	3	PRO-016	Pashmina Ultra Light - Camel	30	PIEZA	88.81
PED-063	1	PRO-015	Bolso Alpaca Artesanal - Burdeos	48	PIEZA	175.6
PED-064	1	PRO-017	Chaleco Tejido Liviano - Perlado	65	PIEZA	194.83
PED-064	2	PRO-009	Chompa Baby Alpaca Zip - Natural	34	PIEZA	145.31
PED-064	3	PRO-016	Pashmina Ultra Light - Celeste	43	PIEZA	88.81
PED-065	1	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	14	PIEZA	37.6
PED-065	2	PRO-006	Bufanda Lana Puna - Topacio	46	PIEZA	159.75
PED-065	3	PRO-019	Pañuelo Seda Peruana - Camel	65	PIEZA	200.08
PED-066	1	PRO-005	Chaleco Andino Merino - Miel	13	PIEZA	165.42
PED-067	1	PRO-017	Chaleco Tejido Liviano - Camel	52	PIEZA	194.83
PED-068	1	PRO-001	Pashmina Alpaca Royal Classic - Celeste	33	PIEZA	85.26
PED-069	1	PRO-008	Mantón Seda-Alpaca - Miel	32	PIEZA	219.43
PED-069	2	PRO-001	Pashmina Alpaca Royal Classic - Lavanda	22	PIEZA	85.26
PED-069	3	PRO-004	Cuello Alpaca Trenzado - Camel	53	PIEZA	37.6
PED-070	1	PRO-014	Ruana Classic Wool - Azul Petróleo	56	PIEZA	32.84
PED-070	2	PRO-012	Gorro Baby Alpaca Tejido - Gris	51	PIEZA	218.94
PED-070	3	PRO-003	Pashmina Baby Alpaca Suave - Rosa Polvo	60	PIEZA	208.63
PED-070	4	PRO-008	Mantón Seda-Alpaca - Verde Oliva	94	PIEZA	219.43
PED-071	1	PRO-013	Pashmina Mezcla Seda - Celeste	85	PIEZA	48.51
PED-071	2	PRO-009	Chompa Baby Alpaca Zip - Arena	84	PIEZA	145.31
PED-071	3	PRO-001	Pashmina Alpaca Royal Classic - Celeste	8	PIEZA	85.26
PED-072	1	PRO-016	Pashmina Ultra Light - Caramelo	100	PIEZA	88.81
PED-072	2	PRO-007	Poncho Alpaca Travel - Beige	21	PIEZA	75.43
PED-072	3	PRO-017	Chaleco Tejido Liviano - Burdeos	21	PIEZA	194.83
PED-072	4	PRO-008	Mantón Seda-Alpaca - Verde Oliva	89	PIEZA	219.43
PED-073	1	PRO-007	Poncho Alpaca Travel - Caramelo	85	PIEZA	75.43
PED-073	2	PRO-013	Pashmina Mezcla Seda - Beige	62	PIEZA	48.51
PED-073	3	PRO-015	Bolso Alpaca Artesanal - Gris	84	PIEZA	175.6
PED-074	1	PRO-018	Manta Decorativa Alpaca - Marfil	51	PIEZA	181.5
PED-075	1	PRO-005	Chaleco Andino Merino - Burdeos	66	PIEZA	165.42
PED-075	2	PRO-008	Mantón Seda-Alpaca - Burdeos	55	PIEZA	219.43
PED-076	1	PRO-011	Rebozo Andino Largo - Natural	39	PIEZA	137.71
PED-077	1	PRO-008	Mantón Seda-Alpaca - Verde Oliva	71	PIEZA	219.43
PED-077	2	PRO-003	Pashmina Baby Alpaca Suave - Caramelo	98	PIEZA	208.63
PED-077	3	PRO-020	Poncho Infantil Alpaca - Beige	51	PIEZA	124.79
PED-078	1	PRO-002	Ruana Térmica Premium - Azul Petróleo	82	PIEZA	148.46
PED-078	2	PRO-019	Pañuelo Seda Peruana - Verde Oliva	87	PIEZA	200.08
PED-078	3	PRO-019	Pañuelo Seda Peruana - Verde Oliva	17	PIEZA	200.08
PED-078	4	PRO-008	Mantón Seda-Alpaca - Perlado	51	PIEZA	219.43
PED-079	1	PRO-012	Gorro Baby Alpaca Tejido - Topacio	27	PIEZA	218.94
PED-079	2	PRO-003	Pashmina Baby Alpaca Suave - Celeste	47	PIEZA	208.63
PED-079	3	PRO-020	Poncho Infantil Alpaca - Beige	73	PIEZA	124.79
PED-079	4	PRO-011	Rebozo Andino Largo - Camel	44	PIEZA	137.71
PED-080	1	PRO-016	Pashmina Ultra Light - Celeste	49	PIEZA	88.81
PED-080	2	PRO-015	Bolso Alpaca Artesanal - Burdeos	51	PIEZA	175.6
PED-080	3	PRO-006	Bufanda Lana Puna - Camel	46	PIEZA	159.75
PED-081	1	PRO-008	Mantón Seda-Alpaca - Vino Tinto	61	PIEZA	219.43
PED-081	2	PRO-005	Chaleco Andino Merino - Gris	6	PIEZA	165.42
PED-082	1	PRO-019	Pañuelo Seda Peruana - Verde Oliva	60	PIEZA	200.08
PED-082	2	PRO-006	Bufanda Lana Puna - Topacio	7	PIEZA	159.75
PED-082	3	PRO-018	Manta Decorativa Alpaca - Natural	88	PIEZA	181.5
PED-082	4	PRO-012	Gorro Baby Alpaca Tejido - Burdeos	66	PIEZA	218.94
PED-083	1	PRO-010	Pañuelo Alpaca Heritage - Burdeos	50	PIEZA	212.02
PED-084	1	PRO-018	Manta Decorativa Alpaca - Beige	32	PIEZA	181.5
PED-084	2	PRO-004	Cuello Alpaca Trenzado - Burdeos	92	PIEZA	37.6
PED-085	1	PRO-008	Mantón Seda-Alpaca - Burdeos	51	PIEZA	219.43
PED-085	2	PRO-008	Mantón Seda-Alpaca - Vino Tinto	67	PIEZA	219.43
PED-085	3	PRO-013	Pashmina Mezcla Seda - Celeste	10	PIEZA	48.51
PED-086	1	PRO-007	Poncho Alpaca Travel - Rosa Polvo	16	PIEZA	75.43
PED-087	1	PRO-010	Pañuelo Alpaca Heritage - Vino Tinto	54	PIEZA	212.02
PED-088	1	PRO-005	Chaleco Andino Merino - Vino Tinto	81	PIEZA	165.42
PED-088	2	PRO-020	Poncho Infantil Alpaca - Rosa Polvo	90	PIEZA	124.79
PED-089	1	PRO-013	Pashmina Mezcla Seda - Camel	30	PIEZA	48.51
PED-090	1	PRO-005	Chaleco Andino Merino - Gris	48	PIEZA	165.42
PED-091	1	PRO-005	Chaleco Andino Merino - Miel	75	PIEZA	165.42
PED-091	2	PRO-002	Ruana Térmica Premium - Azul Petróleo	19	PIEZA	148.46
PED-092	1	PRO-006	Bufanda Lana Puna - Gris	54	PIEZA	159.75
PED-092	2	PRO-006	Bufanda Lana Puna - Camel	52	PIEZA	159.75
PED-092	3	PRO-014	Ruana Classic Wool - Terracota	43	PIEZA	32.84
PED-093	1	PRO-013	Pashmina Mezcla Seda - Lavanda	23	PIEZA	48.51
PED-093	2	PRO-004	Cuello Alpaca Trenzado - Topacio	74	PIEZA	37.6
PED-094	1	PRO-003	Pashmina Baby Alpaca Suave - Natural	15	PIEZA	208.63
PED-095	1	PRO-005	Chaleco Andino Merino - Topacio	53	PIEZA	165.42
PED-096	1	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	90	PIEZA	37.6
PED-096	2	PRO-011	Rebozo Andino Largo - Camel	42	PIEZA	137.71
PED-097	1	PRO-007	Poncho Alpaca Travel - Rosa Polvo	70	PIEZA	75.43
PED-097	2	PRO-017	Chaleco Tejido Liviano - Topacio	8	PIEZA	194.83
PED-097	3	PRO-011	Rebozo Andino Largo - Natural	26	PIEZA	137.71
PED-098	1	PRO-019	Pañuelo Seda Peruana - Verde Oliva	35	PIEZA	200.08
PED-098	2	PRO-003	Pashmina Baby Alpaca Suave - Natural	6	PIEZA	208.63
PED-099	1	PRO-013	Pashmina Mezcla Seda - Caramelo	86	PIEZA	48.51
PED-099	2	PRO-010	Pañuelo Alpaca Heritage - Perlado	81	PIEZA	212.02
PED-100	1	PRO-015	Bolso Alpaca Artesanal - Topacio	50	PIEZA	175.6
PED-100	2	PRO-012	Gorro Baby Alpaca Tejido - Gris	68	PIEZA	218.94
PED-100	3	PRO-016	Pashmina Ultra Light - Crema	45	PIEZA	88.81
PED-101	1	PRO-011	Rebozo Andino Largo - Lavanda	56	PIEZA	137.71
PED-101	2	PRO-015	Bolso Alpaca Artesanal - Burdeos	62	PIEZA	175.6
PED-101	3	PRO-005	Chaleco Andino Merino - Perlado	99	PIEZA	165.42
PED-101	4	PRO-014	Ruana Classic Wool - Terracota	8	PIEZA	32.84
PED-102	1	PRO-011	Rebozo Andino Largo - Lavanda	95	PIEZA	137.71
PED-103	1	PRO-019	Pañuelo Seda Peruana - Vino Tinto	83	PIEZA	200.08
PED-103	2	PRO-008	Mantón Seda-Alpaca - Topacio	67	PIEZA	219.43
PED-104	1	PRO-001	Pashmina Alpaca Royal Classic - Celeste	46	PIEZA	85.26
PED-104	2	PRO-020	Poncho Infantil Alpaca - Crema	66	PIEZA	124.79
PED-105	1	PRO-020	Poncho Infantil Alpaca - Celeste	61	PIEZA	124.79
PED-105	2	PRO-004	Cuello Alpaca Trenzado - Topacio	40	PIEZA	37.6
PED-106	1	PRO-011	Rebozo Andino Largo - Caramelo	77	PIEZA	137.71
PED-106	2	PRO-002	Ruana Térmica Premium - Gris Oxford	70	PIEZA	148.46
PED-106	3	PRO-005	Chaleco Andino Merino - Verde Oliva	68	PIEZA	165.42
PED-107	1	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	38	PIEZA	37.6
PED-107	2	PRO-008	Mantón Seda-Alpaca - Camel	12	PIEZA	219.43
PED-108	1	PRO-009	Chompa Baby Alpaca Zip - Arena	76	PIEZA	145.31
PED-108	2	PRO-017	Chaleco Tejido Liviano - Burdeos	54	PIEZA	194.83
PED-108	3	PRO-007	Poncho Alpaca Travel - Rosa Polvo	82	PIEZA	75.43
PED-109	1	PRO-003	Pashmina Baby Alpaca Suave - Camel	83	PIEZA	208.63
PED-109	2	PRO-001	Pashmina Alpaca Royal Classic - Caramelo	8	PIEZA	85.26
PED-110	1	PRO-007	Poncho Alpaca Travel - Natural	20	PIEZA	75.43
PED-110	2	PRO-016	Pashmina Ultra Light - Natural	27	PIEZA	88.81
PED-110	3	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	16	PIEZA	37.6
PED-110	4	PRO-015	Bolso Alpaca Artesanal - Gris	79	PIEZA	175.6
PED-111	1	PRO-012	Gorro Baby Alpaca Tejido - Burdeos	57	PIEZA	218.94
PED-111	2	PRO-019	Pañuelo Seda Peruana - Miel	56	PIEZA	200.08
PED-111	3	PRO-015	Bolso Alpaca Artesanal - Gris	49	PIEZA	175.6
PED-112	1	PRO-015	Bolso Alpaca Artesanal - Burdeos	74	PIEZA	175.6
PED-112	2	PRO-002	Ruana Térmica Premium - Terracota	48	PIEZA	148.46
PED-112	3	PRO-020	Poncho Infantil Alpaca - Crema	48	PIEZA	124.79
PED-112	4	PRO-006	Bufanda Lana Puna - Burdeos	78	PIEZA	159.75
PED-113	1	PRO-001	Pashmina Alpaca Royal Classic - Natural	7	PIEZA	85.26
PED-113	2	PRO-010	Pañuelo Alpaca Heritage - Vino Tinto	20	PIEZA	212.02
PED-114	1	PRO-001	Pashmina Alpaca Royal Classic - Natural	53	PIEZA	85.26
PED-114	2	PRO-016	Pashmina Ultra Light - Lavanda	16	PIEZA	88.81
PED-114	3	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	74	PIEZA	145.31
PED-114	4	PRO-003	Pashmina Baby Alpaca Suave - Camel	36	PIEZA	208.63
PED-115	1	PRO-016	Pashmina Ultra Light - Natural	36	PIEZA	88.81
PED-115	2	PRO-013	Pashmina Mezcla Seda - Gris	100	PIEZA	48.51
PED-115	3	PRO-013	Pashmina Mezcla Seda - Rosa Polvo	10	PIEZA	48.51
PED-115	4	PRO-006	Bufanda Lana Puna - Miel	33	PIEZA	159.75
PED-116	1	PRO-018	Manta Decorativa Alpaca - Marfil	52	PIEZA	181.5
PED-116	2	PRO-009	Chompa Baby Alpaca Zip - Azul Petróleo	66	PIEZA	145.31
PED-116	3	PRO-006	Bufanda Lana Puna - Perlado	79	PIEZA	159.75
PED-116	4	PRO-004	Cuello Alpaca Trenzado - Camel	76	PIEZA	37.6
PED-117	1	PRO-001	Pashmina Alpaca Royal Classic - Celeste	29	PIEZA	85.26
PED-117	2	PRO-013	Pashmina Mezcla Seda - Caramelo	62	PIEZA	48.51
PED-117	3	PRO-008	Mantón Seda-Alpaca - Burdeos	100	PIEZA	219.43
PED-117	4	PRO-016	Pashmina Ultra Light - Crema	83	PIEZA	88.81
PED-118	1	PRO-011	Rebozo Andino Largo - Lavanda	16	PIEZA	137.71
PED-118	2	PRO-011	Rebozo Andino Largo - Crema	73	PIEZA	137.71
PED-118	3	PRO-020	Poncho Infantil Alpaca - Camel	85	PIEZA	124.79
PED-118	4	PRO-009	Chompa Baby Alpaca Zip - Natural	85	PIEZA	145.31
PED-119	1	PRO-008	Mantón Seda-Alpaca - Miel	31	PIEZA	219.43
PED-119	2	PRO-006	Bufanda Lana Puna - Topacio	87	PIEZA	159.75
PED-119	3	PRO-012	Gorro Baby Alpaca Tejido - Perlado	36	PIEZA	218.94
PED-120	1	PRO-004	Cuello Alpaca Trenzado - Gris	48	PIEZA	37.6
PED-121	1	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	17	PIEZA	37.6
PED-121	2	PRO-014	Ruana Classic Wool - Verde Oliva	33	PIEZA	32.84
PED-121	3	PRO-015	Bolso Alpaca Artesanal - Burdeos	83	PIEZA	175.6
PED-121	4	PRO-006	Bufanda Lana Puna - Gris	33	PIEZA	159.75
PED-122	1	PRO-013	Pashmina Mezcla Seda - Beige	31	PIEZA	48.51
PED-122	2	PRO-011	Rebozo Andino Largo - Plata	50	PIEZA	137.71
PED-123	1	PRO-003	Pashmina Baby Alpaca Suave - Rosa Polvo	72	PIEZA	208.63
PED-123	2	PRO-015	Bolso Alpaca Artesanal - Gris	24	PIEZA	175.6
PED-123	3	PRO-005	Chaleco Andino Merino - Gris	60	PIEZA	165.42
PED-124	1	PRO-006	Bufanda Lana Puna - Camel	39	PIEZA	159.75
PED-124	2	PRO-017	Chaleco Tejido Liviano - Camel	69	PIEZA	194.83
PED-124	3	PRO-013	Pashmina Mezcla Seda - Gris	22	PIEZA	48.51
PED-125	1	PRO-017	Chaleco Tejido Liviano - Miel	64	PIEZA	194.83
PED-125	2	PRO-020	Poncho Infantil Alpaca - Plata	78	PIEZA	124.79
PED-125	3	PRO-009	Chompa Baby Alpaca Zip - Chocolate	72	PIEZA	145.31
PED-125	4	PRO-006	Bufanda Lana Puna - Topacio	69	PIEZA	159.75
PED-126	1	PRO-007	Poncho Alpaca Travel - Gris	64	PIEZA	75.43
PED-126	2	PRO-014	Ruana Classic Wool - Verde Oliva	11	PIEZA	32.84
PED-126	3	PRO-005	Chaleco Andino Merino - Verde Oliva	86	PIEZA	165.42
PED-127	1	PRO-010	Pañuelo Alpaca Heritage - Camel	52	PIEZA	212.02
PED-127	2	PRO-017	Chaleco Tejido Liviano - Verde Oliva	79	PIEZA	194.83
PED-127	3	PRO-015	Bolso Alpaca Artesanal - Perlado	67	PIEZA	175.6
PED-128	1	PRO-004	Cuello Alpaca Trenzado - Topacio	15	PIEZA	37.6
PED-128	2	PRO-011	Rebozo Andino Largo - Celeste	83	PIEZA	137.71
PED-128	3	PRO-016	Pashmina Ultra Light - Caramelo	38	PIEZA	88.81
PED-128	4	PRO-018	Manta Decorativa Alpaca - Beige	75	PIEZA	181.5
PED-129	1	PRO-013	Pashmina Mezcla Seda - Caramelo	58	PIEZA	48.51
PED-129	2	PRO-011	Rebozo Andino Largo - Camel	43	PIEZA	137.71
PED-129	3	PRO-008	Mantón Seda-Alpaca - Topacio	25	PIEZA	219.43
PED-129	4	PRO-003	Pashmina Baby Alpaca Suave - Natural	45	PIEZA	208.63
PED-130	1	PRO-020	Poncho Infantil Alpaca - Beige	5	PIEZA	124.79
PED-131	1	PRO-013	Pashmina Mezcla Seda - Beige	58	PIEZA	48.51
PED-131	2	PRO-010	Pañuelo Alpaca Heritage - Miel	90	PIEZA	212.02
PED-131	3	PRO-007	Poncho Alpaca Travel - Lavanda	35	PIEZA	75.43
PED-132	1	PRO-012	Gorro Baby Alpaca Tejido - Perlado	25	PIEZA	218.94
PED-133	1	PRO-011	Rebozo Andino Largo - Gris	62	PIEZA	137.71
PED-133	2	PRO-011	Rebozo Andino Largo - Plata	100	PIEZA	137.71
PED-133	3	PRO-011	Rebozo Andino Largo - Gris	77	PIEZA	137.71
PED-133	4	PRO-001	Pashmina Alpaca Royal Classic - Rosa Polvo	26	PIEZA	85.26
PED-134	1	PRO-007	Poncho Alpaca Travel - Gris	97	PIEZA	75.43
PED-134	2	PRO-014	Ruana Classic Wool - Gris Oxford	9	PIEZA	32.84
PED-134	3	PRO-012	Gorro Baby Alpaca Tejido - Miel	96	PIEZA	218.94
PED-135	1	PRO-019	Pañuelo Seda Peruana - Topacio	33	PIEZA	200.08
PED-135	2	PRO-009	Chompa Baby Alpaca Zip - Gris Oxford	43	PIEZA	145.31
PED-135	3	PRO-008	Mantón Seda-Alpaca - Gris	90	PIEZA	219.43
PED-136	1	PRO-010	Pañuelo Alpaca Heritage - Verde Oliva	74	PIEZA	212.02
PED-136	2	PRO-003	Pashmina Baby Alpaca Suave - Camel	24	PIEZA	208.63
PED-136	3	PRO-001	Pashmina Alpaca Royal Classic - Camel	35	PIEZA	85.26
PED-137	1	PRO-018	Manta Decorativa Alpaca - Arena	63	PIEZA	181.5
PED-137	2	PRO-011	Rebozo Andino Largo - Celeste	87	PIEZA	137.71
PED-137	3	PRO-007	Poncho Alpaca Travel - Natural	10	PIEZA	75.43
PED-137	4	PRO-015	Bolso Alpaca Artesanal - Camel	29	PIEZA	175.6
PED-138	1	PRO-003	Pashmina Baby Alpaca Suave - Celeste	72	PIEZA	208.63
PED-138	2	PRO-003	Pashmina Baby Alpaca Suave - Rosa Polvo	68	PIEZA	208.63
PED-138	3	PRO-010	Pañuelo Alpaca Heritage - Camel	57	PIEZA	212.02
PED-138	4	PRO-001	Pashmina Alpaca Royal Classic - Celeste	41	PIEZA	85.26
PED-139	1	PRO-016	Pashmina Ultra Light - Lavanda	10	PIEZA	88.81
PED-140	1	PRO-001	Pashmina Alpaca Royal Classic - Crema	92	PIEZA	85.26
PED-140	2	PRO-009	Chompa Baby Alpaca Zip - Verde Oliva	78	PIEZA	145.31
PED-140	3	PRO-016	Pashmina Ultra Light - Beige	75	PIEZA	88.81
PED-140	4	PRO-002	Ruana Térmica Premium - Verde Oliva	60	PIEZA	148.46
PED-141	1	PRO-005	Chaleco Andino Merino - Camel	96	PIEZA	165.42
PED-141	2	PRO-008	Mantón Seda-Alpaca - Camel	36	PIEZA	219.43
PED-142	1	PRO-007	Poncho Alpaca Travel - Gris	86	PIEZA	75.43
PED-142	2	PRO-007	Poncho Alpaca Travel - Celeste	54	PIEZA	75.43
PED-142	3	PRO-007	Poncho Alpaca Travel - Beige	90	PIEZA	75.43
PED-142	4	PRO-016	Pashmina Ultra Light - Rosa Polvo	67	PIEZA	88.81
PED-143	1	PRO-013	Pashmina Mezcla Seda - Crema	33	PIEZA	48.51
PED-143	2	PRO-017	Chaleco Tejido Liviano - Burdeos	87	PIEZA	194.83
PED-143	3	PRO-004	Cuello Alpaca Trenzado - Miel	39	PIEZA	37.6
PED-143	4	PRO-017	Chaleco Tejido Liviano - Verde Oliva	37	PIEZA	194.83
PED-144	1	PRO-020	Poncho Infantil Alpaca - Beige	30	PIEZA	124.79
PED-144	2	PRO-011	Rebozo Andino Largo - Celeste	10	PIEZA	137.71
PED-144	3	PRO-012	Gorro Baby Alpaca Tejido - Vino Tinto	65	PIEZA	218.94
PED-144	4	PRO-018	Manta Decorativa Alpaca - Arena	47	PIEZA	181.5
PED-145	1	PRO-016	Pashmina Ultra Light - Rosa Polvo	93	PIEZA	88.81
PED-146	1	PRO-019	Pañuelo Seda Peruana - Camel	40	PIEZA	200.08
PED-146	2	PRO-014	Ruana Classic Wool - Arena	94	PIEZA	32.84
PED-147	1	PRO-007	Poncho Alpaca Travel - Gris	27	PIEZA	75.43
PED-147	2	PRO-008	Mantón Seda-Alpaca - Camel	99	PIEZA	219.43
PED-147	3	PRO-006	Bufanda Lana Puna - Vino Tinto	30	PIEZA	159.75
PED-148	1	PRO-006	Bufanda Lana Puna - Vino Tinto	81	PIEZA	159.75
PED-148	2	PRO-015	Bolso Alpaca Artesanal - Burdeos	59	PIEZA	175.6
PED-148	3	PRO-020	Poncho Infantil Alpaca - Rosa Polvo	61	PIEZA	124.79
PED-148	4	PRO-011	Rebozo Andino Largo - Caramelo	38	PIEZA	137.71
PED-149	1	PRO-017	Chaleco Tejido Liviano - Topacio	23	PIEZA	194.83
PED-150	1	PRO-020	Poncho Infantil Alpaca - Caramelo	90	PIEZA	124.79
PED-150	2	PRO-018	Manta Decorativa Alpaca - Beige	66	PIEZA	181.5
PED-151	1	PRO-012	Gorro Baby Alpaca Tejido - Camel	89	PIEZA	218.94
PED-151	2	PRO-012	Gorro Baby Alpaca Tejido - Burdeos	44	PIEZA	218.94
PED-151	3	PRO-019	Pañuelo Seda Peruana - Camel	53	PIEZA	200.08
PED-152	1	PRO-009	Chompa Baby Alpaca Zip - Terracota	36	PIEZA	145.31
PED-152	2	PRO-003	Pashmina Baby Alpaca Suave - Plata	23	PIEZA	208.63
PED-152	3	PRO-020	Poncho Infantil Alpaca - Rosa Polvo	91	PIEZA	124.79
PED-152	4	PRO-006	Bufanda Lana Puna - Gris	71	PIEZA	159.75
PED-153	1	PRO-017	Chaleco Tejido Liviano - Camel	78	PIEZA	194.83
PED-153	2	PRO-008	Mantón Seda-Alpaca - Verde Oliva	98	PIEZA	219.43
PED-153	3	PRO-012	Gorro Baby Alpaca Tejido - Burdeos	35	PIEZA	218.94
PED-154	1	PRO-020	Poncho Infantil Alpaca - Crema	63	PIEZA	124.79
PED-155	1	PRO-016	Pashmina Ultra Light - Gris	32	PIEZA	88.81
PED-155	2	PRO-013	Pashmina Mezcla Seda - Celeste	87	PIEZA	48.51
PED-156	1	PRO-018	Manta Decorativa Alpaca - Gris	42	PIEZA	181.5
PED-157	1	PRO-013	Pashmina Mezcla Seda - Lavanda	24	PIEZA	48.51
PED-158	1	PRO-007	Poncho Alpaca Travel - Celeste	34	PIEZA	75.43
PED-159	1	PRO-010	Pañuelo Alpaca Heritage - Topacio	75	PIEZA	212.02
PED-159	2	PRO-003	Pashmina Baby Alpaca Suave - Rosa Polvo	71	PIEZA	208.63
PED-159	3	PRO-005	Chaleco Andino Merino - Miel	73	PIEZA	165.42
PED-159	4	PRO-019	Pañuelo Seda Peruana - Vino Tinto	54	PIEZA	200.08
PED-160	1	PRO-019	Pañuelo Seda Peruana - Perlado	83	PIEZA	200.08
PED-160	2	PRO-011	Rebozo Andino Largo - Crema	8	PIEZA	137.71
PED-161	1	PRO-008	Mantón Seda-Alpaca - Camel	5	PIEZA	219.43
PED-161	2	PRO-017	Chaleco Tejido Liviano - Perlado	60	PIEZA	194.83
PED-161	3	PRO-013	Pashmina Mezcla Seda - Natural	13	PIEZA	48.51
PED-161	4	PRO-004	Cuello Alpaca Trenzado - Vino Tinto	54	PIEZA	37.6
PED-162	1	PRO-002	Ruana Térmica Premium - Nogal	96	PIEZA	148.46
PED-162	2	PRO-005	Chaleco Andino Merino - Perlado	97	PIEZA	165.42
PED-163	1	PRO-013	Pashmina Mezcla Seda - Gris	11	PIEZA	48.51
PED-163	2	PRO-019	Pañuelo Seda Peruana - Verde Oliva	94	PIEZA	200.08
PED-163	3	PRO-009	Chompa Baby Alpaca Zip - Chocolate	7	PIEZA	145.31
PED-163	4	PRO-017	Chaleco Tejido Liviano - Gris	91	PIEZA	194.83
PED-164	1	PRO-013	Pashmina Mezcla Seda - Crema	42	PIEZA	48.51
PED-164	2	PRO-002	Ruana Térmica Premium - Chocolate	17	PIEZA	148.46
PED-165	1	PRO-017	Chaleco Tejido Liviano - Miel	27	PIEZA	194.83
PED-166	1	PRO-003	Pashmina Baby Alpaca Suave - Celeste	55	PIEZA	208.63
PED-166	2	PRO-001	Pashmina Alpaca Royal Classic - Crema	47	PIEZA	85.26
PED-167	1	PRO-015	Bolso Alpaca Artesanal - Miel	16	PIEZA	175.6
PED-168	1	PRO-017	Chaleco Tejido Liviano - Vino Tinto	78	PIEZA	194.83
PED-168	2	PRO-016	Pashmina Ultra Light - Natural	100	PIEZA	88.81
PED-168	3	PRO-018	Manta Decorativa Alpaca - Marfil	45	PIEZA	181.5
PED-169	1	PRO-008	Mantón Seda-Alpaca - Burdeos	86	PIEZA	219.43
PED-169	2	PRO-018	Manta Decorativa Alpaca - Marfil	99	PIEZA	181.5
PED-170	1	PRO-016	Pashmina Ultra Light - Rosa Polvo	92	PIEZA	88.81
PED-170	2	PRO-009	Chompa Baby Alpaca Zip - Gris Oxford	33	PIEZA	145.31
PED-170	3	PRO-007	Poncho Alpaca Travel - Caramelo	44	PIEZA	75.43
PED-171	1	PRO-020	Poncho Infantil Alpaca - Gris	39	PIEZA	124.79
PED-172	1	PRO-018	Manta Decorativa Alpaca - Beige	61	PIEZA	181.5
PED-172	2	PRO-010	Pañuelo Alpaca Heritage - Burdeos	26	PIEZA	212.02
PED-172	3	PRO-016	Pashmina Ultra Light - Celeste	95	PIEZA	88.81
PED-172	4	PRO-017	Chaleco Tejido Liviano - Gris	48	PIEZA	194.83
PED-173	1	PRO-008	Mantón Seda-Alpaca - Topacio	59	PIEZA	219.43
PED-173	2	PRO-015	Bolso Alpaca Artesanal - Gris	97	PIEZA	175.6
PED-173	3	PRO-014	Ruana Classic Wool - Gris Oxford	24	PIEZA	32.84
PED-173	4	PRO-005	Chaleco Andino Merino - Burdeos	51	PIEZA	165.42
PED-174	1	PRO-006	Bufanda Lana Puna - Miel	28	PIEZA	159.75
PED-174	2	PRO-016	Pashmina Ultra Light - Celeste	64	PIEZA	88.81
PED-174	3	PRO-009	Chompa Baby Alpaca Zip - Arena	100	PIEZA	145.31
PED-174	4	PRO-018	Manta Decorativa Alpaca - Beige	85	PIEZA	181.5
PED-175	1	PRO-018	Manta Decorativa Alpaca - Natural	35	PIEZA	181.5
PED-175	2	PRO-013	Pashmina Mezcla Seda - Crema	11	PIEZA	48.51
PED-175	3	PRO-006	Bufanda Lana Puna - Topacio	96	PIEZA	159.75
PED-175	4	PRO-004	Cuello Alpaca Trenzado - Topacio	87	PIEZA	37.6
PED-176	1	PRO-015	Bolso Alpaca Artesanal - Topacio	82	PIEZA	175.6
PED-176	2	PRO-001	Pashmina Alpaca Royal Classic - Caramelo	28	PIEZA	85.26
PED-177	1	PRO-006	Bufanda Lana Puna - Perlado	35	PIEZA	159.75
PED-177	2	PRO-002	Ruana Térmica Premium - Verde Oliva	10	PIEZA	148.46
PED-177	3	PRO-001	Pashmina Alpaca Royal Classic - Rosa Polvo	40	PIEZA	85.26
PED-178	1	PRO-020	Poncho Infantil Alpaca - Gris	19	PIEZA	124.79
PED-179	1	PRO-002	Ruana Térmica Premium - Verde Oliva	42	PIEZA	148.46
PED-179	2	PRO-014	Ruana Classic Wool - Arena	53	PIEZA	32.84
PED-180	1	PRO-001	Pashmina Alpaca Royal Classic - Caramelo	32	PIEZA	85.26
PED-181	1	PRO-020	Poncho Infantil Alpaca - Lavanda	25	PIEZA	124.79
PED-181	2	PRO-008	Mantón Seda-Alpaca - Topacio	76	PIEZA	219.43
PED-181	3	PRO-009	Chompa Baby Alpaca Zip - Terracota	12	PIEZA	145.31
PED-182	1	PRO-010	Pañuelo Alpaca Heritage - Burdeos	59	PIEZA	212.02
PED-182	2	PRO-008	Mantón Seda-Alpaca - Topacio	37	PIEZA	219.43
PED-182	3	PRO-004	Cuello Alpaca Trenzado - Gris	22	PIEZA	37.6
PED-183	1	PRO-012	Gorro Baby Alpaca Tejido - Gris	72	PIEZA	218.94
PED-183	2	PRO-016	Pashmina Ultra Light - Beige	43	PIEZA	88.81
PED-183	3	PRO-013	Pashmina Mezcla Seda - Camel	27	PIEZA	48.51
PED-184	1	PRO-015	Bolso Alpaca Artesanal - Gris	20	PIEZA	175.6
PED-184	2	PRO-002	Ruana Térmica Premium - Natural	7	PIEZA	148.46
PED-184	3	PRO-019	Pañuelo Seda Peruana - Verde Oliva	35	PIEZA	200.08
PED-184	4	PRO-019	Pañuelo Seda Peruana - Gris	94	PIEZA	200.08
PED-185	1	PRO-008	Mantón Seda-Alpaca - Miel	27	PIEZA	219.43
PED-185	2	PRO-014	Ruana Classic Wool - Verde Oliva	28	PIEZA	32.84
PED-186	1	PRO-012	Gorro Baby Alpaca Tejido - Topacio	92	PIEZA	218.94
PED-186	2	PRO-005	Chaleco Andino Merino - Verde Oliva	19	PIEZA	165.42
PED-187	1	PRO-011	Rebozo Andino Largo - Camel	65	PIEZA	137.71
PED-187	2	PRO-006	Bufanda Lana Puna - Perlado	29	PIEZA	159.75
PED-187	3	PRO-019	Pañuelo Seda Peruana - Gris	15	PIEZA	200.08
PED-187	4	PRO-020	Poncho Infantil Alpaca - Camel	56	PIEZA	124.79
PED-188	1	PRO-019	Pañuelo Seda Peruana - Perlado	89	PIEZA	200.08
PED-188	2	PRO-006	Bufanda Lana Puna - Camel	42	PIEZA	159.75
PED-188	3	PRO-020	Poncho Infantil Alpaca - Rosa Polvo	58	PIEZA	124.79
PED-188	4	PRO-020	Poncho Infantil Alpaca - Plata	53	PIEZA	124.79
PED-189	1	PRO-020	Poncho Infantil Alpaca - Plata	10	PIEZA	124.79
PED-189	2	PRO-005	Chaleco Andino Merino - Perlado	38	PIEZA	165.42
PED-190	1	PRO-016	Pashmina Ultra Light - Rosa Polvo	23	PIEZA	88.81
PED-190	2	PRO-004	Cuello Alpaca Trenzado - Verde Oliva	83	PIEZA	37.6
PED-190	3	PRO-014	Ruana Classic Wool - Gris Oxford	45	PIEZA	32.84
PED-191	1	PRO-010	Pañuelo Alpaca Heritage - Perlado	69	PIEZA	212.02
PED-191	2	PRO-019	Pañuelo Seda Peruana - Verde Oliva	44	PIEZA	200.08
PED-191	3	PRO-011	Rebozo Andino Largo - Caramelo	48	PIEZA	137.71
PED-191	4	PRO-009	Chompa Baby Alpaca Zip - Gris Oxford	45	PIEZA	145.31
PED-192	1	PRO-017	Chaleco Tejido Liviano - Gris	79	PIEZA	194.83
PED-192	2	PRO-006	Bufanda Lana Puna - Gris	11	PIEZA	159.75
PED-192	3	PRO-013	Pashmina Mezcla Seda - Rosa Polvo	53	PIEZA	48.51
PED-193	1	PRO-005	Chaleco Andino Merino - Miel	36	PIEZA	165.42
PED-193	2	PRO-009	Chompa Baby Alpaca Zip - Chocolate	56	PIEZA	145.31
PED-193	3	PRO-005	Chaleco Andino Merino - Burdeos	86	PIEZA	165.42
PED-193	4	PRO-014	Ruana Classic Wool - Natural	48	PIEZA	32.84
PED-194	1	PRO-015	Bolso Alpaca Artesanal - Perlado	22	PIEZA	175.6
PED-194	2	PRO-009	Chompa Baby Alpaca Zip - Chocolate	26	PIEZA	145.31
PED-194	3	PRO-003	Pashmina Baby Alpaca Suave - Camel	23	PIEZA	208.63
PED-195	1	PRO-006	Bufanda Lana Puna - Burdeos	67	PIEZA	159.75
PED-195	2	PRO-001	Pashmina Alpaca Royal Classic - Crema	29	PIEZA	85.26
PED-195	3	PRO-018	Manta Decorativa Alpaca - Gris	53	PIEZA	181.5
PED-196	1	PRO-008	Mantón Seda-Alpaca - Gris	10	PIEZA	219.43
PED-196	2	PRO-011	Rebozo Andino Largo - Beige	96	PIEZA	137.71
PED-196	3	PRO-002	Ruana Térmica Premium - Verde Oliva	54	PIEZA	148.46
PED-196	4	PRO-011	Rebozo Andino Largo - Crema	97	PIEZA	137.71
PED-197	1	PRO-019	Pañuelo Seda Peruana - Burdeos	72	PIEZA	200.08
PED-197	2	PRO-020	Poncho Infantil Alpaca - Rosa Polvo	12	PIEZA	124.79
PED-197	3	PRO-011	Rebozo Andino Largo - Caramelo	66	PIEZA	137.71
PED-197	4	PRO-005	Chaleco Andino Merino - Verde Oliva	66	PIEZA	165.42
PED-198	1	PRO-013	Pashmina Mezcla Seda - Natural	20	PIEZA	48.51
PED-198	2	PRO-018	Manta Decorativa Alpaca - Beige	15	PIEZA	181.5
PED-198	3	PRO-007	Poncho Alpaca Travel - Plata	52	PIEZA	75.43
PED-198	4	PRO-003	Pashmina Baby Alpaca Suave - Natural	41	PIEZA	208.63
PED-199	1	PRO-003	Pashmina Baby Alpaca Suave - Natural	14	PIEZA	208.63
PED-199	2	PRO-013	Pashmina Mezcla Seda - Rosa Polvo	52	PIEZA	48.51
PED-199	3	PRO-003	Pashmina Baby Alpaca Suave - Camel	95	PIEZA	208.63
PED-200	1	PRO-012	Gorro Baby Alpaca Tejido - Verde Oliva	63	PIEZA	218.94
PED-200	2	PRO-019	Pañuelo Seda Peruana - Perlado	63	PIEZA	200.08
\.


--
-- Data for Name: pedidos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.pedidos (codigo_pedido, fecha_hora_recepcion, codigo_cliente, canal_ingreso, vendedor_responsable, moneda_codigo, condicion_pago, incoterm, fecha_entrega_prevista, estado) FROM stdin;
PED-001	2025-09-07 15:01:00	CL-030	CORREO	TR-002	EUR	Crédito 60 días	DDP	2025-10-09	ENTREGADO
PED-002	2026-01-06 09:36:00	CL-020	WEB	TR-007	PEN	Crédito 30 días	CPT	2026-02-01	CANCELADO
PED-003	2025-12-08 08:49:00	CL-007	CORREO	TR-006	USD	Crédito 90 días	FOB	2026-01-02	CONFIRMADO
PED-004	2025-10-24 06:41:00	CL-019	BROKER	TR-001	EUR	Contado	FOB	2025-12-03	DESPACHADO
PED-005	2025-09-24 08:05:00	CL-024	OTRO	TR-007	PEN	Crédito 30 días	CIF	2025-10-15	ENTREGADO
PED-006	2025-11-12 18:46:00	CL-016	WHATSAPP	TR-005	USD	Crédito 90 días	FOB	2025-12-12	DESPACHADO
PED-007	2026-01-22 08:17:00	CL-008	FERIA	TR-001	EUR	Contado	CPT	2026-02-06	ENTREGADO
PED-008	2026-02-28 07:17:00	CL-008	BROKER	TR-002	EUR	Contado	CPT	2026-03-22	DESPACHADO
PED-009	2025-07-27 06:52:00	CL-008	BROKER	TR-008	EUR	Crédito 90 días	CPT	2025-08-11	PREPARACION
PED-010	2025-10-19 16:43:00	CL-013	FERIA	TR-002	EUR	Crédito 60 días	DDP	2025-11-20	CONFIRMADO
PED-011	2025-06-28 13:19:00	CL-019	FERIA	TR-002	EUR	Crédito 30 días	CIF	2025-07-13	ENTREGADO
PED-012	2026-01-10 16:56:00	CL-006	BROKER	TR-010	USD	Crédito 60 días	EXW	2026-02-04	DESPACHADO
PED-013	2026-05-12 14:47:00	CL-004	CORREO	TR-010	PEN	Crédito 60 días	CPT	2026-06-18	DESPACHADO
PED-014	2026-03-07 10:52:00	CL-006	OTRO	TR-004	USD	Crédito 30 días	DAP	2026-04-10	CONFIRMADO
PED-015	2025-12-17 14:04:00	CL-023	OTRO	TR-009	EUR	Crédito 90 días	EXW	2026-01-06	CONFIRMADO
PED-016	2026-02-11 16:30:00	CL-022	WHATSAPP	TR-002	PEN	Crédito 60 días	CPT	2026-03-08	CONFIRMADO
PED-017	2026-05-24 13:24:00	CL-011	OTRO	TR-002	PEN	Crédito 60 días	DDP	2026-06-12	CONFIRMADO
PED-018	2026-05-16 17:58:00	CL-011	OTRO	TR-003	PEN	Contado	DDP	2026-06-23	COTIZADO
PED-019	2025-07-05 13:27:00	CL-018	FERIA	TR-003	PEN	Crédito 30 días	FOB	2025-08-09	EN_PRODUCCION
PED-020	2026-02-12 10:25:00	CL-030	CORREO	TR-010	EUR	Crédito 30 días	DDP	2026-03-18	PREPARACION
PED-021	2026-03-09 08:07:00	CL-014	CORREO	TR-007	USD	Crédito 90 días	DDP	2026-04-07	PREPARACION
PED-022	2026-05-28 17:52:00	CL-007	WHATSAPP	TR-008	USD	Crédito 90 días	DAP	2026-06-23	PREPARACION
PED-023	2026-02-28 06:42:00	CL-022	CORREO	TR-007	PEN	Crédito 90 días	DDP	2026-03-24	PREPARACION
PED-024	2025-07-14 09:49:00	CL-009	WEB	TR-005	PEN	Contado	CIF	2025-08-15	PREPARACION
PED-025	2026-03-10 11:04:00	CL-009	WHATSAPP	TR-010	PEN	Crédito 90 días	CIF	2026-04-08	CONFIRMADO
PED-026	2025-06-16 08:23:00	CL-010	WEB	TR-010	PEN	Crédito 30 días	EXW	2025-07-02	COTIZADO
PED-027	2026-07-07 15:45:00	CL-025	WHATSAPP	TR-009	PEN	Crédito 30 días	DAP	2026-08-02	CONFIRMADO
PED-028	2025-10-03 11:15:00	CL-019	WEB	TR-005	EUR	Contado	EXW	2025-11-12	COTIZADO
PED-029	2026-05-01 13:38:00	CL-003	FERIA	TR-006	EUR	Crédito 60 días	DAP	2026-05-23	CONFIRMADO
PED-030	2026-01-07 06:44:00	CL-028	CORREO	TR-001	EUR	Contado	EXW	2026-01-27	DESPACHADO
PED-031	2025-08-13 06:52:00	CL-025	OTRO	TR-003	PEN	Crédito 60 días	CPT	2025-09-27	CERRADO
PED-032	2026-06-17 18:14:00	CL-026	CORREO	TR-002	EUR	Crédito 60 días	CIF	2026-07-25	CERRADO
PED-033	2025-11-01 09:56:00	CL-022	OTRO	TR-003	PEN	Contado	DAP	2025-11-25	COTIZADO
PED-034	2025-08-30 13:20:00	CL-014	CORREO	TR-002	USD	Contado	CIF	2025-10-05	DESPACHADO
PED-035	2025-12-20 17:14:00	CL-006	WHATSAPP	TR-009	USD	Crédito 90 días	CIF	2026-01-13	EN_PRODUCCION
PED-036	2025-12-18 09:53:00	CL-004	WEB	TR-010	PEN	Contado	CIF	2026-01-21	ENTREGADO
PED-037	2026-03-23 06:25:00	CL-015	WHATSAPP	TR-004	EUR	Crédito 90 días	DAP	2026-05-01	CONFIRMADO
PED-038	2026-03-07 13:20:00	CL-026	OTRO	TR-008	EUR	Crédito 90 días	EXW	2026-04-21	EN_PRODUCCION
PED-039	2026-06-18 17:54:00	CL-007	WHATSAPP	TR-006	USD	Contado	EXW	2026-08-01	EN_PRODUCCION
PED-040	2025-10-13 15:06:00	CL-009	BROKER	TR-003	PEN	Contado	DDP	2025-11-01	COTIZADO
PED-041	2026-04-11 08:09:00	CL-007	FERIA	TR-002	USD	Crédito 90 días	FOB	2026-05-01	EN_PRODUCCION
PED-042	2025-09-18 08:40:00	CL-029	WEB	TR-010	USD	Crédito 60 días	CPT	2025-10-29	EN_PRODUCCION
PED-043	2026-04-07 10:02:00	CL-017	WEB	TR-001	PEN	Contado	CPT	2026-05-12	EN_PRODUCCION
PED-044	2025-10-21 09:41:00	CL-028	OTRO	TR-009	EUR	Crédito 90 días	FOB	2025-11-24	EN_PRODUCCION
PED-045	2025-09-02 17:05:00	CL-004	WEB	TR-002	PEN	Crédito 30 días	DDP	2025-09-22	PREPARACION
PED-046	2025-11-26 18:41:00	CL-019	FERIA	TR-006	EUR	Crédito 60 días	CPT	2025-12-27	COTIZADO
PED-047	2025-11-25 16:51:00	CL-007	WEB	TR-007	USD	Crédito 90 días	EXW	2025-12-31	DESPACHADO
PED-048	2026-06-10 12:30:00	CL-023	WHATSAPP	TR-007	EUR	Crédito 90 días	CIF	2026-07-21	CONFIRMADO
PED-049	2026-05-18 12:44:00	CL-016	FERIA	TR-009	USD	Contado	CPT	2026-06-08	EN_PRODUCCION
PED-050	2025-11-21 12:41:00	CL-014	FERIA	TR-002	USD	Crédito 90 días	EXW	2025-12-11	CANCELADO
PED-051	2026-01-25 18:05:00	CL-027	OTRO	TR-002	EUR	Crédito 30 días	CPT	2026-02-20	PREPARACION
PED-052	2026-05-12 10:49:00	CL-014	CORREO	TR-006	USD	Crédito 90 días	DDP	2026-06-22	COTIZADO
PED-053	2025-07-28 11:46:00	CL-002	BROKER	TR-010	USD	Contado	CPT	2025-08-13	COTIZADO
PED-054	2025-11-24 13:44:00	CL-014	WHATSAPP	TR-005	USD	Contado	CPT	2025-12-28	COTIZADO
PED-055	2026-04-23 17:19:00	CL-003	FERIA	TR-006	EUR	Crédito 60 días	FOB	2026-05-21	ENTREGADO
PED-056	2026-04-22 15:21:00	CL-019	FERIA	TR-007	EUR	Crédito 30 días	DAP	2026-05-24	CONFIRMADO
PED-057	2025-12-10 14:08:00	CL-016	BROKER	TR-004	USD	Crédito 30 días	FOB	2026-01-06	DESPACHADO
PED-058	2026-01-01 12:12:00	CL-021	CORREO	TR-007	USD	Crédito 60 días	DDP	2026-02-05	DESPACHADO
PED-059	2026-01-14 09:50:00	CL-008	FERIA	TR-010	EUR	Crédito 30 días	DDP	2026-02-03	PREPARACION
PED-060	2025-11-23 10:44:00	CL-025	WEB	TR-005	PEN	Crédito 90 días	DAP	2025-12-22	PREPARACION
PED-061	2026-02-04 16:10:00	CL-012	BROKER	TR-007	PEN	Crédito 60 días	DAP	2026-03-18	ENTREGADO
PED-062	2026-06-25 15:30:00	CL-008	CORREO	TR-010	EUR	Crédito 30 días	DDP	2026-07-24	PREPARACION
PED-063	2026-02-09 08:11:00	CL-017	FERIA	TR-008	PEN	Crédito 90 días	CPT	2026-02-26	CONFIRMADO
PED-064	2025-09-07 18:25:00	CL-011	WHATSAPP	TR-003	PEN	Crédito 60 días	EXW	2025-10-17	ENTREGADO
PED-065	2026-03-13 14:47:00	CL-013	WHATSAPP	TR-006	EUR	Contado	DDP	2026-04-03	DESPACHADO
PED-066	2025-10-04 11:36:00	CL-003	OTRO	TR-008	EUR	Crédito 90 días	CIF	2025-11-05	CONFIRMADO
PED-067	2025-08-01 16:26:00	CL-001	FERIA	TR-003	EUR	Crédito 30 días	DAP	2025-08-29	CONFIRMADO
PED-068	2025-06-11 12:36:00	CL-023	CORREO	TR-007	EUR	Contado	DDP	2025-07-05	DESPACHADO
PED-069	2025-09-26 16:13:00	CL-011	WEB	TR-006	PEN	Contado	EXW	2025-10-17	CONFIRMADO
PED-070	2025-10-09 14:07:00	CL-012	FERIA	TR-008	PEN	Crédito 30 días	FOB	2025-11-23	CERRADO
PED-071	2025-12-04 07:50:00	CL-024	CORREO	TR-003	PEN	Crédito 60 días	DAP	2025-12-24	EN_PRODUCCION
PED-072	2025-11-13 16:34:00	CL-009	BROKER	TR-003	PEN	Crédito 30 días	CPT	2025-12-09	ENTREGADO
PED-073	2025-08-22 12:20:00	CL-027	BROKER	TR-004	EUR	Contado	DAP	2025-09-06	EN_PRODUCCION
PED-074	2026-07-03 06:12:00	CL-027	OTRO	TR-004	EUR	Crédito 60 días	CIF	2026-08-10	CONFIRMADO
PED-075	2026-06-11 15:38:00	CL-010	CORREO	TR-004	PEN	Contado	FOB	2026-07-26	CERRADO
PED-076	2025-10-31 07:34:00	CL-022	BROKER	TR-008	PEN	Crédito 60 días	DAP	2025-12-08	COTIZADO
PED-077	2025-07-28 16:29:00	CL-029	BROKER	TR-005	USD	Contado	EXW	2025-08-25	EN_PRODUCCION
PED-078	2025-07-24 18:52:00	CL-022	FERIA	TR-005	PEN	Contado	DDP	2025-08-30	EN_PRODUCCION
PED-079	2026-05-24 16:16:00	CL-011	WHATSAPP	TR-008	PEN	Crédito 90 días	EXW	2026-07-02	COTIZADO
PED-080	2025-11-08 15:31:00	CL-003	WHATSAPP	TR-007	EUR	Crédito 60 días	DAP	2025-12-13	EN_PRODUCCION
PED-081	2025-08-19 16:17:00	CL-008	FERIA	TR-009	EUR	Crédito 60 días	EXW	2025-09-03	PREPARACION
PED-082	2025-10-16 15:53:00	CL-008	FERIA	TR-008	EUR	Contado	DDP	2025-11-01	DESPACHADO
PED-083	2025-12-26 12:44:00	CL-019	WHATSAPP	TR-007	EUR	Crédito 60 días	CIF	2026-01-25	ENTREGADO
PED-084	2026-03-16 11:54:00	CL-026	WHATSAPP	TR-010	EUR	Contado	EXW	2026-04-02	DESPACHADO
PED-085	2025-12-17 18:28:00	CL-015	CORREO	TR-009	EUR	Crédito 30 días	CPT	2026-01-31	ENTREGADO
PED-086	2025-12-17 10:31:00	CL-016	WEB	TR-010	USD	Crédito 30 días	CPT	2026-01-26	COTIZADO
PED-087	2026-03-05 08:41:00	CL-024	OTRO	TR-010	PEN	Crédito 30 días	FOB	2026-03-30	ENTREGADO
PED-088	2025-08-30 12:52:00	CL-022	WEB	TR-006	PEN	Crédito 30 días	DAP	2025-09-21	CERRADO
PED-089	2025-10-24 14:18:00	CL-009	BROKER	TR-007	PEN	Crédito 30 días	CIF	2025-11-17	ENTREGADO
PED-090	2026-06-28 09:49:00	CL-022	OTRO	TR-009	PEN	Crédito 30 días	CIF	2026-07-19	EN_PRODUCCION
PED-091	2025-06-13 13:04:00	CL-011	WHATSAPP	TR-008	PEN	Crédito 90 días	DDP	2025-07-24	CONFIRMADO
PED-092	2026-02-01 08:29:00	CL-021	WEB	TR-008	USD	Crédito 60 días	EXW	2026-03-05	PREPARACION
PED-093	2025-12-04 13:35:00	CL-024	FERIA	TR-010	PEN	Crédito 90 días	CIF	2026-01-15	ENTREGADO
PED-094	2025-10-04 17:08:00	CL-011	FERIA	TR-008	PEN	Crédito 30 días	CIF	2025-11-12	DESPACHADO
PED-095	2026-05-20 09:07:00	CL-023	WHATSAPP	TR-005	EUR	Crédito 30 días	DAP	2026-06-25	EN_PRODUCCION
PED-096	2025-07-06 08:08:00	CL-029	WEB	TR-006	USD	Contado	CPT	2025-08-09	COTIZADO
PED-097	2025-06-09 15:57:00	CL-026	FERIA	TR-008	EUR	Crédito 90 días	EXW	2025-07-12	EN_PRODUCCION
PED-098	2026-06-26 07:15:00	CL-026	WHATSAPP	TR-003	EUR	Crédito 30 días	CIF	2026-07-13	DESPACHADO
PED-099	2026-05-26 18:04:00	CL-023	WHATSAPP	TR-002	EUR	Crédito 60 días	CIF	2026-06-16	PREPARACION
PED-100	2026-05-24 16:38:00	CL-030	CORREO	TR-006	EUR	Crédito 90 días	DDP	2026-06-29	COTIZADO
PED-101	2026-03-28 08:02:00	CL-007	WEB	TR-004	USD	Contado	DAP	2026-05-04	ENTREGADO
PED-102	2026-01-09 08:31:00	CL-016	CORREO	TR-007	USD	Crédito 30 días	CIF	2026-02-14	DESPACHADO
PED-103	2026-03-23 18:21:00	CL-018	WHATSAPP	TR-006	PEN	Crédito 90 días	EXW	2026-04-29	CONFIRMADO
PED-104	2026-05-31 08:23:00	CL-026	CORREO	TR-005	EUR	Crédito 60 días	DAP	2026-07-12	EN_PRODUCCION
PED-105	2025-07-11 11:29:00	CL-025	WHATSAPP	TR-007	PEN	Contado	DAP	2025-08-19	CONFIRMADO
PED-106	2026-04-27 11:25:00	CL-021	WEB	TR-007	USD	Crédito 30 días	DDP	2026-05-17	CONFIRMADO
PED-107	2026-05-22 08:35:00	CL-026	CORREO	TR-007	EUR	Contado	EXW	2026-07-02	CERRADO
PED-108	2026-02-16 08:25:00	CL-029	WHATSAPP	TR-006	USD	Crédito 30 días	DDP	2026-03-09	PREPARACION
PED-109	2026-04-05 18:10:00	CL-015	FERIA	TR-007	EUR	Crédito 90 días	DAP	2026-05-19	CONFIRMADO
PED-110	2026-06-30 06:57:00	CL-001	WEB	TR-005	EUR	Crédito 90 días	EXW	2026-07-18	ENTREGADO
PED-111	2026-03-06 08:23:00	CL-027	WEB	TR-008	EUR	Crédito 60 días	CPT	2026-04-11	COTIZADO
PED-112	2025-07-15 15:16:00	CL-012	WHATSAPP	TR-007	PEN	Crédito 90 días	CIF	2025-08-27	CERRADO
PED-113	2025-10-02 18:25:00	CL-023	WHATSAPP	TR-005	EUR	Crédito 30 días	DDP	2025-10-26	DESPACHADO
PED-114	2025-12-14 18:34:00	CL-009	CORREO	TR-008	PEN	Crédito 90 días	DAP	2026-01-22	PREPARACION
PED-115	2025-11-17 12:07:00	CL-010	WHATSAPP	TR-010	PEN	Crédito 60 días	FOB	2025-12-23	DESPACHADO
PED-116	2025-08-01 06:10:00	CL-029	BROKER	TR-003	USD	Crédito 60 días	EXW	2025-08-18	DESPACHADO
PED-117	2025-10-13 12:03:00	CL-012	FERIA	TR-004	PEN	Crédito 90 días	FOB	2025-11-21	ENTREGADO
PED-118	2026-05-22 14:59:00	CL-028	BROKER	TR-010	EUR	Crédito 60 días	DDP	2026-06-27	EN_PRODUCCION
PED-119	2025-09-13 18:29:00	CL-018	BROKER	TR-006	PEN	Crédito 30 días	EXW	2025-10-16	CERRADO
PED-120	2026-06-16 16:27:00	CL-026	CORREO	TR-002	EUR	Crédito 30 días	CPT	2026-07-07	CONFIRMADO
PED-121	2025-09-13 14:39:00	CL-006	WHATSAPP	TR-007	USD	Crédito 90 días	FOB	2025-09-28	CERRADO
PED-122	2026-04-07 09:23:00	CL-013	OTRO	TR-008	EUR	Contado	FOB	2026-04-26	EN_PRODUCCION
PED-123	2025-07-17 17:58:00	CL-025	CORREO	TR-004	PEN	Crédito 30 días	DDP	2025-08-06	CONFIRMADO
PED-124	2026-06-06 08:09:00	CL-018	WHATSAPP	TR-006	PEN	Crédito 30 días	EXW	2026-07-08	EN_PRODUCCION
PED-125	2025-10-26 13:33:00	CL-005	FERIA	TR-001	EUR	Contado	CPT	2025-12-05	EN_PRODUCCION
PED-126	2025-09-25 13:16:00	CL-005	FERIA	TR-001	EUR	Contado	DAP	2025-10-25	DESPACHADO
PED-127	2025-06-13 13:25:00	CL-017	BROKER	TR-006	PEN	Crédito 90 días	DAP	2025-07-08	CONFIRMADO
PED-128	2026-06-08 13:50:00	CL-002	WHATSAPP	TR-005	USD	Crédito 60 días	DAP	2026-06-25	PREPARACION
PED-129	2026-01-24 08:59:00	CL-008	OTRO	TR-004	EUR	Crédito 90 días	DDP	2026-02-11	EN_PRODUCCION
PED-130	2025-08-24 10:21:00	CL-003	CORREO	TR-001	EUR	Crédito 30 días	DDP	2025-09-11	DESPACHADO
PED-131	2026-05-22 13:51:00	CL-022	WEB	TR-003	PEN	Crédito 90 días	DDP	2026-06-20	CONFIRMADO
PED-132	2026-06-09 15:19:00	CL-004	OTRO	TR-009	PEN	Contado	EXW	2026-07-23	COTIZADO
PED-133	2025-06-17 18:16:00	CL-003	WHATSAPP	TR-001	EUR	Contado	DAP	2025-07-14	COTIZADO
PED-134	2025-08-15 06:56:00	CL-016	WHATSAPP	TR-006	USD	Contado	DDP	2025-09-03	ENTREGADO
PED-135	2026-01-29 12:59:00	CL-021	BROKER	TR-002	USD	Crédito 60 días	DDP	2026-02-27	DESPACHADO
PED-136	2025-08-22 12:13:00	CL-009	WHATSAPP	TR-007	PEN	Crédito 30 días	CIF	2025-09-29	ENTREGADO
PED-137	2026-07-02 15:47:00	CL-020	CORREO	TR-008	PEN	Crédito 60 días	CPT	2026-08-08	EN_PRODUCCION
PED-138	2026-05-23 10:52:00	CL-022	WHATSAPP	TR-003	PEN	Crédito 90 días	CIF	2026-06-19	PREPARACION
PED-139	2025-10-16 17:03:00	CL-022	CORREO	TR-006	PEN	Crédito 30 días	FOB	2025-11-04	EN_PRODUCCION
PED-140	2026-01-27 09:46:00	CL-004	WHATSAPP	TR-001	PEN	Crédito 60 días	EXW	2026-03-05	EN_PRODUCCION
PED-141	2026-05-20 08:36:00	CL-024	OTRO	TR-005	PEN	Crédito 30 días	DDP	2026-06-09	EN_PRODUCCION
PED-142	2025-12-06 11:26:00	CL-005	OTRO	TR-002	EUR	Crédito 90 días	DDP	2026-01-02	CERRADO
PED-143	2025-08-22 13:14:00	CL-013	WHATSAPP	TR-005	EUR	Crédito 60 días	FOB	2025-09-20	DESPACHADO
PED-144	2026-05-09 15:36:00	CL-007	WEB	TR-007	USD	Contado	FOB	2026-06-11	ENTREGADO
PED-145	2025-07-18 18:16:00	CL-020	BROKER	TR-002	PEN	Crédito 60 días	DDP	2025-08-27	CANCELADO
PED-146	2026-02-06 09:50:00	CL-022	WEB	TR-001	PEN	Crédito 30 días	FOB	2026-03-06	COTIZADO
PED-147	2026-03-12 17:10:00	CL-025	OTRO	TR-008	PEN	Crédito 30 días	FOB	2026-03-27	PREPARACION
PED-148	2026-06-01 14:56:00	CL-023	BROKER	TR-009	EUR	Crédito 90 días	DDP	2026-07-07	ENTREGADO
PED-149	2025-06-23 12:31:00	CL-027	WHATSAPP	TR-003	EUR	Crédito 60 días	EXW	2025-08-04	DESPACHADO
PED-150	2026-04-27 10:48:00	CL-004	WEB	TR-009	PEN	Crédito 30 días	EXW	2026-05-21	PREPARACION
PED-151	2025-09-29 12:09:00	CL-019	WEB	TR-002	EUR	Crédito 60 días	DDP	2025-11-08	CONFIRMADO
PED-152	2025-10-06 14:12:00	CL-016	OTRO	TR-008	USD	Crédito 30 días	EXW	2025-11-02	DESPACHADO
PED-153	2026-05-09 07:30:00	CL-028	WEB	TR-001	EUR	Crédito 90 días	DAP	2026-06-05	CONFIRMADO
PED-154	2025-12-20 17:14:00	CL-011	WHATSAPP	TR-002	PEN	Crédito 30 días	FOB	2026-01-29	CANCELADO
PED-155	2026-03-06 06:38:00	CL-029	WHATSAPP	TR-002	USD	Crédito 30 días	DDP	2026-03-27	CERRADO
PED-156	2025-07-10 10:38:00	CL-005	CORREO	TR-001	EUR	Crédito 90 días	DDP	2025-07-27	CERRADO
PED-157	2026-02-22 09:23:00	CL-007	FERIA	TR-001	USD	Crédito 30 días	DDP	2026-03-21	DESPACHADO
PED-158	2026-05-08 14:47:00	CL-008	BROKER	TR-008	EUR	Contado	EXW	2026-06-20	EN_PRODUCCION
PED-159	2025-10-09 15:51:00	CL-001	FERIA	TR-008	EUR	Contado	DDP	2025-10-29	CONFIRMADO
PED-160	2025-10-24 06:57:00	CL-018	FERIA	TR-001	PEN	Crédito 30 días	CPT	2025-11-19	PREPARACION
PED-161	2026-02-16 10:40:00	CL-025	CORREO	TR-005	PEN	Crédito 60 días	FOB	2026-03-31	EN_PRODUCCION
PED-162	2025-06-09 13:28:00	CL-009	BROKER	TR-005	PEN	Contado	CIF	2025-07-08	COTIZADO
PED-163	2026-04-02 08:22:00	CL-014	BROKER	TR-003	USD	Contado	FOB	2026-04-17	ENTREGADO
PED-164	2025-06-26 17:10:00	CL-009	BROKER	TR-010	PEN	Crédito 30 días	CIF	2025-08-07	DESPACHADO
PED-165	2026-01-11 09:48:00	CL-022	WHATSAPP	TR-010	PEN	Crédito 60 días	DDP	2026-02-08	DESPACHADO
PED-166	2026-05-04 08:11:00	CL-005	OTRO	TR-002	EUR	Crédito 90 días	CIF	2026-05-26	CERRADO
PED-167	2025-10-24 11:28:00	CL-021	BROKER	TR-002	USD	Contado	DDP	2025-11-28	CERRADO
PED-168	2026-03-22 12:32:00	CL-005	OTRO	TR-010	EUR	Crédito 60 días	EXW	2026-04-21	DESPACHADO
PED-169	2026-03-31 12:12:00	CL-013	WEB	TR-008	EUR	Crédito 90 días	DDP	2026-04-19	ENTREGADO
PED-170	2026-02-21 10:24:00	CL-021	BROKER	TR-008	USD	Crédito 30 días	CIF	2026-04-07	DESPACHADO
PED-171	2025-07-20 09:51:00	CL-024	FERIA	TR-009	PEN	Crédito 30 días	CIF	2025-08-17	CERRADO
PED-172	2025-12-31 06:20:00	CL-018	BROKER	TR-007	PEN	Contado	DDP	2026-02-11	PREPARACION
PED-173	2025-12-14 12:37:00	CL-017	OTRO	TR-010	PEN	Crédito 60 días	DAP	2026-01-17	ENTREGADO
PED-174	2025-06-13 14:10:00	CL-015	FERIA	TR-006	EUR	Crédito 30 días	DAP	2025-07-22	COTIZADO
PED-175	2026-03-20 06:20:00	CL-013	BROKER	TR-003	EUR	Contado	FOB	2026-04-08	ENTREGADO
PED-176	2025-11-18 10:55:00	CL-001	BROKER	TR-010	EUR	Crédito 30 días	DAP	2025-12-11	CERRADO
PED-177	2026-01-11 11:43:00	CL-017	OTRO	TR-010	PEN	Crédito 90 días	CPT	2026-02-01	CONFIRMADO
PED-178	2025-06-03 15:26:00	CL-027	CORREO	TR-004	EUR	Contado	EXW	2025-07-03	CONFIRMADO
PED-179	2026-05-05 17:59:00	CL-024	FERIA	TR-006	PEN	Crédito 60 días	EXW	2026-06-05	CONFIRMADO
PED-180	2026-03-30 09:44:00	CL-005	WEB	TR-001	EUR	Contado	CIF	2026-05-11	ENTREGADO
PED-181	2025-06-14 08:30:00	CL-025	CORREO	TR-003	PEN	Crédito 30 días	DAP	2025-07-28	CERRADO
PED-182	2026-04-15 07:23:00	CL-014	BROKER	TR-005	USD	Crédito 90 días	CPT	2026-05-14	CERRADO
PED-183	2025-06-28 13:45:00	CL-004	WEB	TR-004	PEN	Crédito 30 días	FOB	2025-07-20	ENTREGADO
PED-184	2025-06-13 18:04:00	CL-011	CORREO	TR-010	PEN	Contado	FOB	2025-07-23	CERRADO
PED-185	2026-02-04 10:03:00	CL-005	FERIA	TR-004	EUR	Crédito 90 días	DDP	2026-03-06	ENTREGADO
PED-186	2026-04-19 18:42:00	CL-022	WEB	TR-001	PEN	Crédito 30 días	FOB	2026-05-24	CERRADO
PED-187	2025-07-02 18:01:00	CL-018	BROKER	TR-003	PEN	Contado	FOB	2025-07-25	ENTREGADO
PED-188	2026-03-13 09:21:00	CL-029	FERIA	TR-009	USD	Crédito 30 días	CIF	2026-04-20	EN_PRODUCCION
PED-189	2026-03-21 18:49:00	CL-001	WEB	TR-009	EUR	Contado	DDP	2026-04-12	PREPARACION
PED-190	2026-07-05 17:01:00	CL-013	WHATSAPP	TR-006	EUR	Crédito 90 días	CIF	2026-08-18	DESPACHADO
PED-191	2026-04-12 16:34:00	CL-018	WHATSAPP	TR-007	PEN	Contado	CPT	2026-05-16	DESPACHADO
PED-192	2025-06-13 15:41:00	CL-001	BROKER	TR-001	EUR	Crédito 60 días	CIF	2025-07-18	CONFIRMADO
PED-193	2026-06-29 11:14:00	CL-026	BROKER	TR-005	EUR	Crédito 30 días	DDP	2026-07-20	ENTREGADO
PED-194	2025-07-11 08:36:00	CL-005	WEB	TR-004	EUR	Crédito 30 días	DAP	2025-08-14	DESPACHADO
PED-195	2026-01-17 13:57:00	CL-020	FERIA	TR-002	PEN	Crédito 60 días	EXW	2026-02-25	CANCELADO
PED-196	2025-11-29 17:00:00	CL-029	BROKER	TR-008	USD	Crédito 30 días	FOB	2026-01-03	PREPARACION
PED-197	2026-01-20 14:32:00	CL-005	WEB	TR-009	EUR	Contado	DDP	2026-02-25	PREPARACION
PED-198	2025-12-15 13:27:00	CL-003	CORREO	TR-009	EUR	Crédito 30 días	FOB	2026-01-11	DESPACHADO
PED-199	2026-05-19 06:27:00	CL-011	OTRO	TR-001	PEN	Contado	DAP	2026-06-16	CONFIRMADO
PED-200	2026-07-06 15:04:00	CL-022	CORREO	TR-008	PEN	Contado	CIF	2026-08-01	CONFIRMADO
\.


--
-- Data for Name: permisos_laborales; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.permisos_laborales (id_permiso, codigo_trabajador, tipo_permiso, fecha_inicio, fecha_fin, motivo, estado, aprobado_por) FROM stdin;
1	TR-003	CAPACITACION	2026-03-08 08:00:00	2026-03-23 18:00:00	Motivo: CAPACITACION	APROBADO	TR-004
2	TR-004	PERMISO	2026-07-09 08:00:00	2026-07-23 18:00:00	Motivo: PERMISO	APROBADO	TR-005
3	TR-004	PERMISO	2026-04-28 08:00:00	2026-05-11 18:00:00	Motivo: PERMISO	CANCELADO	TR-004
4	TR-005	CAPACITACION	2026-12-23 08:00:00	2027-01-02 18:00:00	Motivo: CAPACITACION	APROBADO	TR-004
5	TR-007	PERMISO	2026-04-30 08:00:00	2026-05-15 18:00:00	Motivo: PERMISO	APROBADO	TR-003
6	TR-008	CAPACITACION	2026-07-29 08:00:00	2026-08-03 18:00:00	Motivo: CAPACITACION	SOLICITADO	TR-001
7	TR-008	CAPACITACION	2026-01-04 08:00:00	2026-01-14 18:00:00	Motivo: CAPACITACION	APROBADO	TR-005
8	TR-010	CAPACITACION	2026-04-16 08:00:00	2026-04-28 18:00:00	Motivo: CAPACITACION	RECHAZADO	TR-004
9	TR-011	VACACIONES	2026-03-21 08:00:00	2026-03-28 18:00:00	Motivo: VACACIONES	RECHAZADO	TR-003
10	TR-012	PERMISO	2026-10-17 08:00:00	2026-10-23 18:00:00	Motivo: PERMISO	RECHAZADO	TR-004
11	TR-012	VACACIONES	2026-07-31 08:00:00	2026-08-09 18:00:00	Motivo: VACACIONES	CANCELADO	TR-002
12	TR-013	CAPACITACION	2026-10-12 08:00:00	2026-10-20 18:00:00	Motivo: CAPACITACION	RECHAZADO	TR-003
13	TR-014	PERMISO	2026-12-28 08:00:00	2027-01-04 18:00:00	Motivo: PERMISO	SOLICITADO	TR-001
14	TR-014	CAPACITACION	2026-04-28 08:00:00	2026-05-06 18:00:00	Motivo: CAPACITACION	SOLICITADO	TR-001
15	TR-016	PERMISO	2026-06-23 08:00:00	2026-07-06 18:00:00	Motivo: PERMISO	APROBADO	TR-002
16	TR-016	PERMISO	2026-11-22 08:00:00	2026-11-23 18:00:00	Motivo: PERMISO	APROBADO	TR-002
17	TR-017	CAPACITACION	2026-08-11 08:00:00	2026-08-13 18:00:00	Motivo: CAPACITACION	APROBADO	TR-003
18	TR-019	VACACIONES	2026-11-08 08:00:00	2026-11-09 18:00:00	Motivo: VACACIONES	CANCELADO	TR-004
19	TR-020	CAPACITACION	2026-09-24 08:00:00	2026-09-29 18:00:00	Motivo: CAPACITACION	APROBADO	TR-002
20	TR-020	CAPACITACION	2026-09-11 08:00:00	2026-09-19 18:00:00	Motivo: CAPACITACION	APROBADO	TR-002
21	TR-021	CAPACITACION	2026-05-27 08:00:00	2026-05-31 18:00:00	Motivo: CAPACITACION	APROBADO	TR-005
22	TR-021	CAPACITACION	2026-09-22 08:00:00	2026-10-04 18:00:00	Motivo: CAPACITACION	SOLICITADO	TR-005
23	TR-023	VACACIONES	2026-07-04 08:00:00	2026-07-08 18:00:00	Motivo: VACACIONES	APROBADO	TR-002
24	TR-023	VACACIONES	2026-05-22 08:00:00	2026-06-04 18:00:00	Motivo: VACACIONES	CANCELADO	TR-003
25	TR-024	PERMISO	2026-07-27 08:00:00	2026-08-06 18:00:00	Motivo: PERMISO	SOLICITADO	TR-005
26	TR-024	VACACIONES	2026-12-27 08:00:00	2026-12-29 18:00:00	Motivo: VACACIONES	APROBADO	TR-005
27	TR-025	CAPACITACION	2026-10-14 08:00:00	2026-10-29 18:00:00	Motivo: CAPACITACION	RECHAZADO	TR-003
28	TR-026	VACACIONES	2026-11-07 08:00:00	2026-11-11 18:00:00	Motivo: VACACIONES	CANCELADO	TR-004
29	TR-027	VACACIONES	2026-05-14 08:00:00	2026-05-17 18:00:00	Motivo: VACACIONES	CANCELADO	TR-005
30	TR-027	VACACIONES	2026-10-14 08:00:00	2026-10-16 18:00:00	Motivo: VACACIONES	RECHAZADO	TR-003
31	TR-029	PERMISO	2026-10-03 08:00:00	2026-10-17 18:00:00	Motivo: PERMISO	RECHAZADO	TR-004
32	TR-029	PERMISO	2026-10-16 08:00:00	2026-10-24 18:00:00	Motivo: PERMISO	SOLICITADO	TR-003
33	TR-030	CAPACITACION	2026-08-24 08:00:00	2026-09-08 18:00:00	Motivo: CAPACITACION	APROBADO	TR-004
\.


--
-- Data for Name: producto_codigos_cliente; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.producto_codigos_cliente (codigo_producto, codigo_cliente, codigo_externo_cliente) FROM stdin;
PRO-001	CL-022	CL-022-PRO-001-240
PRO-001	CL-014	CL-014-PRO-001-757
PRO-001	CL-005	CL-005-PRO-001-925
PRO-001	CL-003	CL-003-PRO-001-525
PRO-002	CL-029	CL-029-PRO-002-535
PRO-002	CL-026	CL-026-PRO-002-738
PRO-002	CL-023	CL-023-PRO-002-284
PRO-002	CL-020	CL-020-PRO-002-565
PRO-003	CL-018	CL-018-PRO-003-463
PRO-003	CL-027	CL-027-PRO-003-331
PRO-003	CL-015	CL-015-PRO-003-290
PRO-003	CL-013	CL-013-PRO-003-534
PRO-004	CL-019	CL-019-PRO-004-610
PRO-005	CL-023	CL-023-PRO-005-375
PRO-005	CL-017	CL-017-PRO-005-520
PRO-006	CL-002	CL-002-PRO-006-821
PRO-006	CL-019	CL-019-PRO-006-477
PRO-006	CL-016	CL-016-PRO-006-215
PRO-007	CL-023	CL-023-PRO-007-848
PRO-007	CL-003	CL-003-PRO-007-639
PRO-007	CL-005	CL-005-PRO-007-979
PRO-007	CL-024	CL-024-PRO-007-868
PRO-008	CL-015	CL-015-PRO-008-635
PRO-008	CL-017	CL-017-PRO-008-724
PRO-008	CL-003	CL-003-PRO-008-190
PRO-009	CL-016	CL-016-PRO-009-859
PRO-009	CL-021	CL-021-PRO-009-779
PRO-010	CL-022	CL-022-PRO-010-748
PRO-011	CL-020	CL-020-PRO-011-451
PRO-011	CL-002	CL-002-PRO-011-647
PRO-011	CL-029	CL-029-PRO-011-897
PRO-012	CL-016	CL-016-PRO-012-564
PRO-013	CL-019	CL-019-PRO-013-461
PRO-013	CL-024	CL-024-PRO-013-917
PRO-013	CL-011	CL-011-PRO-013-401
PRO-013	CL-014	CL-014-PRO-013-396
PRO-014	CL-002	CL-002-PRO-014-711
PRO-014	CL-023	CL-023-PRO-014-867
PRO-015	CL-024	CL-024-PRO-015-366
PRO-015	CL-026	CL-026-PRO-015-162
PRO-015	CL-019	CL-019-PRO-015-744
PRO-016	CL-019	CL-019-PRO-016-398
PRO-016	CL-006	CL-006-PRO-016-928
PRO-016	CL-002	CL-002-PRO-016-855
PRO-016	CL-022	CL-022-PRO-016-739
PRO-017	CL-010	CL-010-PRO-017-596
PRO-018	CL-005	CL-005-PRO-018-617
PRO-019	CL-028	CL-028-PRO-019-902
PRO-020	CL-009	CL-009-PRO-020-387
PRO-020	CL-005	CL-005-PRO-020-381
PRO-020	CL-020	CL-020-PRO-020-978
PRO-021	CL-001	CL-001-PRO-021-718
PRO-021	CL-024	CL-024-PRO-021-278
PRO-021	CL-004	CL-004-PRO-021-705
PRO-022	CL-022	CL-022-PRO-022-478
PRO-022	CL-015	CL-015-PRO-022-927
PRO-023	CL-009	CL-009-PRO-023-817
PRO-023	CL-026	CL-026-PRO-023-341
PRO-024	CL-006	CL-006-PRO-024-133
PRO-024	CL-026	CL-026-PRO-024-451
PRO-024	CL-017	CL-017-PRO-024-186
PRO-024	CL-028	CL-028-PRO-024-248
PRO-025	CL-027	CL-027-PRO-025-870
PRO-025	CL-016	CL-016-PRO-025-522
\.


--
-- Data for Name: producto_composicion; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.producto_composicion (codigo_producto, codigo_materia, porcentaje, es_principal) FROM stdin;
PRO-001	MERINO	41	1
PRO-001	ALPACA_ROYAL	21	0
PRO-001	ALGODON	38	0
PRO-002	ALPACA_ROYAL	31	1
PRO-002	ALGODON	32	0
PRO-002	ALPACA	37	0
PRO-003	ALPACA	100	1
PRO-004	MEZCLA	68	1
PRO-004	ALPACA_ROYAL	32	0
PRO-005	MEZCLA	45	1
PRO-005	MERINO	44	0
PRO-005	ALGODON	11	0
PRO-006	ALPACA_ROYAL	63	1
PRO-006	MERINO	37	0
PRO-007	ALPACA	66	1
PRO-007	ALPACA_ROYAL	34	0
PRO-008	ALPACA	100	1
PRO-009	BABY_ALPACA	62	1
PRO-009	ALPACA	38	0
PRO-010	MERINO	39	1
PRO-010	ALPACA	12	0
PRO-010	MEZCLA	49	0
PRO-011	MEZCLA	30	1
PRO-011	MERINO	70	0
PRO-012	MERINO	100	1
PRO-013	MEZCLA	13	1
PRO-013	MERINO	18	0
PRO-013	ALPACA_ROYAL	69	0
PRO-014	MEZCLA	62	1
PRO-014	ALGODON	16	0
PRO-014	MERINO	22	0
PRO-015	ALGODON	24	1
PRO-015	ALPACA_ROYAL	24	0
PRO-015	MERINO	52	0
PRO-016	ALPACA_ROYAL	100	1
PRO-017	ALGODON	30	1
PRO-017	ALPACA	70	0
PRO-018	ALPACA_ROYAL	31	1
PRO-018	ALPACA	69	0
PRO-019	MERINO	100	1
PRO-020	ALPACA	30	1
PRO-020	MERINO	41	0
PRO-020	ALPACA_ROYAL	29	0
PRO-021	MERINO	34	1
PRO-021	MEZCLA	66	0
PRO-022	MEZCLA	49	1
PRO-022	ALPACA	35	0
PRO-022	MERINO	16	0
PRO-023	ALPACA	37	1
PRO-023	BABY_ALPACA	63	0
PRO-024	BABY_ALPACA	100	1
PRO-025	ALGODON	100	1
\.


--
-- Data for Name: producto_documentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.producto_documentos (id_documento, codigo_producto, tipo_documento, codigo_version, ubicacion_referencia, fecha_registro, motivo_cambio, observaciones, responsable) FROM stdin;
\.


--
-- Data for Name: producto_ficha_tecnica; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.producto_ficha_tecnica (codigo_producto, titulo_calibre_hilo, tejido_estructura, color_variante, dimensiones_medidas, peso_referencial, unidad_peso, acabados, empaque, especificaciones_calidad) FROM stdin;
PRO-001	Hilado 2/64 NM	Tejido calado	Rosa Polvo	71 x 185 cm	249.5	KG	Perchado	Bolsa de tela + caja	Estándar de calidad
PRO-002	Hilado 2/60 NM	Trenzado artesanal	Verde Oliva	75 x 155 cm	100.6	KG	Perchado	Bolsa de tela + caja	Estándar de calidad
PRO-003	Hilado 2/64 NM	Tejido plano	Beige	64 x 178 cm	341.5	KG	Anti-pilling	Bolsa de tela + caja	Estándar de calidad
PRO-004	Hilado 3/40 NM	Tejido plano	Perlado	81 x 162 cm	353.5	KG	Perchado	Bolsa de tela + caja	Estándar de calidad
PRO-005	Hilado 2/70 NM	Tejido calado	Topacio	69 x 192 cm	154.4	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-006	Hilado 2/64 NM	Tejido plano	Miel	59 x 175 cm	379.8	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-007	Hilado 2/64 NM	Tejido calado	Caramelo	77 x 144 cm	140.9	KG	Anti-pilling	Bolsa de tela + caja	Estándar de calidad
PRO-008	Hilado 2/64 NM	Tejido de punto	Gris	58 x 187 cm	175.6	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-009	Hilado 2/56 NM	Tejido de punto	Nogal	65 x 201 cm	416.7	KG	Anti-pilling	Bolsa de tela + caja	Estándar de calidad
PRO-010	Hilado 3/40 NM	Tejido plano	Camel	55 x 179 cm	260.8	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-011	Hilado 2/64 NM	Tejido de punto	Natural	65 x 165 cm	302.1	KG	Perchado	Bolsa de tela + caja	Estándar de calidad
PRO-012	Hilado 2/64 NM	Tejido plano	Gris	55 x 205 cm	152.3	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-013	Hilado 2/64 NM	Tejido de punto	Gris	60 x 149 cm	430.1	KG	Anti-pilling	Bolsa de tela + caja	Estándar de calidad
PRO-014	Hilado 2/60 NM	Trenzado artesanal	Azul Petróleo	67 x 162 cm	234.3	KG	Acabado premium	Bolsa de tela + caja	Estándar de calidad
PRO-015	Hilado 2/60 NM	Trenzado artesanal	Topacio	58 x 198 cm	298.7	KG	Anti-pilling	Bolsa de tela + caja	Estándar de calidad
PRO-016	Hilado 2/64 NM	Tejido calado	Plata	69 x 202 cm	164.2	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-017	Hilado 2/64 NM	Tejido calado	Topacio	74 x 156 cm	396	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-018	Hilado 3/40 NM	Trenzado artesanal	Marfil	62 x 171 cm	261.3	KG	Perchado	Bolsa de tela + caja	Estándar de calidad
PRO-019	Hilado 2/56 NM	Tejido de punto	Miel	76 x 149 cm	290.6	KG	Acabado premium	Bolsa de tela + caja	Estándar de calidad
PRO-020	Hilado 2/70 NM	Tejido de punto	Crema	64 x 191 cm	134.2	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-021	Hilado 3/40 NM	Tejido plano	Vino Tinto	79 x 158 cm	386	KG	Perchado	Bolsa de tela + caja	Estándar de calidad
PRO-022	Hilado 2/64 NM	Tejido calado	Beige	73 x 178 cm	338.5	KG	Acabado premium	Bolsa de tela + caja	Estándar de calidad
PRO-023	Hilado 2/60 NM	Tejido plano	Miel	77 x 185 cm	415.4	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
PRO-024	Hilado 2/70 NM	Tejido de punto	Plata	76 x 162 cm	242.1	KG	Acabado premium	Bolsa de tela + caja	Estándar de calidad
PRO-025	Hilado 2/56 NM	Tejido de punto	Plata	55 x 149 cm	154	KG	Lavado suave	Bolsa de tela + caja	Estándar de calidad
\.


--
-- Data for Name: productos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.productos (codigo_producto, nombre_comercial, familia_codigo, coleccion_temporada, estado, unidad_inventario, sku_interno, fecha_alta, responsable_catalogo) FROM stdin;
PRO-001	Pashmina Alpaca Royal Classic	PASHMINAS	Invierno 2026	ACTIVO	PIEZA	SKU-PSH-001	2025-06-04	TR-039
PRO-002	Ruana Térmica Premium	RUANAS	Invierno 2026	ACTIVO	PIEZA	SKU-RUA-002	2022-08-11	TR-019
PRO-003	Pashmina Baby Alpaca Suave	PASHMINAS	Otoño 2026	ACTIVO	PIEZA	SKU-PSH-003	2022-05-19	TR-001
PRO-004	Cuello Alpaca Trenzado	ACCESORIOS	Invierno 2026	DESARROLLO	PIEZA	SKU-ACC-004	2023-09-27	TR-022
PRO-005	Chaleco Andino Merino	ACCESORIOS	Otoño 2026	ACTIVO	PIEZA	SKU-ACC-005	2020-05-25	TR-009
PRO-006	Bufanda Lana Puna	ACCESORIOS	Invierno 2026	ACTIVO	PIEZA	SKU-BUF-006	2022-05-03	TR-037
PRO-007	Poncho Alpaca Travel	PASHMINAS	Verano 2026	ACTIVO	PIEZA	SKU-PSH-007	2024-05-14	TR-012
PRO-008	Mantón Seda-Alpaca	ACCESORIOS	Primavera 2026	ACTIVO	PIEZA	SKU-ACC-008	2024-03-02	TR-029
PRO-009	Chompa Baby Alpaca Zip	RUANAS	Invierno 2026	ACTIVO	PIEZA	SKU-RUA-009	2025-09-03	TR-002
PRO-010	Pañuelo Alpaca Heritage	ACCESORIOS	Otoño 2026	ACTIVO	PIEZA	SKU-ACC-010	2021-06-27	TR-014
PRO-011	Rebozo Andino Largo	PASHMINAS	Invierno 2026	ACTIVO	PIEZA	SKU-PSH-011	2025-11-02	TR-020
PRO-012	Gorro Baby Alpaca Tejido	ACCESORIOS	Invierno 2026	DESCONTINUADO	PIEZA	SKU-ACC-012	2024-12-11	TR-008
PRO-013	Pashmina Mezcla Seda	PASHMINAS	Verano 2026	ACTIVO	PIEZA	SKU-PSH-013	2023-07-28	TR-018
PRO-014	Ruana Classic Wool	RUANAS	Otoño 2026	ACTIVO	PIEZA	SKU-RUA-014	2025-04-12	TR-004
PRO-015	Bolso Alpaca Artesanal	ACCESORIOS	Primavera 2026	DESARROLLO	PIEZA	SKU-ACC-015	2025-12-25	TR-006
PRO-016	Pashmina Ultra Light	PASHMINAS	Verano 2026	ACTIVO	PIEZA	SKU-PSH-016	2022-11-22	TR-024
PRO-017	Chaleco Tejido Liviano	ACCESORIOS	Primavera 2026	ACTIVO	PIEZA	SKU-ACC-017	2023-12-10	TR-031
PRO-018	Manta Decorativa Alpaca	OTRO	Invierno 2026	ACTIVO	PIEZA	SKU-OTR-018	2020-10-17	TR-020
PRO-019	Pañuelo Seda Peruana	ACCESORIOS	Primavera 2026	ACTIVO	PIEZA	SKU-ACC-019	2024-10-31	TR-028
PRO-020	Poncho Infantil Alpaca	PASHMINAS	Invierno 2026	ACTIVO	PIEZA	SKU-PSH-020	2025-03-11	TR-021
PRO-021	Cinturón Alpaca Trenzado	ACCESORIOS	Otoño 2026	DESARROLLO	PIEZA	SKU-ACC-021	2020-09-08	TR-006
PRO-022	Shawl Premium Baby Alpaca	PASHMINAS	Invierno 2026	ACTIVO	PIEZA	SKU-PSH-022	2025-01-05	TR-013
PRO-023	Acordeón Andino	ACCESORIOS	Invierno 2026	ACTIVO	PIEZA	SKU-ACC-023	2023-04-19	TR-004
PRO-024	Pashmina Eco-Lana	PASHMINAS	Otoño 2026	DESARROLLO	PIEZA	SKU-PSH-024	2024-06-02	TR-021
PRO-025	Nueva Alpaca Royal Exclusive	PASHMINAS	Invierno 2026	ACTIVO	PIEZA	SKU-PSH-025	2024-04-24	TR-024
Pro-0012	Ponchitos talla xl	OTRO	Placer y verano	ACTIVO	UNIDAD	\N	2026-09-14	TR-003
\.


--
-- Data for Name: proveedor_certificados; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.proveedor_certificados (id_proveedor_certificado, codigo_proveedor, id_certificado, numero_certificado, fecha_emision, fecha_vencimiento, ubicacion_documento) FROM stdin;
1	PR-001	2	CERT-2023-46977	2023-10-03	2026-09-14	/docs/PR-001/cert_2.pdf
2	PR-002	4	CERT-2023-40514	2023-04-03	2026-11-05	/docs/PR-002/cert_4.pdf
3	PR-002	1	CERT-2026-38467	2023-12-17	2028-05-10	/docs/PR-002/cert_1.pdf
4	PR-002	3	CERT-2026-58679	2024-04-19	2029-11-28	/docs/PR-002/cert_3.pdf
5	PR-003	3	CERT-2023-29148	2023-02-27	2027-06-30	/docs/PR-003/cert_3.pdf
6	PR-004	1	CERT-2026-33803	2023-07-16	2027-05-28	/docs/PR-004/cert_1.pdf
7	PR-004	4	CERT-2023-25985	2025-02-25	2027-05-25	/docs/PR-004/cert_4.pdf
8	PR-005	4	CERT-2024-14392	2023-07-23	2028-08-01	/docs/PR-005/cert_4.pdf
9	PR-005	6	CERT-2023-78306	2024-11-12	2027-03-03	/docs/PR-005/cert_6.pdf
10	PR-006	4	CERT-2025-52344	2023-06-12	2029-07-12	/docs/PR-006/cert_4.pdf
11	PR-006	6	CERT-2023-82034	2024-06-17	2026-09-08	/docs/PR-006/cert_6.pdf
12	PR-007	4	CERT-2025-36047	2024-01-05	2026-04-17	/docs/PR-007/cert_4.pdf
13	PR-007	6	CERT-2024-24801	2023-08-30	2029-07-20	/docs/PR-007/cert_6.pdf
14	PR-008	3	CERT-2023-31936	2025-03-24	2027-07-20	/docs/PR-008/cert_3.pdf
15	PR-008	5	CERT-2023-61879	2025-03-19	2027-05-13	/docs/PR-008/cert_5.pdf
16	PR-009	1	CERT-2026-88146	2023-06-08	2028-01-31	/docs/PR-009/cert_1.pdf
17	PR-010	2	CERT-2024-75525	2023-04-04	2029-11-05	/docs/PR-010/cert_2.pdf
18	PR-011	3	CERT-2023-17834	2023-12-31	2029-08-13	/docs/PR-011/cert_3.pdf
19	PR-011	2	CERT-2023-26492	2024-05-14	2027-04-22	/docs/PR-011/cert_2.pdf
20	PR-011	3	CERT-2025-67503	2025-01-20	2027-01-31	/docs/PR-011/cert_3.pdf
21	PR-012	6	CERT-2026-56945	2025-01-11	2026-10-03	/docs/PR-012/cert_6.pdf
22	PR-013	1	CERT-2026-67344	2024-07-26	2027-08-27	/docs/PR-013/cert_1.pdf
23	PR-013	5	CERT-2026-34874	2024-08-03	2027-01-18	/docs/PR-013/cert_5.pdf
24	PR-014	3	CERT-2025-71393	2023-10-09	2029-05-11	/docs/PR-014/cert_3.pdf
25	PR-014	5	CERT-2024-19027	2024-06-27	2026-11-14	/docs/PR-014/cert_5.pdf
26	PR-014	4	CERT-2025-44517	2024-07-08	2028-01-22	/docs/PR-014/cert_4.pdf
27	PR-015	1	CERT-2026-34318	2023-01-20	2029-06-23	/docs/PR-015/cert_1.pdf
28	PR-015	3	CERT-2024-52034	2025-01-08	2026-05-10	/docs/PR-015/cert_3.pdf
\.


--
-- Data for Name: proveedor_contactos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.proveedor_contactos (id_contacto, codigo_proveedor, nombre, telefono, correo, es_principal) FROM stdin;
1	PR-001	Héctor Reyes	+51 992 981 802	contacto1@pr-001.pe	1
2	PR-002	Francisco Flores	+51 996 571 423	contacto1@pr-002.pe	1
3	PR-003	Carlos García	+51 986 488 694	contacto1@pr-003.pe	1
4	PR-003	Miguel Silva	+51 991 727 982	contacto2@pr-003.pe	0
5	PR-003	Andrés Quispe	+51 997 369 342	contacto3@pr-003.pe	0
6	PR-004	Alberto Núñez	+51 990 474 288	contacto1@pr-004.pe	1
7	PR-004	Alberto Ruiz	+51 986 529 817	contacto2@pr-004.pe	0
8	PR-005	Ricardo Castillo	+51 988 561 284	contacto1@pr-005.pe	1
9	PR-005	Rubén Rojas	+51 998 802 334	contacto2@pr-005.pe	0
10	PR-006	Andrés Castro	+51 997 542 976	contacto1@pr-006.pe	1
11	PR-007	Roberto Sánchez	+51 984 584 925	contacto1@pr-007.pe	1
12	PR-007	Carlos Quispe	+51 993 611 237	contacto2@pr-007.pe	0
13	PR-008	Héctor Valdivia	+51 990 904 598	contacto1@pr-008.pe	1
14	PR-008	Óscar Díaz	+51 997 979 681	contacto2@pr-008.pe	0
15	PR-008	Juan Castillo	+51 983 807 267	contacto3@pr-008.pe	0
16	PR-009	Roberto Díaz	+51 995 959 744	contacto1@pr-009.pe	1
17	PR-010	Francisco Medina	+51 988 469 468	contacto1@pr-010.pe	1
18	PR-011	Víctor Díaz	+51 991 120 521	contacto1@pr-011.pe	1
19	PR-011	Miguel Reyes	+51 999 303 690	contacto2@pr-011.pe	0
20	PR-011	Rubén Valdivia	+51 985 899 391	contacto3@pr-011.pe	0
21	PR-012	Fernando Espinoza	+51 995 893 854	contacto1@pr-012.pe	1
22	PR-012	Francisco Cruz	+51 992 728 393	contacto2@pr-012.pe	0
23	PR-013	Pedro Huamán	+51 990 531 746	contacto1@pr-013.pe	1
24	PR-013	Leonardo Peña	+51 992 969 173	contacto2@pr-013.pe	0
25	PR-014	Jorge Medina	+51 987 421 424	contacto1@pr-014.pe	1
26	PR-015	Óscar Pérez	+51 999 760 504	contacto1@pr-015.pe	1
27	PR-015	Andrés Herrera	+51 991 865 701	contacto2@pr-015.pe	0
28	PR-015	Héctor Herrera	+51 993 271 288	contacto3@pr-015.pe	0
29	PR-016	Pedro Castro	+51 988 861 817	contacto1@pr-016.pe	1
30	PR-017	Luis Mamani	+51 985 506 205	contacto1@pr-017.pe	1
31	PR-017	Miguel Mendoza	+51 995 661 155	contacto2@pr-017.pe	0
32	PR-017	Carlos Castillo	+51 996 883 185	contacto3@pr-017.pe	0
33	PR-018	Andrés Núñez	+51 984 186 770	contacto1@pr-018.pe	1
34	PR-019	Óscar Cáceres	+51 987 855 390	contacto1@pr-019.pe	1
35	PR-019	Francisco Rojas	+51 984 639 958	contacto2@pr-019.pe	0
36	PR-020	Carlos Torres	+51 991 981 433	contacto1@pr-020.pe	1
\.


--
-- Data for Name: proveedor_direcciones; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.proveedor_direcciones (id_direccion, codigo_proveedor, direccion, ciudad, pais_codigo, es_principal) FROM stdin;
1	PR-001	Av. Progreso 4563	Huancayo	PE	1
2	PR-002	Av. Progreso 3000	Cusco	PE	1
3	PR-003	Av. Progreso 7226	Huancayo	PE	1
4	PR-004	Av. Progreso 5173	Ica	PE	1
5	PR-005	Av. Progreso 3821	Huancayo	PE	1
6	PR-006	Av. Panamericana 6092	Huancayo	PE	1
7	PR-007	Av. Panamericana 272	Cusco	PE	1
8	PR-008	Av. Panamericana 4798	Monterrey	MX	1
9	PR-009	Av. Los Álamos 7916	Lima	PE	1
10	PR-010	Av. Panamericana 9881	Iquito	PE	1
11	PR-011	Av. Progreso 6221	París	FR	1
12	PR-012	Av. Los Álamos 4194	Tokio	JP	1
13	PR-013	Av. Los Álamos 3714	Roma	IT	1
14	PR-014	Av. Industrial 8564	Iquito	PE	1
15	PR-015	Av. Panamericana 4764	Cajamarca	PE	1
16	PR-016	Av. Panamericana 6865	Puno	PE	1
17	PR-017	Av. Industrial 2338	Ciudad de México	MX	1
18	PR-018	Av. Los Álamos 7518	Ica	PE	1
19	PR-019	Av. Los Álamos 3176	Cajamarca	PE	1
20	PR-020	Av. Los Alisos 8864	Cusco	PE	1
\.


--
-- Data for Name: proveedor_productos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.proveedor_productos (codigo_proveedor, codigo_producto, observaciones) FROM stdin;
PR-004	PRO-001	Suministro de Pashmina Alpaca Royal Classic
PR-011	PRO-001	Suministro de Pashmina Alpaca Royal Classic
PR-012	PRO-002	Suministro de Ruana Térmica Premium
PR-011	PRO-002	Suministro de Ruana Térmica Premium
PR-004	PRO-003	Suministro de Pashmina Baby Alpaca Suave
PR-012	PRO-004	Suministro de Cuello Alpaca Trenzado
PR-014	PRO-004	Suministro de Cuello Alpaca Trenzado
PR-006	PRO-004	Suministro de Cuello Alpaca Trenzado
PR-011	PRO-005	Suministro de Chaleco Andino Merino
PR-013	PRO-006	Suministro de Bufanda Lana Puna
PR-014	PRO-006	Suministro de Bufanda Lana Puna
PR-001	PRO-007	Suministro de Poncho Alpaca Travel
PR-008	PRO-008	Suministro de Mantón Seda-Alpaca
PR-008	PRO-009	Suministro de Chompa Baby Alpaca Zip
PR-005	PRO-009	Suministro de Chompa Baby Alpaca Zip
PR-012	PRO-010	Suministro de Pañuelo Alpaca Heritage
PR-013	PRO-010	Suministro de Pañuelo Alpaca Heritage
PR-004	PRO-011	Suministro de Rebozo Andino Largo
PR-007	PRO-011	Suministro de Rebozo Andino Largo
PR-011	PRO-011	Suministro de Rebozo Andino Largo
PR-007	PRO-012	Suministro de Gorro Baby Alpaca Tejido
PR-008	PRO-012	Suministro de Gorro Baby Alpaca Tejido
PR-005	PRO-012	Suministro de Gorro Baby Alpaca Tejido
PR-009	PRO-013	Suministro de Pashmina Mezcla Seda
PR-001	PRO-014	Suministro de Ruana Classic Wool
PR-005	PRO-014	Suministro de Ruana Classic Wool
PR-007	PRO-015	Suministro de Bolso Alpaca Artesanal
PR-011	PRO-015	Suministro de Bolso Alpaca Artesanal
PR-009	PRO-016	Suministro de Pashmina Ultra Light
PR-011	PRO-016	Suministro de Pashmina Ultra Light
PR-002	PRO-017	Suministro de Chaleco Tejido Liviano
PR-011	PRO-018	Suministro de Manta Decorativa Alpaca
PR-006	PRO-018	Suministro de Manta Decorativa Alpaca
PR-007	PRO-018	Suministro de Manta Decorativa Alpaca
PR-015	PRO-019	Suministro de Pañuelo Seda Peruana
PR-011	PRO-019	Suministro de Pañuelo Seda Peruana
PR-005	PRO-019	Suministro de Pañuelo Seda Peruana
PR-005	PRO-020	Suministro de Poncho Infantil Alpaca
PR-015	PRO-020	Suministro de Poncho Infantil Alpaca
PR-005	PRO-021	Suministro de Cinturón Alpaca Trenzado
PR-010	PRO-022	Suministro de Shawl Premium Baby Alpaca
PR-007	PRO-022	Suministro de Shawl Premium Baby Alpaca
PR-008	PRO-022	Suministro de Shawl Premium Baby Alpaca
PR-012	PRO-023	Suministro de Acordeón Andino
PR-004	PRO-023	Suministro de Acordeón Andino
PR-015	PRO-023	Suministro de Acordeón Andino
PR-010	PRO-024	Suministro de Pashmina Eco-Lana
PR-013	PRO-024	Suministro de Pashmina Eco-Lana
PR-004	PRO-024	Suministro de Pashmina Eco-Lana
PR-006	PRO-025	Suministro de Nueva Alpaca Royal Exclusive
PR-011	PRO-025	Suministro de Nueva Alpaca Royal Exclusive
PR-012	PRO-025	Suministro de Nueva Alpaca Royal Exclusive
\.


--
-- Data for Name: proveedores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.proveedores (codigo_proveedor, razon_social_nombres, ruc_documento, tipo_proveedor, estado, fecha_registro, moneda_codigo, condiciones_compra, plazo_entrega_dias, forma_pago_pactada, incoterm, nivel_criticidad, observaciones) FROM stdin;
PR-001	Inca Fibers S.A.C.	20100000000	MATERIA_PRIMA	ACTIVO	2016-04-21	PEN	Crédito 30-60 días	13	Crédito 60 días	DAP	ALTO	Proveedor de textiles
PR-002	Alpaca Andina E.I.R.L.	20100000001	MATERIA_PRIMA	ACTIVO	2022-02-08	PEN	Crédito 30-60 días	12	Crédito 30 días	CPT	ALTO	Proveedor de textiles
PR-003	Tejidos del Sur S.A.	20100000002	MATERIA_PRIMA	ACTIVO	2017-07-30	PEN	Crédito 30-60 días	15	Contado	CIF	ALTO	Proveedor de textiles
PR-004	Hilo Rico Perú S.A.C.	20100000003	MATERIA_PRIMA	ACTIVO	2020-10-16	PEN	Crédito 30-60 días	5	Crédito 30 días	CIF	ALTO	Proveedor de textiles
PR-005	Empaque Premium S.A.C.	20100000004	MATERIA_PRIMA	ACTIVO	2017-10-13	PEN	Crédito 30-60 días	14	Crédito 60 días	DAP	ALTO	Proveedor de textiles
PR-006	Transportes Qhapaq S.A.C.	20100000005	MATERIA_PRIMA	ACTIVO	2022-07-22	PEN	Crédito 30-60 días	15	Crédito 60 días	DDP	MEDIO	Proveedor de textiles
PR-007	Algodón del Valle S.A.C.	20100000006	MATERIA_PRIMA	ACTIVO	2017-01-01	PEN	Crédito 30-60 días	20	Contado	CIF	MEDIO	Proveedor de textiles
PR-008	Lana Puna Textil S.A.	20100000007	MATERIA_PRIMA	ACTIVO	2017-06-14	PEN	Crédito 30-60 días	13	Crédito 60 días	CPT	MEDIO	Proveedor de textiles
PR-009	Fibras Andinas S.A.C.	20100000008	MATERIA_PRIMA	ACTIVO	2022-08-30	PEN	Crédito 30-60 días	11	Contado	CPT	MEDIO	Proveedor de textiles
PR-010	Tinturas y Acabados S.A.C.	20100000009	MATERIA_PRIMA	ACTIVO	2017-03-28	PEN	Crédito 30-60 días	12	Crédito 30 días	EXW	MEDIO	Proveedor de textiles
PR-011	Export Textiles Perú S.A.C.	20100000010	INSUMO	ACTIVO	2024-10-14	PEN	Crédito 30-60 días	13	Crédito 60 días	EXW	MEDIO	Proveedor de textiles
PR-012	Hilos del Norte S.A.C.	20100000011	INSUMO	ACTIVO	2017-04-10	PEN	Crédito 30-60 días	12	Crédito 30 días	CIF	MEDIO	Proveedor de textiles
PR-013	Merino Global S.A.	20100000012	INSUMO	ACTIVO	2016-09-30	PEN	Crédito 30-60 días	8	Crédito 60 días	FOB	MEDIO	Proveedor de textiles
PR-014	Baby Alpaca Premium S.A.C.	20100000013	EMPAQUE	ACTIVO	2022-07-31	PEN	Crédito 30-60 días	20	Crédito 30 días	FOB	BAJO	Proveedor de textiles
PR-015	Seda Peruana E.I.R.L.	20100000014	EMPAQUE	ACTIVO	2023-07-28	PEN	Crédito 30-60 días	6	Contado	CIF	BAJO	Proveedor de textiles
PR-016	Tejido Fino S.A.C.	20100000015	TRANSPORTE	ACTIVO	2021-12-17	PEN	Crédito 30-60 días	15	Contado	DDP	BAJO	Proveedor de textiles
PR-017	Fibra Natural del Sur S.A.C.	20100000016	TRANSPORTE	ACTIVO	2024-09-28	PEN	Crédito 30-60 días	13	Contado	EXW	BAJO	Proveedor de textiles
PR-018	Alpaca Dorada S.A.C.	20100000017	SERVICIO	EN_EVALUACION	2023-07-28	PEN	Crédito 30-60 días	13	Contado	EXW	BAJO	Proveedor de textiles
PR-019	Textil Qhapaq S.A.	20100000018	SERVICIO	EN_EVALUACION	2023-05-31	PEN	Crédito 30-60 días	9	Crédito 60 días	DDP	BAJO	Proveedor de textiles
PR-020	Lana Premium Perú S.A.C.	20100000019	OTRO	INACTIVO	2023-12-18	PEN	Crédito 30-60 días	18	Contado	DDP	BAJO	Proveedor de textiles
\.


--
-- Data for Name: reportes_incidentes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.reportes_incidentes (id_incidente, codigo_incidente, modulo, tipo_incidente, fecha_incidente, descripcion, accion_realizada, responsable, estado) FROM stdin;
\.


--
-- Data for Name: reservas_inventario; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.reservas_inventario (codigo_reserva, codigo_pedido, item, codigo_lote, codigo_ubicacion, cantidad, estado) FROM stdin;
RES-001-1	PED-001	1	LOT-PT-015	ALM-PT-01	\N	CONSUMIDA
RES-001-2	PED-001	2	LOT-PT-009	ALM-PT-02	\N	CONSUMIDA
RES-003-1	PED-003	1	LOT-PT-037	ALM-PT-02	\N	RESERVADA
RES-004-1	PED-004	1	LOT-PT-005	ALM-PT-02	\N	LIBERADA
RES-004-2	PED-004	2	LOT-PT-052	ALM-PT-02	\N	CONSUMIDA
RES-004-3	PED-004	3	LOT-PT-018	ALM-PT-02	\N	CONSUMIDA
RES-005-1	PED-005	1	LOT-PT-004	ALM-PT-02	\N	LIBERADA
RES-006-1	PED-006	1	LOT-PT-004	ALM-PT-01	\N	LIBERADA
RES-006-2	PED-006	2	LOT-PT-014	ALM-PT-02	\N	CONSUMIDA
RES-006-3	PED-006	3	LOT-PT-013	ALM-PT-02	\N	CONSUMIDA
RES-007-1	PED-007	1	LOT-PT-033	ALM-PT-02	\N	LIBERADA
RES-007-2	PED-007	2	LOT-PT-018	ALM-PT-02	\N	LIBERADA
RES-007-3	PED-007	3	LOT-PT-042	ALM-PT-02	\N	CONSUMIDA
RES-008-1	PED-008	1	LOT-PT-047	ALM-PT-01	\N	LIBERADA
RES-008-2	PED-008	2	LOT-PT-033	ALM-EXP	\N	CONSUMIDA
RES-008-3	PED-008	3	LOT-PT-048	ALM-PT-02	\N	CONSUMIDA
RES-008-4	PED-008	4	LOT-PT-045	ALM-PT-01	\N	CONSUMIDA
RES-009-1	PED-009	1	LOT-PT-020	ALM-EXP	\N	RESERVADA
RES-009-2	PED-009	2	LOT-PT-032	ALM-EXP	\N	RESERVADA
RES-010-1	PED-010	1	LOT-PT-038	ALM-EXP	\N	RESERVADA
RES-010-2	PED-010	2	LOT-PT-054	ALM-EXP	\N	RESERVADA
RES-010-3	PED-010	3	LOT-PT-051	ALM-PT-02	\N	RESERVADA
RES-011-1	PED-011	1	LOT-PT-057	ALM-PT-02	\N	CONSUMIDA
RES-012-1	PED-012	1	LOT-PT-035	ALM-PT-01	\N	CONSUMIDA
RES-012-2	PED-012	2	LOT-PT-057	ALM-PT-02	\N	LIBERADA
RES-012-3	PED-012	3	LOT-PT-034	ALM-PT-02	\N	CONSUMIDA
RES-013-1	PED-013	1	LOT-PT-020	ALM-EXP	\N	CONSUMIDA
RES-013-2	PED-013	2	LOT-PT-060	ALM-PT-01	\N	CONSUMIDA
RES-014-1	PED-014	1	LOT-PT-019	ALM-EXP	\N	RESERVADA
RES-014-2	PED-014	2	LOT-PT-038	ALM-PT-02	\N	RESERVADA
RES-014-3	PED-014	3	LOT-PT-018	ALM-PT-02	\N	RESERVADA
RES-014-4	PED-014	4	LOT-PT-052	ALM-PT-01	\N	RESERVADA
RES-015-1	PED-015	1	LOT-PT-025	ALM-PT-02	\N	RESERVADA
RES-015-2	PED-015	2	LOT-PT-012	ALM-EXP	\N	RESERVADA
RES-015-3	PED-015	3	LOT-PT-033	ALM-EXP	\N	RESERVADA
RES-016-1	PED-016	1	LOT-PT-049	ALM-PT-02	\N	RESERVADA
RES-017-1	PED-017	1	LOT-PT-048	ALM-PT-01	\N	RESERVADA
RES-017-2	PED-017	2	LOT-PT-034	ALM-PT-01	\N	LIBERADA
RES-019-1	PED-019	1	LOT-PT-004	ALM-EXP	\N	RESERVADA
RES-019-2	PED-019	2	LOT-PT-002	ALM-PT-01	\N	RESERVADA
RES-020-1	PED-020	1	LOT-PT-036	ALM-EXP	\N	RESERVADA
RES-020-2	PED-020	2	LOT-PT-049	ALM-EXP	\N	RESERVADA
RES-020-3	PED-020	3	LOT-PT-004	ALM-PT-01	\N	RESERVADA
RES-020-4	PED-020	4	LOT-PT-052	ALM-EXP	\N	RESERVADA
RES-021-1	PED-021	1	LOT-PT-015	ALM-PT-02	\N	RESERVADA
RES-021-2	PED-021	2	LOT-PT-057	ALM-EXP	\N	RESERVADA
RES-021-3	PED-021	3	LOT-PT-052	ALM-PT-01	\N	RESERVADA
RES-022-1	PED-022	1	LOT-PT-004	ALM-PT-02	\N	RESERVADA
RES-022-2	PED-022	2	LOT-PT-046	ALM-EXP	\N	RESERVADA
RES-022-3	PED-022	3	LOT-PT-006	ALM-PT-01	\N	RESERVADA
RES-023-1	PED-023	1	LOT-PT-052	ALM-EXP	\N	RESERVADA
RES-024-1	PED-024	1	LOT-PT-018	ALM-EXP	\N	RESERVADA
RES-025-1	PED-025	1	LOT-PT-012	ALM-EXP	\N	RESERVADA
RES-025-2	PED-025	2	LOT-PT-029	ALM-EXP	\N	RESERVADA
RES-025-3	PED-025	3	LOT-PT-036	ALM-EXP	\N	RESERVADA
RES-027-1	PED-027	1	LOT-PT-033	ALM-EXP	\N	RESERVADA
RES-027-2	PED-027	2	LOT-PT-047	ALM-PT-02	\N	RESERVADA
RES-029-1	PED-029	1	LOT-PT-039	ALM-PT-02	\N	RESERVADA
RES-029-2	PED-029	2	LOT-PT-022	ALM-PT-02	\N	RESERVADA
RES-030-1	PED-030	1	LOT-PT-047	ALM-PT-01	\N	LIBERADA
RES-030-2	PED-030	2	LOT-PT-059	ALM-PT-02	\N	CONSUMIDA
RES-030-3	PED-030	3	LOT-PT-059	ALM-PT-02	\N	CONSUMIDA
RES-030-4	PED-030	4	LOT-PT-048	ALM-PT-02	\N	CONSUMIDA
RES-031-1	PED-031	1	LOT-PT-015	ALM-PT-01	\N	CONSUMIDA
RES-031-2	PED-031	2	LOT-PT-059	ALM-PT-02	\N	CONSUMIDA
RES-031-3	PED-031	3	LOT-PT-049	ALM-PT-01	\N	CONSUMIDA
RES-031-4	PED-031	4	LOT-PT-043	ALM-PT-02	\N	CONSUMIDA
RES-032-1	PED-032	1	LOT-PT-013	ALM-EXP	\N	CONSUMIDA
RES-032-2	PED-032	2	LOT-PT-057	ALM-EXP	\N	LIBERADA
RES-032-3	PED-032	3	LOT-PT-041	ALM-EXP	\N	LIBERADA
RES-034-1	PED-034	1	LOT-PT-002	ALM-PT-02	\N	CONSUMIDA
RES-034-2	PED-034	2	LOT-PT-014	ALM-PT-02	\N	LIBERADA
RES-035-1	PED-035	1	LOT-PT-019	ALM-PT-02	\N	LIBERADA
RES-035-2	PED-035	2	LOT-PT-041	ALM-EXP	\N	RESERVADA
RES-035-3	PED-035	3	LOT-PT-018	ALM-EXP	\N	RESERVADA
RES-035-4	PED-035	4	LOT-PT-051	ALM-PT-02	\N	RESERVADA
RES-036-1	PED-036	1	LOT-PT-013	ALM-PT-01	\N	CONSUMIDA
RES-037-1	PED-037	1	LOT-PT-016	ALM-PT-01	\N	RESERVADA
RES-037-2	PED-037	2	LOT-PT-040	ALM-PT-02	\N	RESERVADA
RES-037-3	PED-037	3	LOT-PT-054	ALM-EXP	\N	RESERVADA
RES-037-4	PED-037	4	LOT-PT-004	ALM-PT-02	\N	RESERVADA
RES-038-1	PED-038	1	LOT-PT-048	ALM-PT-01	\N	RESERVADA
RES-038-2	PED-038	2	LOT-PT-029	ALM-PT-01	\N	LIBERADA
RES-038-3	PED-038	3	LOT-PT-028	ALM-PT-02	\N	RESERVADA
RES-038-4	PED-038	4	LOT-PT-052	ALM-EXP	\N	RESERVADA
RES-039-1	PED-039	1	LOT-PT-010	ALM-PT-02	\N	LIBERADA
RES-041-1	PED-041	1	LOT-PT-028	ALM-EXP	\N	RESERVADA
RES-042-1	PED-042	1	LOT-PT-055	ALM-PT-02	\N	RESERVADA
RES-042-2	PED-042	2	LOT-PT-023	ALM-EXP	\N	RESERVADA
RES-042-3	PED-042	3	LOT-PT-040	ALM-EXP	\N	RESERVADA
RES-042-4	PED-042	4	LOT-PT-059	ALM-PT-01	\N	RESERVADA
RES-043-1	PED-043	1	LOT-PT-032	ALM-PT-01	\N	RESERVADA
RES-043-2	PED-043	2	LOT-PT-056	ALM-EXP	\N	RESERVADA
RES-043-3	PED-043	3	LOT-PT-052	ALM-PT-01	\N	LIBERADA
RES-043-4	PED-043	4	LOT-PT-002	ALM-EXP	\N	RESERVADA
RES-044-1	PED-044	1	LOT-PT-005	ALM-PT-01	\N	RESERVADA
RES-044-2	PED-044	2	LOT-PT-033	ALM-PT-01	\N	RESERVADA
RES-044-3	PED-044	3	LOT-PT-006	ALM-PT-01	\N	RESERVADA
RES-045-1	PED-045	1	LOT-PT-020	ALM-EXP	\N	RESERVADA
RES-045-2	PED-045	2	LOT-PT-058	ALM-PT-01	\N	RESERVADA
RES-047-1	PED-047	1	LOT-PT-034	ALM-EXP	\N	CONSUMIDA
RES-047-2	PED-047	2	LOT-PT-031	ALM-PT-01	\N	CONSUMIDA
RES-047-3	PED-047	3	LOT-PT-021	ALM-PT-02	\N	CONSUMIDA
RES-048-1	PED-048	1	LOT-PT-028	ALM-PT-02	\N	RESERVADA
RES-048-2	PED-048	2	LOT-PT-026	ALM-EXP	\N	LIBERADA
RES-048-3	PED-048	3	LOT-PT-033	ALM-PT-01	\N	RESERVADA
RES-049-1	PED-049	1	LOT-PT-035	ALM-PT-01	\N	RESERVADA
RES-049-2	PED-049	2	LOT-PT-043	ALM-EXP	\N	RESERVADA
RES-049-3	PED-049	3	LOT-PT-002	ALM-PT-01	\N	RESERVADA
RES-049-4	PED-049	4	LOT-PT-012	ALM-PT-01	\N	RESERVADA
RES-051-1	PED-051	1	LOT-PT-020	ALM-PT-02	\N	RESERVADA
RES-051-2	PED-051	2	LOT-PT-041	ALM-PT-01	\N	RESERVADA
RES-051-3	PED-051	3	LOT-PT-052	ALM-PT-02	\N	RESERVADA
RES-051-4	PED-051	4	LOT-PT-050	ALM-PT-02	\N	RESERVADA
RES-055-1	PED-055	1	LOT-PT-045	ALM-PT-01	\N	CONSUMIDA
RES-055-2	PED-055	2	LOT-PT-031	ALM-PT-01	\N	CONSUMIDA
RES-055-3	PED-055	3	LOT-PT-028	ALM-PT-02	\N	CONSUMIDA
RES-056-1	PED-056	1	LOT-PT-045	ALM-PT-01	\N	RESERVADA
RES-056-2	PED-056	2	LOT-PT-017	ALM-PT-02	\N	LIBERADA
RES-056-3	PED-056	3	LOT-PT-055	ALM-EXP	\N	RESERVADA
RES-057-1	PED-057	1	LOT-PT-049	ALM-PT-01	\N	CONSUMIDA
RES-057-2	PED-057	2	LOT-PT-039	ALM-PT-02	\N	CONSUMIDA
RES-057-3	PED-057	3	LOT-PT-024	ALM-EXP	\N	CONSUMIDA
RES-057-4	PED-057	4	LOT-PT-057	ALM-EXP	\N	CONSUMIDA
RES-058-1	PED-058	1	LOT-PT-047	ALM-PT-02	\N	CONSUMIDA
RES-058-2	PED-058	2	LOT-PT-021	ALM-EXP	\N	CONSUMIDA
RES-059-1	PED-059	1	LOT-PT-056	ALM-PT-02	\N	LIBERADA
RES-059-2	PED-059	2	LOT-PT-027	ALM-PT-02	\N	RESERVADA
RES-059-3	PED-059	3	LOT-PT-035	ALM-PT-01	\N	RESERVADA
RES-060-1	PED-060	1	LOT-PT-037	ALM-PT-02	\N	RESERVADA
RES-060-2	PED-060	2	LOT-PT-020	ALM-EXP	\N	RESERVADA
RES-060-3	PED-060	3	LOT-PT-041	ALM-PT-02	\N	RESERVADA
RES-061-1	PED-061	1	LOT-PT-042	ALM-PT-01	\N	CONSUMIDA
RES-061-2	PED-061	2	LOT-PT-030	ALM-EXP	\N	CONSUMIDA
RES-061-3	PED-061	3	LOT-PT-059	ALM-PT-01	\N	CONSUMIDA
RES-061-4	PED-061	4	LOT-PT-055	ALM-EXP	\N	CONSUMIDA
RES-062-1	PED-062	1	LOT-PT-035	ALM-EXP	\N	RESERVADA
RES-062-2	PED-062	2	LOT-PT-032	ALM-PT-02	\N	RESERVADA
RES-062-3	PED-062	3	LOT-PT-038	ALM-PT-02	\N	RESERVADA
RES-063-1	PED-063	1	LOT-PT-013	ALM-PT-01	\N	RESERVADA
RES-064-1	PED-064	1	LOT-PT-010	ALM-PT-02	\N	CONSUMIDA
RES-064-2	PED-064	2	LOT-PT-023	ALM-EXP	\N	CONSUMIDA
RES-064-3	PED-064	3	LOT-PT-020	ALM-PT-02	\N	CONSUMIDA
RES-065-1	PED-065	1	LOT-PT-050	ALM-EXP	\N	CONSUMIDA
RES-065-2	PED-065	2	LOT-PT-059	ALM-EXP	\N	CONSUMIDA
RES-065-3	PED-065	3	LOT-PT-018	ALM-EXP	\N	CONSUMIDA
RES-066-1	PED-066	1	LOT-PT-055	ALM-PT-02	\N	RESERVADA
RES-067-1	PED-067	1	LOT-PT-037	ALM-PT-02	\N	RESERVADA
RES-068-1	PED-068	1	LOT-PT-028	ALM-PT-01	\N	CONSUMIDA
RES-069-1	PED-069	1	LOT-PT-029	ALM-EXP	\N	RESERVADA
RES-069-2	PED-069	2	LOT-PT-014	ALM-PT-02	\N	LIBERADA
RES-069-3	PED-069	3	LOT-PT-029	ALM-PT-02	\N	RESERVADA
RES-070-1	PED-070	1	LOT-PT-042	ALM-EXP	\N	CONSUMIDA
RES-070-2	PED-070	2	LOT-PT-057	ALM-PT-02	\N	LIBERADA
RES-070-3	PED-070	3	LOT-PT-018	ALM-EXP	\N	CONSUMIDA
RES-070-4	PED-070	4	LOT-PT-021	ALM-PT-01	\N	CONSUMIDA
RES-071-1	PED-071	1	LOT-PT-002	ALM-PT-02	\N	LIBERADA
RES-071-2	PED-071	2	LOT-PT-056	ALM-PT-01	\N	RESERVADA
RES-071-3	PED-071	3	LOT-PT-003	ALM-EXP	\N	RESERVADA
RES-072-1	PED-072	1	LOT-PT-048	ALM-PT-01	\N	CONSUMIDA
RES-072-2	PED-072	2	LOT-PT-019	ALM-EXP	\N	CONSUMIDA
RES-072-3	PED-072	3	LOT-PT-015	ALM-PT-02	\N	CONSUMIDA
RES-072-4	PED-072	4	LOT-PT-043	ALM-PT-02	\N	CONSUMIDA
RES-073-1	PED-073	1	LOT-PT-035	ALM-PT-02	\N	RESERVADA
RES-073-2	PED-073	2	LOT-PT-018	ALM-EXP	\N	RESERVADA
RES-073-3	PED-073	3	LOT-PT-060	ALM-PT-02	\N	RESERVADA
RES-074-1	PED-074	1	LOT-PT-015	ALM-EXP	\N	RESERVADA
RES-075-1	PED-075	1	LOT-PT-042	ALM-PT-02	\N	CONSUMIDA
RES-075-2	PED-075	2	LOT-PT-013	ALM-PT-01	\N	CONSUMIDA
RES-077-1	PED-077	1	LOT-PT-056	ALM-EXP	\N	RESERVADA
RES-077-2	PED-077	2	LOT-PT-045	ALM-PT-02	\N	RESERVADA
RES-077-3	PED-077	3	LOT-PT-041	ALM-PT-01	\N	RESERVADA
RES-078-1	PED-078	1	LOT-PT-053	ALM-PT-02	\N	RESERVADA
RES-078-2	PED-078	2	LOT-PT-003	ALM-PT-02	\N	RESERVADA
RES-078-3	PED-078	3	LOT-PT-029	ALM-PT-02	\N	RESERVADA
RES-078-4	PED-078	4	LOT-PT-034	ALM-PT-01	\N	RESERVADA
RES-080-1	PED-080	1	LOT-PT-008	ALM-PT-01	\N	RESERVADA
RES-080-2	PED-080	2	LOT-PT-059	ALM-EXP	\N	RESERVADA
RES-080-3	PED-080	3	LOT-PT-036	ALM-PT-02	\N	RESERVADA
RES-081-1	PED-081	1	LOT-PT-016	ALM-PT-01	\N	RESERVADA
RES-081-2	PED-081	2	LOT-PT-031	ALM-PT-02	\N	RESERVADA
RES-082-1	PED-082	1	LOT-PT-005	ALM-EXP	\N	CONSUMIDA
RES-082-2	PED-082	2	LOT-PT-047	ALM-PT-02	\N	CONSUMIDA
RES-082-3	PED-082	3	LOT-PT-058	ALM-EXP	\N	LIBERADA
RES-082-4	PED-082	4	LOT-PT-039	ALM-PT-02	\N	CONSUMIDA
RES-083-1	PED-083	1	LOT-PT-046	ALM-PT-02	\N	CONSUMIDA
RES-084-1	PED-084	1	LOT-PT-039	ALM-PT-02	\N	CONSUMIDA
RES-084-2	PED-084	2	LOT-PT-058	ALM-PT-02	\N	CONSUMIDA
RES-085-1	PED-085	1	LOT-PT-004	ALM-PT-02	\N	CONSUMIDA
RES-085-2	PED-085	2	LOT-PT-059	ALM-EXP	\N	CONSUMIDA
RES-085-3	PED-085	3	LOT-PT-054	ALM-EXP	\N	LIBERADA
RES-087-1	PED-087	1	LOT-PT-023	ALM-EXP	\N	LIBERADA
RES-088-1	PED-088	1	LOT-PT-057	ALM-PT-02	\N	CONSUMIDA
RES-088-2	PED-088	2	LOT-PT-046	ALM-EXP	\N	CONSUMIDA
RES-089-1	PED-089	1	LOT-PT-036	ALM-PT-02	\N	CONSUMIDA
RES-090-1	PED-090	1	LOT-PT-059	ALM-PT-01	\N	RESERVADA
RES-091-1	PED-091	1	LOT-PT-027	ALM-EXP	\N	RESERVADA
RES-091-2	PED-091	2	LOT-PT-040	ALM-EXP	\N	RESERVADA
RES-092-1	PED-092	1	LOT-PT-003	ALM-PT-02	\N	RESERVADA
RES-092-2	PED-092	2	LOT-PT-057	ALM-EXP	\N	RESERVADA
RES-092-3	PED-092	3	LOT-PT-026	ALM-PT-01	\N	RESERVADA
RES-093-1	PED-093	1	LOT-PT-020	ALM-EXP	\N	CONSUMIDA
RES-093-2	PED-093	2	LOT-PT-013	ALM-PT-01	\N	CONSUMIDA
RES-094-1	PED-094	1	LOT-PT-001	ALM-PT-01	\N	CONSUMIDA
RES-095-1	PED-095	1	LOT-PT-025	ALM-PT-02	\N	RESERVADA
RES-097-1	PED-097	1	LOT-PT-042	ALM-PT-01	\N	RESERVADA
RES-097-2	PED-097	2	LOT-PT-017	ALM-PT-02	\N	RESERVADA
RES-097-3	PED-097	3	LOT-PT-022	ALM-PT-01	\N	RESERVADA
RES-098-1	PED-098	1	LOT-PT-048	ALM-PT-02	\N	CONSUMIDA
RES-098-2	PED-098	2	LOT-PT-040	ALM-PT-01	\N	CONSUMIDA
RES-099-1	PED-099	1	LOT-PT-033	ALM-EXP	\N	RESERVADA
RES-099-2	PED-099	2	LOT-PT-028	ALM-PT-02	\N	RESERVADA
RES-101-1	PED-101	1	LOT-PT-051	ALM-PT-02	\N	CONSUMIDA
RES-101-2	PED-101	2	LOT-PT-056	ALM-EXP	\N	CONSUMIDA
RES-101-3	PED-101	3	LOT-PT-024	ALM-PT-01	\N	CONSUMIDA
RES-101-4	PED-101	4	LOT-PT-053	ALM-EXP	\N	CONSUMIDA
RES-102-1	PED-102	1	LOT-PT-039	ALM-PT-02	\N	CONSUMIDA
RES-103-1	PED-103	1	LOT-PT-057	ALM-PT-01	\N	RESERVADA
RES-103-2	PED-103	2	LOT-PT-057	ALM-PT-01	\N	RESERVADA
RES-104-1	PED-104	1	LOT-PT-010	ALM-PT-02	\N	RESERVADA
RES-104-2	PED-104	2	LOT-PT-032	ALM-PT-02	\N	RESERVADA
RES-105-1	PED-105	1	LOT-PT-018	ALM-PT-01	\N	RESERVADA
RES-105-2	PED-105	2	LOT-PT-030	ALM-PT-02	\N	RESERVADA
RES-106-1	PED-106	1	LOT-PT-060	ALM-PT-01	\N	RESERVADA
RES-106-2	PED-106	2	LOT-PT-007	ALM-EXP	\N	RESERVADA
RES-106-3	PED-106	3	LOT-PT-046	ALM-PT-01	\N	LIBERADA
RES-107-1	PED-107	1	LOT-PT-004	ALM-EXP	\N	CONSUMIDA
RES-107-2	PED-107	2	LOT-PT-015	ALM-PT-02	\N	LIBERADA
RES-108-1	PED-108	1	LOT-PT-022	ALM-PT-01	\N	RESERVADA
RES-108-2	PED-108	2	LOT-PT-017	ALM-PT-02	\N	RESERVADA
RES-108-3	PED-108	3	LOT-PT-019	ALM-PT-02	\N	LIBERADA
RES-109-1	PED-109	1	LOT-PT-004	ALM-PT-01	\N	RESERVADA
RES-109-2	PED-109	2	LOT-PT-060	ALM-PT-01	\N	RESERVADA
RES-110-1	PED-110	1	LOT-PT-018	ALM-PT-01	\N	CONSUMIDA
RES-110-2	PED-110	2	LOT-PT-031	ALM-PT-01	\N	CONSUMIDA
RES-110-3	PED-110	3	LOT-PT-010	ALM-PT-01	\N	LIBERADA
RES-110-4	PED-110	4	LOT-PT-044	ALM-PT-02	\N	LIBERADA
RES-112-1	PED-112	1	LOT-PT-053	ALM-PT-01	\N	CONSUMIDA
RES-112-2	PED-112	2	LOT-PT-026	ALM-PT-01	\N	CONSUMIDA
RES-112-3	PED-112	3	LOT-PT-057	ALM-PT-01	\N	CONSUMIDA
RES-112-4	PED-112	4	LOT-PT-035	ALM-PT-01	\N	CONSUMIDA
RES-113-1	PED-113	1	LOT-PT-012	ALM-EXP	\N	LIBERADA
RES-113-2	PED-113	2	LOT-PT-017	ALM-PT-02	\N	CONSUMIDA
RES-114-1	PED-114	1	LOT-PT-030	ALM-PT-02	\N	RESERVADA
RES-114-2	PED-114	2	LOT-PT-016	ALM-EXP	\N	RESERVADA
RES-114-3	PED-114	3	LOT-PT-003	ALM-PT-02	\N	RESERVADA
RES-114-4	PED-114	4	LOT-PT-050	ALM-EXP	\N	RESERVADA
RES-115-1	PED-115	1	LOT-PT-056	ALM-EXP	\N	CONSUMIDA
RES-115-2	PED-115	2	LOT-PT-032	ALM-PT-01	\N	CONSUMIDA
RES-115-3	PED-115	3	LOT-PT-052	ALM-EXP	\N	CONSUMIDA
RES-115-4	PED-115	4	LOT-PT-008	ALM-PT-01	\N	CONSUMIDA
RES-116-1	PED-116	1	LOT-PT-015	ALM-PT-01	\N	CONSUMIDA
RES-116-2	PED-116	2	LOT-PT-009	ALM-EXP	\N	CONSUMIDA
RES-116-3	PED-116	3	LOT-PT-001	ALM-PT-02	\N	LIBERADA
RES-116-4	PED-116	4	LOT-PT-051	ALM-PT-01	\N	CONSUMIDA
RES-117-1	PED-117	1	LOT-PT-057	ALM-PT-02	\N	CONSUMIDA
RES-117-2	PED-117	2	LOT-PT-049	ALM-EXP	\N	CONSUMIDA
RES-117-3	PED-117	3	LOT-PT-039	ALM-EXP	\N	CONSUMIDA
RES-117-4	PED-117	4	LOT-PT-050	ALM-PT-01	\N	CONSUMIDA
RES-118-1	PED-118	1	LOT-PT-060	ALM-PT-02	\N	RESERVADA
RES-118-2	PED-118	2	LOT-PT-039	ALM-EXP	\N	RESERVADA
RES-118-3	PED-118	3	LOT-PT-060	ALM-PT-02	\N	RESERVADA
RES-118-4	PED-118	4	LOT-PT-037	ALM-PT-01	\N	RESERVADA
RES-119-1	PED-119	1	LOT-PT-031	ALM-EXP	\N	CONSUMIDA
RES-119-2	PED-119	2	LOT-PT-037	ALM-PT-02	\N	CONSUMIDA
RES-119-3	PED-119	3	LOT-PT-010	ALM-PT-02	\N	CONSUMIDA
RES-120-1	PED-120	1	LOT-PT-019	ALM-PT-02	\N	RESERVADA
RES-121-1	PED-121	1	LOT-PT-007	ALM-PT-01	\N	CONSUMIDA
RES-121-2	PED-121	2	LOT-PT-020	ALM-PT-02	\N	CONSUMIDA
RES-121-3	PED-121	3	LOT-PT-039	ALM-PT-02	\N	CONSUMIDA
RES-121-4	PED-121	4	LOT-PT-015	ALM-PT-01	\N	CONSUMIDA
RES-122-1	PED-122	1	LOT-PT-018	ALM-PT-01	\N	RESERVADA
RES-122-2	PED-122	2	LOT-PT-058	ALM-PT-01	\N	RESERVADA
RES-123-1	PED-123	1	LOT-PT-056	ALM-PT-01	\N	RESERVADA
RES-123-2	PED-123	2	LOT-PT-020	ALM-PT-01	\N	RESERVADA
RES-123-3	PED-123	3	LOT-PT-015	ALM-PT-01	\N	RESERVADA
RES-124-1	PED-124	1	LOT-PT-004	ALM-PT-02	\N	RESERVADA
RES-124-2	PED-124	2	LOT-PT-009	ALM-PT-01	\N	RESERVADA
RES-124-3	PED-124	3	LOT-PT-054	ALM-PT-02	\N	RESERVADA
RES-125-1	PED-125	1	LOT-PT-009	ALM-PT-01	\N	RESERVADA
RES-125-2	PED-125	2	LOT-PT-039	ALM-PT-02	\N	RESERVADA
RES-125-3	PED-125	3	LOT-PT-008	ALM-EXP	\N	RESERVADA
RES-125-4	PED-125	4	LOT-PT-025	ALM-PT-02	\N	RESERVADA
RES-126-1	PED-126	1	LOT-PT-019	ALM-PT-02	\N	LIBERADA
RES-126-2	PED-126	2	LOT-PT-030	ALM-PT-02	\N	CONSUMIDA
RES-126-3	PED-126	3	LOT-PT-056	ALM-PT-02	\N	LIBERADA
RES-127-1	PED-127	1	LOT-PT-049	ALM-EXP	\N	LIBERADA
RES-127-2	PED-127	2	LOT-PT-050	ALM-EXP	\N	RESERVADA
RES-127-3	PED-127	3	LOT-PT-037	ALM-EXP	\N	LIBERADA
RES-128-1	PED-128	1	LOT-PT-041	ALM-EXP	\N	RESERVADA
RES-128-2	PED-128	2	LOT-PT-010	ALM-EXP	\N	RESERVADA
RES-128-3	PED-128	3	LOT-PT-046	ALM-EXP	\N	RESERVADA
RES-128-4	PED-128	4	LOT-PT-018	ALM-EXP	\N	RESERVADA
RES-129-1	PED-129	1	LOT-PT-028	ALM-PT-02	\N	RESERVADA
RES-129-2	PED-129	2	LOT-PT-010	ALM-PT-02	\N	RESERVADA
RES-129-3	PED-129	3	LOT-PT-002	ALM-PT-02	\N	RESERVADA
RES-129-4	PED-129	4	LOT-PT-008	ALM-PT-02	\N	RESERVADA
RES-130-1	PED-130	1	LOT-PT-051	ALM-PT-01	\N	CONSUMIDA
RES-131-1	PED-131	1	LOT-PT-010	ALM-EXP	\N	RESERVADA
RES-131-2	PED-131	2	LOT-PT-006	ALM-PT-01	\N	RESERVADA
RES-131-3	PED-131	3	LOT-PT-008	ALM-PT-01	\N	RESERVADA
RES-134-1	PED-134	1	LOT-PT-052	ALM-EXP	\N	CONSUMIDA
RES-134-2	PED-134	2	LOT-PT-001	ALM-PT-01	\N	CONSUMIDA
RES-134-3	PED-134	3	LOT-PT-053	ALM-EXP	\N	CONSUMIDA
RES-135-1	PED-135	1	LOT-PT-026	ALM-PT-02	\N	LIBERADA
RES-135-2	PED-135	2	LOT-PT-015	ALM-PT-01	\N	CONSUMIDA
RES-135-3	PED-135	3	LOT-PT-053	ALM-PT-02	\N	CONSUMIDA
RES-136-1	PED-136	1	LOT-PT-050	ALM-PT-02	\N	CONSUMIDA
RES-136-2	PED-136	2	LOT-PT-008	ALM-PT-02	\N	CONSUMIDA
RES-136-3	PED-136	3	LOT-PT-033	ALM-EXP	\N	CONSUMIDA
RES-137-1	PED-137	1	LOT-PT-037	ALM-PT-02	\N	LIBERADA
RES-137-2	PED-137	2	LOT-PT-043	ALM-PT-02	\N	RESERVADA
RES-137-3	PED-137	3	LOT-PT-027	ALM-EXP	\N	RESERVADA
RES-137-4	PED-137	4	LOT-PT-021	ALM-PT-02	\N	LIBERADA
RES-138-1	PED-138	1	LOT-PT-012	ALM-EXP	\N	LIBERADA
RES-138-2	PED-138	2	LOT-PT-009	ALM-EXP	\N	RESERVADA
RES-138-3	PED-138	3	LOT-PT-055	ALM-PT-01	\N	RESERVADA
RES-138-4	PED-138	4	LOT-PT-007	ALM-PT-02	\N	RESERVADA
RES-139-1	PED-139	1	LOT-PT-052	ALM-PT-02	\N	RESERVADA
RES-140-1	PED-140	1	LOT-PT-040	ALM-EXP	\N	RESERVADA
RES-140-2	PED-140	2	LOT-PT-053	ALM-EXP	\N	RESERVADA
RES-140-3	PED-140	3	LOT-PT-009	ALM-PT-02	\N	RESERVADA
RES-140-4	PED-140	4	LOT-PT-027	ALM-EXP	\N	RESERVADA
RES-141-1	PED-141	1	LOT-PT-047	ALM-PT-01	\N	RESERVADA
RES-141-2	PED-141	2	LOT-PT-009	ALM-PT-01	\N	RESERVADA
RES-142-1	PED-142	1	LOT-PT-028	ALM-PT-01	\N	CONSUMIDA
RES-142-2	PED-142	2	LOT-PT-028	ALM-PT-02	\N	CONSUMIDA
RES-142-3	PED-142	3	LOT-PT-051	ALM-PT-01	\N	CONSUMIDA
RES-142-4	PED-142	4	LOT-PT-034	ALM-PT-02	\N	CONSUMIDA
RES-143-1	PED-143	1	LOT-PT-018	ALM-EXP	\N	CONSUMIDA
RES-143-2	PED-143	2	LOT-PT-020	ALM-EXP	\N	CONSUMIDA
RES-143-3	PED-143	3	LOT-PT-005	ALM-EXP	\N	CONSUMIDA
RES-143-4	PED-143	4	LOT-PT-007	ALM-PT-01	\N	CONSUMIDA
RES-144-1	PED-144	1	LOT-PT-015	ALM-PT-02	\N	CONSUMIDA
RES-144-2	PED-144	2	LOT-PT-002	ALM-EXP	\N	LIBERADA
RES-144-3	PED-144	3	LOT-PT-037	ALM-PT-01	\N	CONSUMIDA
RES-144-4	PED-144	4	LOT-PT-056	ALM-PT-01	\N	CONSUMIDA
RES-147-1	PED-147	1	LOT-PT-013	ALM-PT-01	\N	RESERVADA
RES-147-2	PED-147	2	LOT-PT-004	ALM-EXP	\N	RESERVADA
RES-147-3	PED-147	3	LOT-PT-040	ALM-PT-01	\N	LIBERADA
RES-148-1	PED-148	1	LOT-PT-014	ALM-EXP	\N	CONSUMIDA
RES-148-2	PED-148	2	LOT-PT-054	ALM-PT-01	\N	CONSUMIDA
RES-148-3	PED-148	3	LOT-PT-019	ALM-PT-02	\N	CONSUMIDA
RES-148-4	PED-148	4	LOT-PT-030	ALM-PT-01	\N	CONSUMIDA
RES-149-1	PED-149	1	LOT-PT-005	ALM-PT-02	\N	CONSUMIDA
RES-150-1	PED-150	1	LOT-PT-032	ALM-EXP	\N	RESERVADA
RES-150-2	PED-150	2	LOT-PT-005	ALM-PT-01	\N	RESERVADA
RES-151-1	PED-151	1	LOT-PT-036	ALM-EXP	\N	LIBERADA
RES-151-2	PED-151	2	LOT-PT-031	ALM-PT-01	\N	RESERVADA
RES-151-3	PED-151	3	LOT-PT-016	ALM-PT-02	\N	RESERVADA
RES-152-1	PED-152	1	LOT-PT-027	ALM-PT-02	\N	CONSUMIDA
RES-152-2	PED-152	2	LOT-PT-016	ALM-PT-02	\N	CONSUMIDA
RES-152-3	PED-152	3	LOT-PT-009	ALM-PT-02	\N	CONSUMIDA
RES-152-4	PED-152	4	LOT-PT-055	ALM-EXP	\N	CONSUMIDA
RES-153-1	PED-153	1	LOT-PT-054	ALM-PT-02	\N	RESERVADA
RES-153-2	PED-153	2	LOT-PT-009	ALM-PT-02	\N	RESERVADA
RES-153-3	PED-153	3	LOT-PT-045	ALM-PT-01	\N	RESERVADA
RES-155-1	PED-155	1	LOT-PT-015	ALM-PT-01	\N	CONSUMIDA
RES-155-2	PED-155	2	LOT-PT-055	ALM-PT-01	\N	CONSUMIDA
RES-156-1	PED-156	1	LOT-PT-015	ALM-PT-02	\N	CONSUMIDA
RES-157-1	PED-157	1	LOT-PT-005	ALM-PT-02	\N	CONSUMIDA
RES-158-1	PED-158	1	LOT-PT-040	ALM-EXP	\N	RESERVADA
RES-159-1	PED-159	1	LOT-PT-010	ALM-PT-02	\N	RESERVADA
RES-159-2	PED-159	2	LOT-PT-019	ALM-PT-01	\N	RESERVADA
RES-159-3	PED-159	3	LOT-PT-057	ALM-PT-02	\N	RESERVADA
RES-159-4	PED-159	4	LOT-PT-051	ALM-PT-01	\N	RESERVADA
RES-160-1	PED-160	1	LOT-PT-052	ALM-PT-01	\N	RESERVADA
RES-160-2	PED-160	2	LOT-PT-049	ALM-PT-02	\N	RESERVADA
RES-161-1	PED-161	1	LOT-PT-005	ALM-PT-01	\N	RESERVADA
RES-161-2	PED-161	2	LOT-PT-053	ALM-EXP	\N	RESERVADA
RES-161-3	PED-161	3	LOT-PT-053	ALM-PT-01	\N	LIBERADA
RES-161-4	PED-161	4	LOT-PT-005	ALM-PT-02	\N	RESERVADA
RES-163-1	PED-163	1	LOT-PT-005	ALM-PT-01	\N	CONSUMIDA
RES-163-2	PED-163	2	LOT-PT-030	ALM-PT-01	\N	LIBERADA
RES-163-3	PED-163	3	LOT-PT-009	ALM-PT-02	\N	CONSUMIDA
RES-163-4	PED-163	4	LOT-PT-060	ALM-PT-01	\N	CONSUMIDA
RES-164-1	PED-164	1	LOT-PT-018	ALM-PT-02	\N	CONSUMIDA
RES-164-2	PED-164	2	LOT-PT-016	ALM-PT-02	\N	CONSUMIDA
RES-165-1	PED-165	1	LOT-PT-027	ALM-PT-01	\N	CONSUMIDA
RES-166-1	PED-166	1	LOT-PT-029	ALM-PT-01	\N	CONSUMIDA
RES-166-2	PED-166	2	LOT-PT-026	ALM-EXP	\N	CONSUMIDA
RES-167-1	PED-167	1	LOT-PT-060	ALM-PT-01	\N	CONSUMIDA
RES-168-1	PED-168	1	LOT-PT-001	ALM-PT-02	\N	CONSUMIDA
RES-168-2	PED-168	2	LOT-PT-044	ALM-EXP	\N	CONSUMIDA
RES-168-3	PED-168	3	LOT-PT-024	ALM-PT-01	\N	CONSUMIDA
RES-169-1	PED-169	1	LOT-PT-055	ALM-PT-02	\N	CONSUMIDA
RES-169-2	PED-169	2	LOT-PT-054	ALM-PT-01	\N	CONSUMIDA
RES-170-1	PED-170	1	LOT-PT-008	ALM-EXP	\N	CONSUMIDA
RES-170-2	PED-170	2	LOT-PT-053	ALM-EXP	\N	LIBERADA
RES-170-3	PED-170	3	LOT-PT-054	ALM-PT-01	\N	CONSUMIDA
RES-171-1	PED-171	1	LOT-PT-045	ALM-EXP	\N	CONSUMIDA
RES-172-1	PED-172	1	LOT-PT-035	ALM-EXP	\N	RESERVADA
RES-172-2	PED-172	2	LOT-PT-038	ALM-PT-02	\N	RESERVADA
RES-172-3	PED-172	3	LOT-PT-051	ALM-PT-02	\N	RESERVADA
RES-172-4	PED-172	4	LOT-PT-054	ALM-EXP	\N	RESERVADA
RES-173-1	PED-173	1	LOT-PT-059	ALM-PT-02	\N	CONSUMIDA
RES-173-2	PED-173	2	LOT-PT-005	ALM-EXP	\N	CONSUMIDA
RES-173-3	PED-173	3	LOT-PT-053	ALM-PT-01	\N	CONSUMIDA
RES-173-4	PED-173	4	LOT-PT-052	ALM-PT-01	\N	CONSUMIDA
RES-175-1	PED-175	1	LOT-PT-012	ALM-PT-01	\N	CONSUMIDA
RES-175-2	PED-175	2	LOT-PT-014	ALM-PT-01	\N	CONSUMIDA
RES-175-3	PED-175	3	LOT-PT-046	ALM-EXP	\N	CONSUMIDA
RES-175-4	PED-175	4	LOT-PT-037	ALM-EXP	\N	CONSUMIDA
RES-176-1	PED-176	1	LOT-PT-012	ALM-PT-02	\N	LIBERADA
RES-176-2	PED-176	2	LOT-PT-004	ALM-PT-02	\N	CONSUMIDA
RES-177-1	PED-177	1	LOT-PT-016	ALM-PT-02	\N	RESERVADA
RES-177-2	PED-177	2	LOT-PT-053	ALM-EXP	\N	RESERVADA
RES-177-3	PED-177	3	LOT-PT-037	ALM-PT-02	\N	RESERVADA
RES-178-1	PED-178	1	LOT-PT-026	ALM-PT-01	\N	RESERVADA
RES-179-1	PED-179	1	LOT-PT-014	ALM-EXP	\N	LIBERADA
RES-179-2	PED-179	2	LOT-PT-012	ALM-PT-02	\N	RESERVADA
RES-180-1	PED-180	1	LOT-PT-039	ALM-PT-02	\N	CONSUMIDA
RES-181-1	PED-181	1	LOT-PT-039	ALM-EXP	\N	LIBERADA
RES-181-2	PED-181	2	LOT-PT-047	ALM-EXP	\N	CONSUMIDA
RES-181-3	PED-181	3	LOT-PT-028	ALM-PT-02	\N	CONSUMIDA
RES-182-1	PED-182	1	LOT-PT-030	ALM-PT-02	\N	LIBERADA
RES-182-2	PED-182	2	LOT-PT-003	ALM-EXP	\N	LIBERADA
RES-182-3	PED-182	3	LOT-PT-008	ALM-EXP	\N	CONSUMIDA
RES-183-1	PED-183	1	LOT-PT-046	ALM-PT-01	\N	LIBERADA
RES-183-2	PED-183	2	LOT-PT-037	ALM-PT-02	\N	CONSUMIDA
RES-183-3	PED-183	3	LOT-PT-035	ALM-EXP	\N	CONSUMIDA
RES-184-1	PED-184	1	LOT-PT-037	ALM-PT-01	\N	CONSUMIDA
RES-184-2	PED-184	2	LOT-PT-043	ALM-EXP	\N	LIBERADA
RES-184-3	PED-184	3	LOT-PT-051	ALM-PT-01	\N	LIBERADA
RES-184-4	PED-184	4	LOT-PT-040	ALM-EXP	\N	CONSUMIDA
RES-185-1	PED-185	1	LOT-PT-048	ALM-EXP	\N	CONSUMIDA
RES-185-2	PED-185	2	LOT-PT-043	ALM-EXP	\N	CONSUMIDA
RES-186-1	PED-186	1	LOT-PT-029	ALM-PT-01	\N	CONSUMIDA
RES-186-2	PED-186	2	LOT-PT-035	ALM-EXP	\N	CONSUMIDA
RES-187-1	PED-187	1	LOT-PT-049	ALM-EXP	\N	CONSUMIDA
RES-187-2	PED-187	2	LOT-PT-060	ALM-PT-01	\N	CONSUMIDA
RES-187-3	PED-187	3	LOT-PT-032	ALM-EXP	\N	CONSUMIDA
RES-187-4	PED-187	4	LOT-PT-018	ALM-PT-01	\N	CONSUMIDA
RES-188-1	PED-188	1	LOT-PT-035	ALM-PT-01	\N	RESERVADA
RES-188-2	PED-188	2	LOT-PT-060	ALM-EXP	\N	RESERVADA
RES-188-3	PED-188	3	LOT-PT-018	ALM-PT-02	\N	RESERVADA
RES-188-4	PED-188	4	LOT-PT-010	ALM-PT-01	\N	RESERVADA
RES-189-1	PED-189	1	LOT-PT-031	ALM-PT-01	\N	RESERVADA
RES-189-2	PED-189	2	LOT-PT-049	ALM-EXP	\N	RESERVADA
RES-190-1	PED-190	1	LOT-PT-056	ALM-PT-01	\N	CONSUMIDA
RES-190-2	PED-190	2	LOT-PT-018	ALM-PT-01	\N	CONSUMIDA
RES-190-3	PED-190	3	LOT-PT-027	ALM-PT-02	\N	CONSUMIDA
RES-191-1	PED-191	1	LOT-PT-008	ALM-PT-01	\N	CONSUMIDA
RES-191-2	PED-191	2	LOT-PT-047	ALM-EXP	\N	CONSUMIDA
RES-191-3	PED-191	3	LOT-PT-004	ALM-EXP	\N	CONSUMIDA
RES-191-4	PED-191	4	LOT-PT-024	ALM-PT-01	\N	CONSUMIDA
RES-192-1	PED-192	1	LOT-PT-051	ALM-EXP	\N	RESERVADA
RES-192-2	PED-192	2	LOT-PT-040	ALM-PT-02	\N	RESERVADA
RES-192-3	PED-192	3	LOT-PT-027	ALM-PT-01	\N	RESERVADA
RES-193-1	PED-193	1	LOT-PT-004	ALM-PT-01	\N	CONSUMIDA
RES-193-2	PED-193	2	LOT-PT-022	ALM-EXP	\N	CONSUMIDA
RES-193-3	PED-193	3	LOT-PT-015	ALM-PT-01	\N	LIBERADA
RES-193-4	PED-193	4	LOT-PT-060	ALM-EXP	\N	CONSUMIDA
RES-194-1	PED-194	1	LOT-PT-059	ALM-PT-01	\N	LIBERADA
RES-194-2	PED-194	2	LOT-PT-034	ALM-PT-02	\N	CONSUMIDA
RES-194-3	PED-194	3	LOT-PT-049	ALM-PT-02	\N	CONSUMIDA
RES-196-1	PED-196	1	LOT-PT-033	ALM-PT-01	\N	RESERVADA
RES-196-2	PED-196	2	LOT-PT-058	ALM-PT-01	\N	RESERVADA
RES-196-3	PED-196	3	LOT-PT-015	ALM-PT-02	\N	LIBERADA
RES-196-4	PED-196	4	LOT-PT-055	ALM-EXP	\N	RESERVADA
RES-197-1	PED-197	1	LOT-PT-018	ALM-PT-02	\N	RESERVADA
RES-197-2	PED-197	2	LOT-PT-017	ALM-PT-02	\N	RESERVADA
RES-197-3	PED-197	3	LOT-PT-052	ALM-PT-01	\N	RESERVADA
RES-197-4	PED-197	4	LOT-PT-039	ALM-EXP	\N	RESERVADA
RES-198-1	PED-198	1	LOT-PT-059	ALM-EXP	\N	CONSUMIDA
RES-198-2	PED-198	2	LOT-PT-036	ALM-PT-02	\N	CONSUMIDA
RES-198-3	PED-198	3	LOT-PT-042	ALM-PT-01	\N	CONSUMIDA
RES-198-4	PED-198	4	LOT-PT-006	ALM-EXP	\N	CONSUMIDA
RES-199-1	PED-199	1	LOT-PT-046	ALM-PT-01	\N	RESERVADA
RES-199-2	PED-199	2	LOT-PT-001	ALM-PT-02	\N	RESERVADA
RES-199-3	PED-199	3	LOT-PT-007	ALM-PT-02	\N	RESERVADA
RES-200-1	PED-200	1	LOT-PT-002	ALM-EXP	\N	RESERVADA
RES-200-2	PED-200	2	LOT-PT-009	ALM-PT-01	\N	RESERVADA
\.


--
-- Data for Name: responsabilidades; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.responsabilidades (id_responsabilidad, descripcion) FROM stdin;
1	Supervisar el área asignada
2	Control de calidad del producto
3	Gestión de inventarios y lotes
4	Atención y seguimiento de pedidos
5	Evaluación y registro de proveedores
6	Gestión de pagos y cobranzas
7	Elaboración de reportes semanales
8	Capacitación del personal a cargo
9	Seguridad y salud ocupacional
10	Coordinación logística de despachos
11	Alta y actualización de datos maestros
12	Conciliación de comprobantes de pago
\.


--
-- Data for Name: rol_documentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.rol_documentos (codigo_rol, codigo_tipo_documento, accion) FROM stdin;
\.


--
-- Data for Name: rol_reemplazos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.rol_reemplazos (codigo_rol, codigo_trabajador_reemplazo, prioridad) FROM stdin;
\.


--
-- Data for Name: rol_responsabilidades; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.rol_responsabilidades (codigo_rol, id_responsabilidad) FROM stdin;
\.


--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.roles (codigo_rol, codigo_cargo, codigo_area, reporta_a_rol, nivel, descripcion) FROM stdin;
R_GG	GER_GEN	GER	\N	1	Gerente General
R_JV	JCR_VTAS	COM	R_GG	2	Jefe Comercial
R_AV1	AS_VTAS	COM	R_JV	3	Asesor Ventas 1
R_AV2	AS_VTAS	COM	R_JV	3	Asesor Ventas 2
R_AV3	AS_VTAS	COM	R_JV	3	Asesor Ventas 3
R_JP	JPR_PROD	PROD	R_GG	2	Jefe Producción
R_OT1	OP_TXTIL	PROD	R_JP	3	Operario 1
R_OT2	OP_TXTIL	PROD	R_JP	3	Operario 2
R_OT3	OP_TXTIL	PROD	R_JP	3	Operario 3
R_OT4	OP_TXTIL	PROD	R_JP	3	Operario 4
R_OT5	OP_TXTIL	PROD	R_JP	3	Operario 5
R_OT6	OP_TXTIL	PROD	R_JP	3	Operario 6
R_TJ	TE_JEF	PROD	R_JP	3	Jefe Tejido
R_OJ1	OP_TEJ	PROD	R_TJ	4	Tejedor 1
R_OJ2	OP_TEJ	PROD	R_TJ	4	Tejedor 2
R_OJ3	OP_TEJ	PROD	R_TJ	4	Tejedor 3
R_OJ4	OP_TEJ	PROD	R_TJ	4	Tejedor 4
R_OJ5	OP_TEJ	PROD	R_TJ	4	Tejedor 5
R_JA	JCR_ALM	LOG	R_JP	3	Jefe Almacén
R_AA1	AS_ALM	LOG	R_JA	4	Asist Almacén 1
R_AA2	AS_ALM	LOG	R_JA	4	Asist Almacén 2
R_JC	JCR_CAL	CAL	R_GG	2	Jefe Control Calidad
R_Q1	OP_COST	CAL	R_JC	3	Costurero 1
R_Q2	OP_COST	CAL	R_JC	3	Costurero 2
R_JA2	JCR_ADM	ADM	R_GG	2	Jefe Administración
R_CO	CON_ADM	ADM	R_JA2	3	Contador
R_RH	RH_RRHH	RH	R_GG	2	Analista RRHH
R_MK	MK_MKT	MK	R_GG	2	Marketing
R_TI	TI_DEV	TI	R_GG	2	TI
R_AI	AS_PROD	PROD	R_JP	4	Asist Producción
R_IV1	AL_INV	LOG	R_JA	4	Auxiliar Inventario 1
R_IV2	AL_INV	LOG	R_JA	4	Auxiliar Inventario 2
\.


--
-- Data for Name: tipos_documento_operativo; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.tipos_documento_operativo (codigo_tipo_documento, nombre) FROM stdin;
FICHA_TECNICA	Ficha técnica
COTIZACION	Cotización
FACTURA	Factura
GUIA_REMISION	Guía de remisión
ORDEN_COMPRA	Orden de compra
ORDEN_PRODUCCION	Orden de producción
REGISTRO_ASISTENCIA	Registro de asistencia
REPORTE_INCIDENTE	Reporte de incidente
CONTRATO	Contrato
INFORME_CALIDAD	Informe de calidad
RESERVA_INVENTARIO	Reserva de inventario
PLANILLA	Planilla de personal
\.


--
-- Data for Name: trabajador_roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.trabajador_roles (codigo_trabajador, codigo_rol, fecha_desde, fecha_hasta, es_principal) FROM stdin;
TR-001	R_RH	2014-10-30	\N	1
TR-001	R_JC	2014-10-30	\N	0
TR-002	R_JP	2018-07-10	\N	1
TR-002	R_GG	2018-07-10	\N	0
TR-003	R_OT5	2010-12-22	\N	1
TR-003	R_OT1	2010-12-22	\N	0
TR-004	R_OJ3	2011-10-08	\N	1
TR-004	R_AA1	2011-10-08	\N	0
TR-005	R_CO	2014-04-25	\N	1
TR-005	R_OJ2	2014-04-25	\N	0
TR-006	R_OT6	2011-10-16	\N	1
TR-007	R_Q1	2020-03-03	\N	1
TR-007	R_AA2	2020-03-03	\N	0
TR-008	R_OT1	2017-12-20	\N	1
TR-008	R_GG	2017-12-20	\N	0
TR-009	R_AA1	2024-03-29	\N	1
TR-010	R_TJ	2018-07-06	\N	1
TR-011	R_OJ4	2011-04-04	\N	1
TR-011	R_AV1	2011-04-04	\N	0
TR-012	R_OT4	2016-01-03	\N	1
TR-013	R_TI	2024-09-13	\N	1
TR-014	R_OJ2	2013-02-17	\N	1
TR-015	R_JA2	2023-02-10	\N	1
TR-015	R_CO	2023-02-10	\N	0
TR-016	R_AA2	2014-12-02	\N	1
TR-016	R_Q2	2014-12-02	\N	0
TR-017	R_IV1	2012-01-15	\N	1
TR-018	R_JV	2025-04-06	\N	1
TR-019	R_OJ1	2023-05-14	\N	1
TR-019	R_TJ	2023-05-14	\N	0
TR-020	R_JA	2010-04-05	\N	1
TR-021	R_AV1	2024-05-17	\N	1
TR-021	R_IV2	2024-05-17	\N	0
TR-022	R_OJ5	2020-03-05	\N	1
TR-022	R_JA	2020-03-05	\N	0
TR-023	R_JC	2021-05-21	\N	1
TR-024	R_AV2	2014-06-18	\N	1
TR-024	R_GG	2014-06-18	\N	0
TR-025	R_AI	2010-01-05	\N	1
TR-026	R_AV3	2018-02-21	\N	1
TR-027	R_MK	2015-05-28	\N	1
TR-027	R_OJ3	2015-05-28	\N	0
TR-028	R_IV2	2011-07-21	\N	1
TR-029	R_OT3	2024-10-18	\N	1
TR-030	R_Q2	2021-11-01	\N	1
TR-030	R_TJ	2021-11-01	\N	0
TR-031	R_GG	2025-06-22	\N	1
TR-032	R_OT2	2019-10-29	\N	1
TR-032	R_Q1	2019-10-29	\N	0
TR-033	R_RH	2015-01-15	\N	1
TR-033	R_JV	2015-01-15	\N	0
TR-034	R_JP	2015-03-01	\N	1
TR-034	R_TJ	2015-03-01	\N	0
TR-035	R_OT5	2015-02-19	\N	1
TR-036	R_OJ3	2021-07-13	\N	1
TR-037	R_CO	2012-12-19	\N	1
TR-037	R_IV2	2012-12-19	\N	0
TR-038	R_OT6	2015-06-14	\N	1
TR-038	R_JP	2015-06-14	\N	0
TR-039	R_Q1	2012-03-05	\N	1
TR-040	R_OT1	2020-06-22	\N	1
TR-040	R_AV3	2020-06-22	\N	0
TR-041	R_AA1	2019-01-12	\N	1
TR-042	R_TJ	2014-04-08	\N	1
TR-042	R_OT6	2014-04-08	\N	0
TR-043	R_OJ4	2016-03-31	\N	1
TR-043	R_OJ1	2016-03-31	\N	0
TR-044	R_OT4	2012-03-13	\N	1
TR-044	R_OJ1	2012-03-13	\N	0
TR-045	R_TI	2015-04-21	\N	1
TR-046	R_OJ2	2018-12-30	\N	1
TR-047	R_JA2	2018-10-04	\N	1
TR-048	R_AA2	2025-08-16	\N	1
TR-049	R_IV1	2014-04-05	\N	1
TR-050	R_JV	2011-05-15	\N	1
TR-050	R_JA	2011-05-15	\N	0
TR-051	R_OJ1	2020-09-10	\N	1
TR-052	R_JA	2021-05-23	\N	1
TR-052	R_CO	2021-05-23	\N	0
TR-053	R_AV1	2011-07-11	\N	1
TR-054	R_OJ5	2022-10-11	\N	1
TR-054	R_OT4	2022-10-11	\N	0
TR-055	R_JC	2011-11-03	\N	1
\.


--
-- Data for Name: trabajadores; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.trabajadores (codigo_trabajador, nombres, apellidos, tipo_vinculo, fecha_ingreso, estado_actual, correo_canal_interno) FROM stdin;
TR-001	Fernando	Pérez Sánchez	PLANILLA	2014-10-30	TRABAJA	fernando.pérez@empresa.pe
TR-002	Fernando	Vargas Cruz	PLANILLA	2018-07-10	TRABAJA	fernando.vargas@empresa.pe
TR-003	Teresa	Aguilar Díaz	PLANILLA	2010-12-22	TRABAJA	teresa.aguilar@empresa.pe
TR-004	Víctor	Flores Gutiérrez	PLANILLA	2011-10-08	TRABAJA	víctor.flores@empresa.pe
TR-005	Leonardo	Ortiz Peña	PLANILLA	2014-04-25	TRABAJA	leonardo.ortiz@empresa.pe
TR-006	Juan	Cáceres Herrera	PLANILLA	2011-10-16	TRABAJA	juan.cáceres@empresa.pe
TR-007	Miguel	Gutiérrez Pérez	PLANILLA	2020-03-03	TRABAJA	miguel.gutiérrez@empresa.pe
TR-008	Ricardo	Huamán Ortiz	PLANILLA	2017-12-20	TRABAJA	ricardo.huamán@empresa.pe
TR-009	Claudia	Mendoza Aguilar	PLANILLA	2024-03-29	TRABAJA	claudia.mendoza@empresa.pe
TR-010	Patricia	Huamán Ávila	PLANILLA	2018-07-06	TRABAJA	patricia.huamán@empresa.pe
TR-011	Natalia	Cáceres Silva	PLANILLA	2011-04-04	TRABAJA	natalia.cáceres@empresa.pe
TR-012	Rosa	Silva Castillo	PLANILLA	2016-01-03	TRABAJA	rosa.silva@empresa.pe
TR-013	Karla	Silva Mamani	PLANILLA	2024-09-13	TRABAJA	karla.silva@empresa.pe
TR-014	Francisco	Sánchez Díaz	PLANILLA	2013-02-17	TRABAJA	francisco.sánchez@empresa.pe
TR-015	Natalia	Valdivia Díaz	PLANILLA	2023-02-10	TRABAJA	natalia.valdivia@empresa.pe
TR-016	Rubén	Castillo Ortiz	PLANILLA	2014-12-02	TRABAJA	rubén.castillo@empresa.pe
TR-017	Pedro	Espinoza Palacios	PLANILLA	2012-01-15	TRABAJA	pedro.espinoza@empresa.pe
TR-018	Miguel	Sánchez Huamán	PLANILLA	2025-04-06	TRABAJA	miguel.sánchez@empresa.pe
TR-019	Luis	Gutiérrez Gutiérrez	PLANILLA	2023-05-14	TRABAJA	luis.gutiérrez@empresa.pe
TR-020	Héctor	Díaz Campos	PLANILLA	2010-04-05	TRABAJA	héctor.díaz@empresa.pe
TR-021	Miguel	Valdivia Pérez	PLANILLA	2024-05-17	TRABAJA	miguel.valdivia@empresa.pe
TR-022	Adriana	Ruiz Huamán	PLANILLA	2020-03-05	TRABAJA	adriana.ruiz@empresa.pe
TR-023	Claudia	Espinoza Quispe	PLANILLA	2021-05-21	TRABAJA	claudia.espinoza@empresa.pe
TR-024	Óscar	Espinoza Aguilar	PLANILLA	2014-06-18	TRABAJA	óscar.espinoza@empresa.pe
TR-025	Sofía	Valdivia Farfán	PLANILLA	2010-01-05	TRABAJA	sofía.valdivia@empresa.pe
TR-026	Alberto	López Flores	PLANILLA	2018-02-21	TRABAJA	alberto.lópez@empresa.pe
TR-027	Óscar	Castro Ramos	PLANILLA	2015-05-28	TRABAJA	óscar.castro@empresa.pe
TR-028	Luis	Cruz Palacios	PLANILLA	2011-07-21	TRABAJA	luis.cruz@empresa.pe
TR-029	Víctor	Rojas Rojas	PLANILLA	2024-10-18	TRABAJA	víctor.rojas@empresa.pe
TR-030	Víctor	Huamán Díaz	PLANILLA	2021-11-01	TRABAJA	víctor.huamán@empresa.pe
TR-031	Mauricio	Mamani Valdivia	PLANILLA	2025-06-22	TRABAJA	mauricio.mamani@empresa.pe
TR-032	Adriana	Castillo Ortiz	PLANILLA	2019-10-29	TRABAJA	adriana.castillo@empresa.pe
TR-033	Francisco	Flores Castro	PLANILLA	2015-01-15	TRABAJA	francisco.flores@empresa.pe
TR-034	María	Luna Campos	PLANILLA	2015-03-01	TRABAJA	maría.luna@empresa.pe
TR-035	Carlos	Mendoza Ramos	PLANILLA	2015-02-19	TRABAJA	carlos.mendoza@empresa.pe
TR-036	Rosa	Medina Mendoza	PLANILLA	2021-07-13	TRABAJA	rosa.medina@empresa.pe
TR-037	Diana	Mamani Valdivia	PLANILLA	2012-12-19	TRABAJA	diana.mamani@empresa.pe
TR-038	Rubén	Peña Chávez	PLANILLA	2015-06-14	TRABAJA	rubén.peña@empresa.pe
TR-039	Mauricio	Condori Vargas	PLANILLA	2012-03-05	TRABAJA	mauricio.condori@empresa.pe
TR-040	Ricardo	Ruiz Jiménez	PLANILLA	2020-06-22	TRABAJA	ricardo.ruiz@empresa.pe
TR-041	Juan	Vargas Ramos	TERCEROS	2019-01-12	TRABAJA	juan.vargas@empresa.pe
TR-042	Miguel	Castro Condori	TERCEROS	2014-04-08	TRABAJA	miguel.castro@empresa.pe
TR-043	Pedro	Ruiz Quispe	TERCEROS	2016-03-31	TRABAJA	pedro.ruiz@empresa.pe
TR-044	Luis	Herrera Campos	TERCEROS	2012-03-13	TRABAJA	luis.herrera@empresa.pe
TR-045	Natalia	García Cruz	TERCEROS	2015-04-21	TRABAJA	natalia.garcía@empresa.pe
TR-046	Diana	Chávez Mamani	TERCEROS	2018-12-30	TRABAJA	diana.chávez@empresa.pe
TR-047	Jorge	Gutiérrez García	TERCEROS	2018-10-04	TRABAJA	jorge.gutiérrez@empresa.pe
TR-048	Laura	Herrera Ruiz	TERCEROS	2025-08-16	TRABAJA	laura.herrera@empresa.pe
TR-049	Víctor	Palacios Sánchez	TERCEROS	2014-04-05	NO_TRABAJA	víctor.palacios@empresa.pe
TR-050	Rosa	Luna Valdivia	TERCEROS	2011-05-15	NO_TRABAJA	rosa.luna@empresa.pe
TR-051	Juan	Ramos Luna	PRACTICANTE	2020-09-10	NO_TRABAJA	juan.ramos@empresa.pe
TR-052	Héctor	Huamán Ramos	PRACTICANTE	2021-05-23	NO_TRABAJA	héctor.huamán@empresa.pe
TR-053	Sofía	Mendoza Aguilar	PRACTICANTE	2011-07-11	NO_TRABAJA	sofía.mendoza@empresa.pe
TR-054	Raúl	Castillo Flores	PRACTICANTE	2022-10-11	NO_TRABAJA	raúl.castillo@empresa.pe
TR-055	Valeria	Torres Núñez	PRACTICANTE	2011-11-03	NO_TRABAJA	valeria.torres@empresa.pe
\.


--
-- Data for Name: ubicaciones_inventario; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ubicaciones_inventario (codigo_ubicacion, nombre, descripcion) FROM stdin;
ALM-MP-01	Almacén Materia Prima Zona A	Estanterías 1-4
ALM-MP-02	Almacén Materia Prima Zona B	Estanterías 5-8
ALM-PT-01	Almacén Producto Terminado A	Estanterías 1-6
ALM-PT-02	Almacén Producto Terminado B	Estanterías 7-12
ALM-CUARENTENA	Zona Cuarentena	Retención
ALM-EXP	Almacén Exportación	Pre-despacho
ALM-RES	Zona Reserva	Stock reserva
\.


--
-- Data for Name: unidades_medida; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.unidades_medida (codigo, nombre) FROM stdin;
UNIDAD	Unidad
PIEZA	Pieza
KG	Kilogramo
OTRO	Otra unidad
MT	Metro
ROLLO	Rollo
CAJA	Caja
\.


--
-- Name: abastecimientos_id_abastecimiento_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.abastecimientos_id_abastecimiento_seq', 1, false);


--
-- Name: aplicaciones_pago_id_aplicacion_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.aplicaciones_pago_id_aplicacion_seq', 1, false);


--
-- Name: asistencias_id_asistencia_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.asistencias_id_asistencia_seq', 1, false);


--
-- Name: certificados_id_certificado_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.certificados_id_certificado_seq', 1, false);


--
-- Name: cliente_contactos_id_contacto_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cliente_contactos_id_contacto_seq', 1, false);


--
-- Name: cliente_direcciones_id_direccion_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cliente_direcciones_id_direccion_seq', 1, false);


--
-- Name: cliente_fechas_importantes_id_fecha_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cliente_fechas_importantes_id_fecha_seq', 1, false);


--
-- Name: documento_cambios_id_cambio_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.documento_cambios_id_cambio_seq', 1, false);


--
-- Name: incidencias_registro_id_incidencia_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.incidencias_registro_id_incidencia_seq', 1, false);


--
-- Name: movimientos_inventario_id_movimiento_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.movimientos_inventario_id_movimiento_seq', 1, false);


--
-- Name: permisos_laborales_id_permiso_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.permisos_laborales_id_permiso_seq', 1, false);


--
-- Name: producto_documentos_id_documento_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.producto_documentos_id_documento_seq', 1, false);


--
-- Name: proveedor_certificados_id_proveedor_certificado_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.proveedor_certificados_id_proveedor_certificado_seq', 1, false);


--
-- Name: proveedor_contactos_id_contacto_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.proveedor_contactos_id_contacto_seq', 1, false);


--
-- Name: proveedor_direcciones_id_direccion_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.proveedor_direcciones_id_direccion_seq', 1, false);


--
-- Name: reportes_incidentes_id_incidente_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.reportes_incidentes_id_incidente_seq', 1, false);


--
-- Name: responsabilidades_id_responsabilidad_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.responsabilidades_id_responsabilidad_seq', 1, false);


--
-- Name: abastecimientos abastecimientos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_pkey PRIMARY KEY (id_abastecimiento);


--
-- Name: aplicaciones_pago aplicaciones_pago_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_pkey PRIMARY KEY (id_aplicacion);


--
-- Name: areas areas_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.areas
    ADD CONSTRAINT areas_nombre_key UNIQUE (nombre);


--
-- Name: areas areas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.areas
    ADD CONSTRAINT areas_pkey PRIMARY KEY (codigo_area);


--
-- Name: asistencias asistencias_codigo_trabajador_fecha_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.asistencias
    ADD CONSTRAINT asistencias_codigo_trabajador_fecha_key UNIQUE (codigo_trabajador, fecha);


--
-- Name: asistencias asistencias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.asistencias
    ADD CONSTRAINT asistencias_pkey PRIMARY KEY (id_asistencia);


--
-- Name: cargos cargos_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cargos
    ADD CONSTRAINT cargos_nombre_key UNIQUE (nombre);


--
-- Name: cargos cargos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cargos
    ADD CONSTRAINT cargos_pkey PRIMARY KEY (codigo_cargo);


--
-- Name: certificados certificados_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.certificados
    ADD CONSTRAINT certificados_pkey PRIMARY KEY (id_certificado);


--
-- Name: cliente_contactos cliente_contactos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_contactos
    ADD CONSTRAINT cliente_contactos_pkey PRIMARY KEY (id_contacto);


--
-- Name: cliente_direcciones cliente_direcciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_direcciones
    ADD CONSTRAINT cliente_direcciones_pkey PRIMARY KEY (id_direccion);


--
-- Name: cliente_fechas_importantes cliente_fechas_importantes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_fechas_importantes
    ADD CONSTRAINT cliente_fechas_importantes_pkey PRIMARY KEY (id_fecha);


--
-- Name: cliente_productos_interes cliente_productos_interes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_productos_interes
    ADD CONSTRAINT cliente_productos_interes_pkey PRIMARY KEY (codigo_cliente, codigo_producto);


--
-- Name: clientes clientes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_pkey PRIMARY KEY (codigo_cliente);


--
-- Name: clientes clientes_ruc_tax_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_ruc_tax_id_key UNIQUE (ruc_tax_id);


--
-- Name: compras compras_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_pkey PRIMARY KEY (codigo_compra);


--
-- Name: comprobantes_pago comprobantes_pago_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_pkey PRIMARY KEY (codigo_pago);


--
-- Name: despachos despachos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_pkey PRIMARY KEY (codigo_despacho);


--
-- Name: documento_cambios documento_cambios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_pkey PRIMARY KEY (id_cambio);


--
-- Name: documentos_maestros documentos_maestros_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documentos_maestros
    ADD CONSTRAINT documentos_maestros_pkey PRIMARY KEY (codigo_formato);


--
-- Name: familias_producto familias_producto_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.familias_producto
    ADD CONSTRAINT familias_producto_nombre_key UNIQUE (nombre);


--
-- Name: familias_producto familias_producto_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.familias_producto
    ADD CONSTRAINT familias_producto_pkey PRIMARY KEY (codigo);


--
-- Name: incidencias_registro incidencias_registro_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.incidencias_registro
    ADD CONSTRAINT incidencias_registro_pkey PRIMARY KEY (id_incidencia);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_pkey PRIMARY KEY (codigo_lote, codigo_ubicacion);


--
-- Name: lote_proveedores lote_proveedores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_proveedores
    ADD CONSTRAINT lote_proveedores_pkey PRIMARY KEY (codigo_lote, codigo_proveedor);


--
-- Name: lote_relaciones lote_relaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_pkey PRIMARY KEY (lote_destino, lote_origen);


--
-- Name: lotes lotes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_pkey PRIMARY KEY (codigo_lote);


--
-- Name: materias_primas materias_primas_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.materias_primas
    ADD CONSTRAINT materias_primas_nombre_key UNIQUE (nombre);


--
-- Name: materias_primas materias_primas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.materias_primas
    ADD CONSTRAINT materias_primas_pkey PRIMARY KEY (codigo_materia);


--
-- Name: monedas monedas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.monedas
    ADD CONSTRAINT monedas_pkey PRIMARY KEY (codigo);


--
-- Name: movimientos_inventario movimientos_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_pkey PRIMARY KEY (id_movimiento);


--
-- Name: paises paises_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paises
    ADD CONSTRAINT paises_nombre_key UNIQUE (nombre);


--
-- Name: paises paises_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.paises
    ADD CONSTRAINT paises_pkey PRIMARY KEY (codigo_iso2);


--
-- Name: pedido_detalle pedido_detalle_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_pkey PRIMARY KEY (codigo_pedido, item);


--
-- Name: pedidos pedidos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_pkey PRIMARY KEY (codigo_pedido);


--
-- Name: permisos_laborales permisos_laborales_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.permisos_laborales
    ADD CONSTRAINT permisos_laborales_pkey PRIMARY KEY (id_permiso);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_codigo_cliente_codigo_externo_clie_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_codigo_cliente_codigo_externo_clie_key UNIQUE (codigo_cliente, codigo_externo_cliente);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_pkey PRIMARY KEY (codigo_producto, codigo_cliente);


--
-- Name: producto_composicion producto_composicion_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_composicion
    ADD CONSTRAINT producto_composicion_pkey PRIMARY KEY (codigo_producto, codigo_materia);


--
-- Name: producto_documentos producto_documentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_documentos
    ADD CONSTRAINT producto_documentos_pkey PRIMARY KEY (id_documento);


--
-- Name: producto_ficha_tecnica producto_ficha_tecnica_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_ficha_tecnica
    ADD CONSTRAINT producto_ficha_tecnica_pkey PRIMARY KEY (codigo_producto);


--
-- Name: productos productos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_pkey PRIMARY KEY (codigo_producto);


--
-- Name: productos productos_sku_interno_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_sku_interno_key UNIQUE (sku_interno);


--
-- Name: proveedor_certificados proveedor_certificados_codigo_proveedor_id_certificado_nume_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_codigo_proveedor_id_certificado_nume_key UNIQUE (codigo_proveedor, id_certificado, numero_certificado);


--
-- Name: proveedor_certificados proveedor_certificados_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_pkey PRIMARY KEY (id_proveedor_certificado);


--
-- Name: proveedor_contactos proveedor_contactos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_contactos
    ADD CONSTRAINT proveedor_contactos_pkey PRIMARY KEY (id_contacto);


--
-- Name: proveedor_direcciones proveedor_direcciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_direcciones
    ADD CONSTRAINT proveedor_direcciones_pkey PRIMARY KEY (id_direccion);


--
-- Name: proveedor_productos proveedor_productos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_productos
    ADD CONSTRAINT proveedor_productos_pkey PRIMARY KEY (codigo_proveedor, codigo_producto);


--
-- Name: proveedores proveedores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_pkey PRIMARY KEY (codigo_proveedor);


--
-- Name: proveedores proveedores_ruc_documento_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_ruc_documento_key UNIQUE (ruc_documento);


--
-- Name: reportes_incidentes reportes_incidentes_codigo_incidente_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes_incidentes
    ADD CONSTRAINT reportes_incidentes_codigo_incidente_key UNIQUE (codigo_incidente);


--
-- Name: reportes_incidentes reportes_incidentes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes_incidentes
    ADD CONSTRAINT reportes_incidentes_pkey PRIMARY KEY (id_incidente);


--
-- Name: reservas_inventario reservas_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_pkey PRIMARY KEY (codigo_reserva);


--
-- Name: responsabilidades responsabilidades_descripcion_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.responsabilidades
    ADD CONSTRAINT responsabilidades_descripcion_key UNIQUE (descripcion);


--
-- Name: responsabilidades responsabilidades_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.responsabilidades
    ADD CONSTRAINT responsabilidades_pkey PRIMARY KEY (id_responsabilidad);


--
-- Name: rol_documentos rol_documentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_documentos
    ADD CONSTRAINT rol_documentos_pkey PRIMARY KEY (codigo_rol, codigo_tipo_documento, accion);


--
-- Name: rol_reemplazos rol_reemplazos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_reemplazos
    ADD CONSTRAINT rol_reemplazos_pkey PRIMARY KEY (codigo_rol, codigo_trabajador_reemplazo);


--
-- Name: rol_responsabilidades rol_responsabilidades_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_responsabilidades
    ADD CONSTRAINT rol_responsabilidades_pkey PRIMARY KEY (codigo_rol, id_responsabilidad);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (codigo_rol);


--
-- Name: tipos_documento_operativo tipos_documento_operativo_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_documento_operativo
    ADD CONSTRAINT tipos_documento_operativo_nombre_key UNIQUE (nombre);


--
-- Name: tipos_documento_operativo tipos_documento_operativo_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_documento_operativo
    ADD CONSTRAINT tipos_documento_operativo_pkey PRIMARY KEY (codigo_tipo_documento);


--
-- Name: trabajador_roles trabajador_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trabajador_roles
    ADD CONSTRAINT trabajador_roles_pkey PRIMARY KEY (codigo_trabajador, codigo_rol, fecha_desde);


--
-- Name: trabajadores trabajadores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trabajadores
    ADD CONSTRAINT trabajadores_pkey PRIMARY KEY (codigo_trabajador);


--
-- Name: ubicaciones_inventario ubicaciones_inventario_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ubicaciones_inventario
    ADD CONSTRAINT ubicaciones_inventario_nombre_key UNIQUE (nombre);


--
-- Name: ubicaciones_inventario ubicaciones_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ubicaciones_inventario
    ADD CONSTRAINT ubicaciones_inventario_pkey PRIMARY KEY (codigo_ubicacion);


--
-- Name: unidades_medida unidades_medida_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.unidades_medida
    ADD CONSTRAINT unidades_medida_pkey PRIMARY KEY (codigo);


--
-- Name: abastecimientos abastecimientos_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra);


--
-- Name: abastecimientos abastecimientos_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: abastecimientos abastecimientos_lote_origen_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_lote_origen_fkey FOREIGN KEY (lote_origen) REFERENCES public.lotes(codigo_lote);


--
-- Name: abastecimientos abastecimientos_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: aplicaciones_pago aplicaciones_pago_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra);


--
-- Name: aplicaciones_pago aplicaciones_pago_codigo_pago_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_codigo_pago_fkey FOREIGN KEY (codigo_pago) REFERENCES public.comprobantes_pago(codigo_pago);


--
-- Name: aplicaciones_pago aplicaciones_pago_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- Name: aplicaciones_pago aplicaciones_pago_conciliado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_conciliado_por_fkey FOREIGN KEY (conciliado_por) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: asistencias asistencias_codigo_trabajador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.asistencias
    ADD CONSTRAINT asistencias_codigo_trabajador_fkey FOREIGN KEY (codigo_trabajador) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: cliente_contactos cliente_contactos_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_contactos
    ADD CONSTRAINT cliente_contactos_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_direcciones cliente_direcciones_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_direcciones
    ADD CONSTRAINT cliente_direcciones_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_direcciones cliente_direcciones_pais_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_direcciones
    ADD CONSTRAINT cliente_direcciones_pais_codigo_fkey FOREIGN KEY (pais_codigo) REFERENCES public.paises(codigo_iso2);


--
-- Name: cliente_fechas_importantes cliente_fechas_importantes_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_fechas_importantes
    ADD CONSTRAINT cliente_fechas_importantes_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_productos_interes cliente_productos_interes_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_productos_interes
    ADD CONSTRAINT cliente_productos_interes_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_productos_interes cliente_productos_interes_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente_productos_interes
    ADD CONSTRAINT cliente_productos_interes_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: clientes clientes_mercado_pais_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_mercado_pais_destino_fkey FOREIGN KEY (mercado_pais_destino) REFERENCES public.paises(codigo_iso2);


--
-- Name: clientes clientes_moneda_habitual_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_moneda_habitual_fkey FOREIGN KEY (moneda_habitual) REFERENCES public.monedas(codigo);


--
-- Name: clientes clientes_responsable_comercial_interno_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_responsable_comercial_interno_fkey FOREIGN KEY (responsable_comercial_interno) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: compras compras_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: compras compras_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: comprobantes_pago comprobantes_pago_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: comprobantes_pago comprobantes_pago_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: comprobantes_pago comprobantes_pago_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: comprobantes_pago comprobantes_pago_responsable_registro_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_responsable_registro_fkey FOREIGN KEY (responsable_registro) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: despachos despachos_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- Name: despachos despachos_pais_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_pais_destino_fkey FOREIGN KEY (pais_destino) REFERENCES public.paises(codigo_iso2);


--
-- Name: despachos despachos_responsable_cierre_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_responsable_cierre_fkey FOREIGN KEY (responsable_cierre) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: documento_cambios documento_cambios_aprobo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_aprobo_fkey FOREIGN KEY (aprobo) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: documento_cambios documento_cambios_codigo_formato_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_codigo_formato_fkey FOREIGN KEY (codigo_formato) REFERENCES public.documentos_maestros(codigo_formato);


--
-- Name: documento_cambios documento_cambios_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: documentos_maestros documentos_maestros_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documentos_maestros
    ADD CONSTRAINT documentos_maestros_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: incidencias_registro incidencias_registro_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.incidencias_registro
    ADD CONSTRAINT incidencias_registro_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_codigo_ubicacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_codigo_ubicacion_fkey FOREIGN KEY (codigo_ubicacion) REFERENCES public.ubicaciones_inventario(codigo_ubicacion);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: lote_proveedores lote_proveedores_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_proveedores
    ADD CONSTRAINT lote_proveedores_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: lote_proveedores lote_proveedores_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_proveedores
    ADD CONSTRAINT lote_proveedores_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: lote_relaciones lote_relaciones_lote_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_lote_destino_fkey FOREIGN KEY (lote_destino) REFERENCES public.lotes(codigo_lote);


--
-- Name: lote_relaciones lote_relaciones_lote_origen_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_lote_origen_fkey FOREIGN KEY (lote_origen) REFERENCES public.lotes(codigo_lote);


--
-- Name: lote_relaciones lote_relaciones_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: lotes lotes_codigo_materia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_codigo_materia_fkey FOREIGN KEY (codigo_materia) REFERENCES public.materias_primas(codigo_materia);


--
-- Name: lotes lotes_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: lotes lotes_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: materias_primas materias_primas_unidad_base_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.materias_primas
    ADD CONSTRAINT materias_primas_unidad_base_fkey FOREIGN KEY (unidad_base) REFERENCES public.unidades_medida(codigo);


--
-- Name: movimientos_inventario movimientos_inventario_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: movimientos_inventario movimientos_inventario_codigo_ubicacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_codigo_ubicacion_fkey FOREIGN KEY (codigo_ubicacion) REFERENCES public.ubicaciones_inventario(codigo_ubicacion);


--
-- Name: movimientos_inventario movimientos_inventario_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: movimientos_inventario movimientos_inventario_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: pedido_detalle pedido_detalle_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- Name: pedido_detalle pedido_detalle_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: pedido_detalle pedido_detalle_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: pedidos pedidos_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: pedidos pedidos_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: pedidos pedidos_vendedor_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_vendedor_responsable_fkey FOREIGN KEY (vendedor_responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: permisos_laborales permisos_laborales_aprobado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.permisos_laborales
    ADD CONSTRAINT permisos_laborales_aprobado_por_fkey FOREIGN KEY (aprobado_por) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: permisos_laborales permisos_laborales_codigo_trabajador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.permisos_laborales
    ADD CONSTRAINT permisos_laborales_codigo_trabajador_fkey FOREIGN KEY (codigo_trabajador) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_composicion producto_composicion_codigo_materia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_composicion
    ADD CONSTRAINT producto_composicion_codigo_materia_fkey FOREIGN KEY (codigo_materia) REFERENCES public.materias_primas(codigo_materia);


--
-- Name: producto_composicion producto_composicion_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_composicion
    ADD CONSTRAINT producto_composicion_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_documentos producto_documentos_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_documentos
    ADD CONSTRAINT producto_documentos_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_documentos producto_documentos_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_documentos
    ADD CONSTRAINT producto_documentos_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: producto_ficha_tecnica producto_ficha_tecnica_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_ficha_tecnica
    ADD CONSTRAINT producto_ficha_tecnica_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_ficha_tecnica producto_ficha_tecnica_unidad_peso_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_ficha_tecnica
    ADD CONSTRAINT producto_ficha_tecnica_unidad_peso_fkey FOREIGN KEY (unidad_peso) REFERENCES public.unidades_medida(codigo);


--
-- Name: productos productos_familia_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_familia_codigo_fkey FOREIGN KEY (familia_codigo) REFERENCES public.familias_producto(codigo);


--
-- Name: productos productos_responsable_catalogo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_responsable_catalogo_fkey FOREIGN KEY (responsable_catalogo) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: productos productos_unidad_inventario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_unidad_inventario_fkey FOREIGN KEY (unidad_inventario) REFERENCES public.unidades_medida(codigo);


--
-- Name: proveedor_certificados proveedor_certificados_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_certificados proveedor_certificados_id_certificado_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_id_certificado_fkey FOREIGN KEY (id_certificado) REFERENCES public.certificados(id_certificado);


--
-- Name: proveedor_contactos proveedor_contactos_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_contactos
    ADD CONSTRAINT proveedor_contactos_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_direcciones proveedor_direcciones_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_direcciones
    ADD CONSTRAINT proveedor_direcciones_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_direcciones proveedor_direcciones_pais_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_direcciones
    ADD CONSTRAINT proveedor_direcciones_pais_codigo_fkey FOREIGN KEY (pais_codigo) REFERENCES public.paises(codigo_iso2);


--
-- Name: proveedor_productos proveedor_productos_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_productos
    ADD CONSTRAINT proveedor_productos_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: proveedor_productos proveedor_productos_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedor_productos
    ADD CONSTRAINT proveedor_productos_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedores proveedores_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: reportes_incidentes reportes_incidentes_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes_incidentes
    ADD CONSTRAINT reportes_incidentes_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: reservas_inventario reservas_inventario_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: reservas_inventario reservas_inventario_codigo_pedido_item_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_codigo_pedido_item_fkey FOREIGN KEY (codigo_pedido, item) REFERENCES public.pedido_detalle(codigo_pedido, item);


--
-- Name: reservas_inventario reservas_inventario_codigo_ubicacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_codigo_ubicacion_fkey FOREIGN KEY (codigo_ubicacion) REFERENCES public.ubicaciones_inventario(codigo_ubicacion);


--
-- Name: rol_documentos rol_documentos_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_documentos
    ADD CONSTRAINT rol_documentos_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: rol_documentos rol_documentos_codigo_tipo_documento_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_documentos
    ADD CONSTRAINT rol_documentos_codigo_tipo_documento_fkey FOREIGN KEY (codigo_tipo_documento) REFERENCES public.tipos_documento_operativo(codigo_tipo_documento);


--
-- Name: rol_reemplazos rol_reemplazos_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_reemplazos
    ADD CONSTRAINT rol_reemplazos_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: rol_reemplazos rol_reemplazos_codigo_trabajador_reemplazo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_reemplazos
    ADD CONSTRAINT rol_reemplazos_codigo_trabajador_reemplazo_fkey FOREIGN KEY (codigo_trabajador_reemplazo) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: rol_responsabilidades rol_responsabilidades_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_responsabilidades
    ADD CONSTRAINT rol_responsabilidades_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: rol_responsabilidades rol_responsabilidades_id_responsabilidad_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rol_responsabilidades
    ADD CONSTRAINT rol_responsabilidades_id_responsabilidad_fkey FOREIGN KEY (id_responsabilidad) REFERENCES public.responsabilidades(id_responsabilidad);


--
-- Name: roles roles_codigo_area_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_codigo_area_fkey FOREIGN KEY (codigo_area) REFERENCES public.areas(codigo_area);


--
-- Name: roles roles_codigo_cargo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_codigo_cargo_fkey FOREIGN KEY (codigo_cargo) REFERENCES public.cargos(codigo_cargo);


--
-- Name: roles roles_reporta_a_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_reporta_a_rol_fkey FOREIGN KEY (reporta_a_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: trabajador_roles trabajador_roles_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trabajador_roles
    ADD CONSTRAINT trabajador_roles_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: trabajador_roles trabajador_roles_codigo_trabajador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trabajador_roles
    ADD CONSTRAINT trabajador_roles_codigo_trabajador_fkey FOREIGN KEY (codigo_trabajador) REFERENCES public.trabajadores(codigo_trabajador);


--
-- PostgreSQL database dump complete
--

\unrestrict YPvIgdeQE1aHYytKcT4kcYn3oFmZzyGJ71DH3fwkefVPNc7hg1gfjkB7HLikXh1

