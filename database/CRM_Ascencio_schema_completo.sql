--
-- PostgreSQL database dump
--

\restrict 228eGPdxQ17tlebgD06U9DzaMjc9tOHYAAcY10k8eNlG332f9qfsydIvZg202KR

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

--
-- Name: erp_backup_20261007_022140; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA erp_backup_20261007_022140;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: abastecimientos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.abastecimientos (
    id_abastecimiento integer,
    fecha date,
    codigo_proveedor text,
    lote_origen text,
    cantidad double precision,
    unidad_codigo text,
    codigo_compra text,
    estado text
);


--
-- Name: aplicaciones_pago; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.aplicaciones_pago (
    id_aplicacion integer,
    codigo_pago text,
    codigo_pedido text,
    codigo_compra text,
    monto_aplicado double precision,
    fecha date,
    conciliado_por text
);


--
-- Name: areas; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.areas (
    codigo_area text,
    nombre text
);


--
-- Name: asistencias; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.asistencias (
    id_asistencia integer,
    codigo_trabajador text,
    fecha date,
    hora_entrada time without time zone,
    hora_salida time without time zone,
    estado text,
    observaciones text
);


--
-- Name: cargos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.cargos (
    codigo_cargo text,
    nombre text
);


--
-- Name: certificados; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.certificados (
    id_certificado integer,
    nombre text,
    tipo_documento text,
    organismo_emisor text,
    descripcion text
);


--
-- Name: cliente_contactos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.cliente_contactos (
    id_contacto integer,
    codigo_cliente text,
    nombre text,
    correo text,
    telefono text,
    es_principal integer
);


--
-- Name: cliente_direcciones; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.cliente_direcciones (
    id_direccion integer,
    codigo_cliente text,
    tipo_direccion text,
    direccion text,
    ciudad text,
    pais_codigo text,
    es_vigente integer
);


--
-- Name: cliente_fechas_importantes; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.cliente_fechas_importantes (
    id_fecha integer,
    codigo_cliente text,
    tipo_evento text,
    fecha date,
    descripcion text
);


--
-- Name: cliente_productos_interes; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.cliente_productos_interes (
    codigo_cliente text,
    codigo_producto text,
    observaciones text
);


--
-- Name: clientes; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.clientes (
    codigo_cliente text,
    razon_social text,
    nombre_comercial text,
    ruc_tax_id text,
    tipo_cliente text,
    estado text,
    mercado_pais_destino text,
    moneda_habitual text,
    condicion_pago text,
    incoterm_habitual text,
    canal_venta text,
    requisitos_particulares text,
    responsable_comercial_interno text,
    fecha_registro date,
    observaciones text,
    perfil_cliente text,
    nombres text,
    apellidos text,
    tipo_documento text,
    documento_numero text
);


--
-- Name: clientes_respaldo_perfiles_20261006; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.clientes_respaldo_perfiles_20261006 (
    codigo_cliente text,
    razon_social text,
    nombre_comercial text,
    ruc_tax_id text,
    tipo_cliente text,
    estado text,
    mercado_pais_destino text,
    moneda_habitual text,
    condicion_pago text,
    incoterm_habitual text,
    canal_venta text,
    requisitos_particulares text,
    responsable_comercial_interno text,
    fecha_registro date,
    observaciones text
);


--
-- Name: compras; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.compras (
    codigo_compra text,
    codigo_proveedor text,
    fecha_compra date,
    moneda_codigo text,
    estado text,
    observaciones text
);


--
-- Name: comprobantes_pago; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.comprobantes_pago (
    codigo_pago text,
    tipo_documento text,
    serie text,
    numero text,
    fecha_emision date,
    fecha_pago date,
    codigo_cliente text,
    codigo_proveedor text,
    rol_contraparte text,
    estado text,
    concepto text,
    base_imponible double precision,
    impuestos double precision,
    monto_total double precision,
    moneda_codigo text,
    tipo_cambio double precision,
    medio_pago text,
    cuenta_referencia_bancaria text,
    responsable_registro text,
    fecha_compra date
);


--
-- Name: despachos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.despachos (
    codigo_despacho text,
    codigo_pedido text,
    tipo_documento_comercial text,
    numero_documento_comercial text,
    guia_documento_despacho text,
    transportista_agente text,
    fecha_despacho timestamp without time zone,
    fecha_entrega timestamp without time zone,
    destino text,
    pais_destino text,
    conformidad_entrega text,
    responsable_cierre text
);


--
-- Name: documento_cambios; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.documento_cambios (
    id_cambio integer,
    codigo_formato text,
    version text,
    fecha date,
    descripcion_cambio text,
    responsable text,
    aprobo text
);


--
-- Name: documentos_maestros; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.documentos_maestros (
    codigo_formato text,
    nombre text,
    version_actual text,
    fecha_vigencia date,
    responsable text
);


--
-- Name: familias_producto; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.familias_producto (
    codigo text,
    nombre text
);


--
-- Name: incidencias_registro; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.incidencias_registro (
    id_incidencia integer,
    modulo text,
    codigo_registro text,
    fecha timestamp without time zone,
    descripcion text,
    accion_realizada text,
    responsable text,
    estado text
);


--
-- Name: inventario_saldos_iniciales; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.inventario_saldos_iniciales (
    codigo_lote text,
    codigo_ubicacion text,
    cantidad_inicial double precision,
    unidad_codigo text
);


--
-- Name: lote_proveedores; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.lote_proveedores (
    codigo_lote text,
    codigo_proveedor text
);


--
-- Name: lote_relaciones; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.lote_relaciones (
    lote_destino text,
    lote_origen text,
    cantidad_usada double precision,
    unidad_codigo text
);


--
-- Name: lotes; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.lotes (
    codigo_lote text,
    tipo_lote text,
    codigo_producto text,
    codigo_materia text,
    fecha_produccion_recepcion timestamp without time zone,
    cantidad_inicial double precision,
    unidad_codigo text,
    estado text
);


--
-- Name: materias_primas; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.materias_primas (
    codigo_materia text,
    nombre text,
    unidad_base text
);


--
-- Name: monedas; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.monedas (
    codigo text,
    nombre text
);


--
-- Name: movimientos_inventario; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.movimientos_inventario (
    id_movimiento integer,
    fecha_hora timestamp without time zone,
    tipo_movimiento text,
    sentido text,
    codigo_lote text,
    codigo_ubicacion text,
    cantidad double precision,
    unidad_codigo text,
    responsable text,
    referencia text
);


--
-- Name: paises; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.paises (
    codigo_iso2 text,
    nombre text
);


--
-- Name: pedido_detalle; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.pedido_detalle (
    codigo_pedido text,
    item integer,
    codigo_producto text,
    descripcion text,
    cantidad double precision,
    unidad_codigo text,
    precio_unitario double precision
);


--
-- Name: pedidos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.pedidos (
    codigo_pedido text,
    fecha_hora_recepcion timestamp without time zone,
    codigo_cliente text,
    canal_ingreso text,
    vendedor_responsable text,
    moneda_codigo text,
    condicion_pago text,
    incoterm text,
    fecha_entrega_prevista date,
    estado text
);


--
-- Name: permisos_laborales; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.permisos_laborales (
    id_permiso integer,
    codigo_trabajador text,
    tipo_permiso text,
    fecha_inicio timestamp without time zone,
    fecha_fin timestamp without time zone,
    motivo text,
    estado text,
    aprobado_por text
);


--
-- Name: producto_codigos_cliente; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.producto_codigos_cliente (
    codigo_producto text,
    codigo_cliente text,
    codigo_externo_cliente text
);


--
-- Name: producto_composicion; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.producto_composicion (
    codigo_producto text,
    codigo_materia text,
    porcentaje double precision,
    es_principal integer
);


--
-- Name: producto_documentos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.producto_documentos (
    id_documento integer,
    codigo_producto text,
    tipo_documento text,
    codigo_version text,
    ubicacion_referencia text,
    fecha_registro date,
    motivo_cambio text,
    observaciones text,
    responsable text
);


--
-- Name: producto_ficha_tecnica; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.producto_ficha_tecnica (
    codigo_producto text,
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


--
-- Name: producto_publicaciones; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.producto_publicaciones (
    codigo_producto text,
    slug_tienda text,
    precio numeric(10,2),
    estado text,
    mensaje text,
    publicado_el timestamp without time zone
);


--
-- Name: productos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.productos (
    codigo_producto text,
    nombre_comercial text,
    familia_codigo text,
    coleccion_temporada text,
    estado text,
    unidad_inventario text,
    sku_interno text,
    fecha_alta date,
    responsable_catalogo text
);


--
-- Name: proveedor_certificados; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.proveedor_certificados (
    id_proveedor_certificado integer,
    codigo_proveedor text,
    id_certificado integer,
    numero_certificado text,
    fecha_emision date,
    fecha_vencimiento date,
    ubicacion_documento text
);


--
-- Name: proveedor_contactos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.proveedor_contactos (
    id_contacto integer,
    codigo_proveedor text,
    nombre text,
    telefono text,
    correo text,
    es_principal integer
);


--
-- Name: proveedor_direcciones; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.proveedor_direcciones (
    id_direccion integer,
    codigo_proveedor text,
    direccion text,
    ciudad text,
    pais_codigo text,
    es_principal integer
);


--
-- Name: proveedor_productos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.proveedor_productos (
    codigo_proveedor text,
    codigo_producto text,
    observaciones text
);


--
-- Name: proveedores; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.proveedores (
    codigo_proveedor text,
    razon_social_nombres text,
    ruc_documento text,
    tipo_proveedor text,
    estado text,
    fecha_registro date,
    moneda_codigo text,
    condiciones_compra text,
    plazo_entrega_dias integer,
    forma_pago_pactada text,
    incoterm text,
    nivel_criticidad text,
    observaciones text
);


--
-- Name: reportes_incidentes; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.reportes_incidentes (
    id_incidente integer,
    codigo_incidente text,
    modulo text,
    tipo_incidente text,
    fecha_incidente timestamp without time zone,
    descripcion text,
    accion_realizada text,
    responsable text,
    estado text
);


--
-- Name: reservas_inventario; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.reservas_inventario (
    codigo_reserva text,
    codigo_pedido text,
    item integer,
    codigo_lote text,
    codigo_ubicacion text,
    cantidad double precision,
    estado text
);


--
-- Name: responsabilidades; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.responsabilidades (
    id_responsabilidad integer,
    descripcion text
);


--
-- Name: rol_documentos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.rol_documentos (
    codigo_rol text,
    codigo_tipo_documento text,
    accion text
);


--
-- Name: rol_reemplazos; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.rol_reemplazos (
    codigo_rol text,
    codigo_trabajador_reemplazo text,
    prioridad integer
);


--
-- Name: rol_responsabilidades; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.rol_responsabilidades (
    codigo_rol text,
    id_responsabilidad integer
);


--
-- Name: roles; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.roles (
    codigo_rol text,
    codigo_cargo text,
    codigo_area text,
    reporta_a_rol text,
    nivel integer,
    descripcion text
);


--
-- Name: tipos_documento_operativo; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.tipos_documento_operativo (
    codigo_tipo_documento text,
    nombre text
);


--
-- Name: trabajador_roles; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.trabajador_roles (
    codigo_trabajador text,
    codigo_rol text,
    fecha_desde date,
    fecha_hasta date,
    es_principal integer
);


--
-- Name: trabajadores; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.trabajadores (
    codigo_trabajador text,
    nombres text,
    apellidos text,
    tipo_vinculo text,
    fecha_ingreso date,
    estado_actual text,
    correo_canal_interno text
);


--
-- Name: ubicaciones_inventario; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.ubicaciones_inventario (
    codigo_ubicacion text,
    nombre text,
    descripcion text
);


--
-- Name: unidades_medida; Type: TABLE; Schema: erp_backup_20261007_022140; Owner: -
--

CREATE TABLE erp_backup_20261007_022140.unidades_medida (
    codigo text,
    nombre text
);


--
-- Name: abastecimientos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: abastecimientos_id_abastecimiento_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.abastecimientos_id_abastecimiento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: abastecimientos_id_abastecimiento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.abastecimientos_id_abastecimiento_seq OWNED BY public.abastecimientos.id_abastecimiento;


--
-- Name: aplicaciones_pago; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: aplicaciones_pago_id_aplicacion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.aplicaciones_pago_id_aplicacion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: aplicaciones_pago_id_aplicacion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.aplicaciones_pago_id_aplicacion_seq OWNED BY public.aplicaciones_pago.id_aplicacion;


--
-- Name: areas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.areas (
    codigo_area text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: asistencias; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: asistencias_id_asistencia_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.asistencias_id_asistencia_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: asistencias_id_asistencia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.asistencias_id_asistencia_seq OWNED BY public.asistencias.id_asistencia;


--
-- Name: cargos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cargos (
    codigo_cargo text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: certificados; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.certificados (
    id_certificado integer NOT NULL,
    nombre text NOT NULL,
    tipo_documento text DEFAULT 'CERTIFICADO'::text NOT NULL,
    organismo_emisor text,
    descripcion text,
    CONSTRAINT certificados_tipo_documento_check CHECK ((tipo_documento = ANY (ARRAY['CERTIFICADO'::text, 'HABILITANTE'::text, 'OTRO'::text])))
);


--
-- Name: certificados_id_certificado_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.certificados_id_certificado_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: certificados_id_certificado_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.certificados_id_certificado_seq OWNED BY public.certificados.id_certificado;


--
-- Name: cliente_contactos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: cliente_contactos_id_contacto_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cliente_contactos_id_contacto_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cliente_contactos_id_contacto_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cliente_contactos_id_contacto_seq OWNED BY public.cliente_contactos.id_contacto;


--
-- Name: cliente_direcciones; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: cliente_direcciones_id_direccion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cliente_direcciones_id_direccion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cliente_direcciones_id_direccion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cliente_direcciones_id_direccion_seq OWNED BY public.cliente_direcciones.id_direccion;


--
-- Name: cliente_fechas_importantes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cliente_fechas_importantes (
    id_fecha integer NOT NULL,
    codigo_cliente text NOT NULL,
    tipo_evento text NOT NULL,
    fecha date NOT NULL,
    descripcion text,
    CONSTRAINT cliente_fechas_importantes_tipo_evento_check CHECK ((tipo_evento = ANY (ARRAY['ANIVERSARIO'::text, 'CUMPLEANOS'::text, 'OTRO'::text])))
);


--
-- Name: cliente_fechas_importantes_id_fecha_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cliente_fechas_importantes_id_fecha_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cliente_fechas_importantes_id_fecha_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cliente_fechas_importantes_id_fecha_seq OWNED BY public.cliente_fechas_importantes.id_fecha;


--
-- Name: cliente_productos_interes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cliente_productos_interes (
    codigo_cliente text NOT NULL,
    codigo_producto text NOT NULL,
    observaciones text
);


--
-- Name: clientes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clientes (
    codigo_cliente text NOT NULL,
    razon_social text,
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
    perfil_cliente text NOT NULL,
    nombres text,
    apellidos text,
    tipo_documento text,
    documento_numero text,
    CONSTRAINT clientes_canal_venta_check CHECK ((canal_venta = ANY (ARRAY['DIRECTO'::text, 'BROKER'::text, 'FERIA'::text, 'DIGITAL'::text, 'OTRO'::text]))),
    CONSTRAINT clientes_estado_check CHECK ((estado = ANY (ARRAY['ACTIVO'::text, 'INACTIVO'::text, 'PROSPECTO'::text]))),
    CONSTRAINT clientes_identidad_check CHECK ((((perfil_cliente = 'B2C'::text) AND (NULLIF(TRIM(BOTH FROM nombres), ''::text) IS NOT NULL) AND (razon_social IS NULL) AND (ruc_tax_id IS NULL) AND (tipo_cliente = 'CONSUMIDOR'::text)) OR ((perfil_cliente = 'B2B'::text) AND (NULLIF(TRIM(BOTH FROM razon_social), ''::text) IS NOT NULL) AND (tipo_cliente <> 'CONSUMIDOR'::text)))),
    CONSTRAINT clientes_perfil_check CHECK ((perfil_cliente = ANY (ARRAY['B2C'::text, 'B2B'::text]))),
    CONSTRAINT clientes_tipo_cliente_check CHECK ((tipo_cliente = ANY (ARRAY['DISTRIBUIDOR'::text, 'BOUTIQUE'::text, 'BROKER'::text, 'EMPRESA'::text, 'CONSUMIDOR'::text, 'OTRO'::text])))
);


--
-- Name: clientes_respaldo_perfiles_20261006; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clientes_respaldo_perfiles_20261006 (
    codigo_cliente text,
    razon_social text,
    nombre_comercial text,
    ruc_tax_id text,
    tipo_cliente text,
    estado text,
    mercado_pais_destino text,
    moneda_habitual text,
    condicion_pago text,
    incoterm_habitual text,
    canal_venta text,
    requisitos_particulares text,
    responsable_comercial_interno text,
    fecha_registro date,
    observaciones text
);


--
-- Name: compra_articulos_detalle; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.compra_articulos_detalle (
    id bigint NOT NULL,
    codigo_compra text NOT NULL,
    categoria text NOT NULL,
    descripcion text NOT NULL,
    cantidad numeric(12,3) NOT NULL,
    unidad_codigo text NOT NULL,
    precio_unitario numeric(12,2) NOT NULL,
    CONSTRAINT compra_articulos_detalle_cantidad_check CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT compra_articulos_detalle_precio_unitario_check CHECK ((precio_unitario >= (0)::numeric))
);


--
-- Name: compra_articulos_detalle_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.compra_articulos_detalle_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: compra_articulos_detalle_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.compra_articulos_detalle_id_seq OWNED BY public.compra_articulos_detalle.id;


--
-- Name: compra_materias_detalle; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.compra_materias_detalle (
    id bigint NOT NULL,
    codigo_compra text NOT NULL,
    codigo_hilo text NOT NULL,
    cantidad_kg numeric(14,3) NOT NULL,
    precio_kg numeric(14,4),
    recibido_kg numeric(14,3) DEFAULT 0 NOT NULL,
    CONSTRAINT compra_materias_detalle_cantidad_kg_check CHECK ((cantidad_kg > (0)::numeric)),
    CONSTRAINT compra_materias_detalle_check CHECK (((recibido_kg >= (0)::numeric) AND (recibido_kg <= cantidad_kg))),
    CONSTRAINT compra_materias_detalle_precio_kg_check CHECK ((precio_kg >= (0)::numeric))
);


--
-- Name: compra_materias_detalle_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.compra_materias_detalle_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: compra_materias_detalle_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.compra_materias_detalle_id_seq OWNED BY public.compra_materias_detalle.id;


--
-- Name: compras; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.compras (
    codigo_compra text NOT NULL,
    codigo_proveedor text NOT NULL,
    fecha_compra date,
    moneda_codigo text,
    estado text,
    observaciones text
);


--
-- Name: comprobantes_pago; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: despachos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: documento_cambios; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: documento_cambios_id_cambio_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.documento_cambios_id_cambio_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: documento_cambios_id_cambio_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.documento_cambios_id_cambio_seq OWNED BY public.documento_cambios.id_cambio;


--
-- Name: documentos_maestros; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.documentos_maestros (
    codigo_formato text NOT NULL,
    nombre text NOT NULL,
    version_actual text NOT NULL,
    fecha_vigencia date,
    responsable text
);


--
-- Name: erp_datos_cargados; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_datos_cargados (
    version text NOT NULL,
    fecha timestamp without time zone DEFAULT now() NOT NULL
);


--
-- Name: familias_producto; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.familias_producto (
    codigo text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: hilo_lote_detalle; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.hilo_lote_detalle (
    codigo_lote text NOT NULL,
    color text,
    lote_proveedor text,
    compra_item bigint,
    precio_kg numeric(14,4),
    moneda text
);


--
-- Name: hilos_catalogo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.hilos_catalogo (
    codigo_hilo text NOT NULL,
    codigo_proveedor text NOT NULL,
    nombre text NOT NULL,
    composicion_original text NOT NULL,
    composicion text NOT NULL,
    fibras jsonb NOT NULL,
    medida_original text NOT NULL,
    medida text NOT NULL,
    fuente text NOT NULL,
    precio_catalogo_min_kg numeric(14,4),
    precio_catalogo_max_kg numeric(14,4),
    precio_catalogo_moneda text,
    precio_catalogo_actualizado date,
    precio_catalogo_fuente text
);


--
-- Name: incidencias_registro; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: incidencias_registro_id_incidencia_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.incidencias_registro_id_incidencia_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: incidencias_registro_id_incidencia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.incidencias_registro_id_incidencia_seq OWNED BY public.incidencias_registro.id_incidencia;


--
-- Name: inventario_saldos_iniciales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventario_saldos_iniciales (
    codigo_lote text NOT NULL,
    codigo_ubicacion text NOT NULL,
    cantidad_inicial double precision,
    unidad_codigo text NOT NULL,
    CONSTRAINT inventario_saldos_iniciales_cantidad_inicial_check CHECK ((cantidad_inicial >= (0)::double precision))
);


--
-- Name: lote_proveedores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lote_proveedores (
    codigo_lote text NOT NULL,
    codigo_proveedor text NOT NULL
);


--
-- Name: lote_relaciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lote_relaciones (
    lote_destino text NOT NULL,
    lote_origen text NOT NULL,
    cantidad_usada double precision,
    unidad_codigo text,
    CONSTRAINT lote_relaciones_check CHECK ((lote_destino <> lote_origen))
);


--
-- Name: lotes; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: materias_primas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.materias_primas (
    codigo_materia text NOT NULL,
    nombre text NOT NULL,
    unidad_base text
);


--
-- Name: monedas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.monedas (
    codigo text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: movimientos_inventario; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: movimientos_inventario_id_movimiento_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.movimientos_inventario_id_movimiento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: movimientos_inventario_id_movimiento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.movimientos_inventario_id_movimiento_seq OWNED BY public.movimientos_inventario.id_movimiento;


--
-- Name: paises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.paises (
    codigo_iso2 text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: pedido_detalle; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: pedidos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: permisos_laborales; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: permisos_laborales_id_permiso_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.permisos_laborales_id_permiso_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: permisos_laborales_id_permiso_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.permisos_laborales_id_permiso_seq OWNED BY public.permisos_laborales.id_permiso;


--
-- Name: producto_codigos_cliente; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.producto_codigos_cliente (
    codigo_producto text NOT NULL,
    codigo_cliente text NOT NULL,
    codigo_externo_cliente text NOT NULL
);


--
-- Name: producto_colecciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.producto_colecciones (
    nombre text NOT NULL
);


--
-- Name: producto_composicion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.producto_composicion (
    codigo_producto text NOT NULL,
    codigo_materia text NOT NULL,
    porcentaje double precision,
    es_principal integer DEFAULT 0,
    gramos_por_prenda numeric(12,3) DEFAULT 0 NOT NULL,
    merma_gramos numeric(12,3) DEFAULT 0 NOT NULL,
    CONSTRAINT producto_composicion_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1]))),
    CONSTRAINT producto_composicion_porcentaje_check CHECK (((porcentaje >= (0)::double precision) AND (porcentaje <= (100)::double precision)))
);


--
-- Name: producto_documentos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: producto_documentos_id_documento_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.producto_documentos_id_documento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: producto_documentos_id_documento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.producto_documentos_id_documento_seq OWNED BY public.producto_documentos.id_documento;


--
-- Name: producto_fibras_calculadas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.producto_fibras_calculadas (
    codigo_producto text NOT NULL,
    fibras jsonb NOT NULL,
    actualizado timestamp without time zone DEFAULT now() NOT NULL
);


--
-- Name: producto_ficha_tecnica; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: producto_publicaciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.producto_publicaciones (
    codigo_producto text NOT NULL,
    slug_tienda text NOT NULL,
    precio numeric(10,2) DEFAULT 0 NOT NULL,
    estado text DEFAULT 'publicado'::text NOT NULL,
    mensaje text,
    publicado_el timestamp without time zone DEFAULT now() NOT NULL
);


--
-- Name: producto_subcategorias; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.producto_subcategorias (
    codigo_subcategoria text NOT NULL,
    categoria_codigo text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: productos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: proveedor_certificados; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: proveedor_certificados_id_proveedor_certificado_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.proveedor_certificados_id_proveedor_certificado_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: proveedor_certificados_id_proveedor_certificado_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.proveedor_certificados_id_proveedor_certificado_seq OWNED BY public.proveedor_certificados.id_proveedor_certificado;


--
-- Name: proveedor_contactos; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: proveedor_contactos_id_contacto_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.proveedor_contactos_id_contacto_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: proveedor_contactos_id_contacto_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.proveedor_contactos_id_contacto_seq OWNED BY public.proveedor_contactos.id_contacto;


--
-- Name: proveedor_datos_fiscales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.proveedor_datos_fiscales (
    codigo_proveedor text NOT NULL,
    nombre_comercial text NOT NULL,
    tipo_contribuyente text,
    estado_contribuyente text,
    condicion_contribuyente text,
    fecha_inscripcion date,
    inicio_actividades date,
    actividad_principal text,
    comercio_exterior text,
    fuente text NOT NULL,
    principal_materia_prima boolean DEFAULT false NOT NULL
);


--
-- Name: proveedor_direcciones; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: proveedor_direcciones_id_direccion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.proveedor_direcciones_id_direccion_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: proveedor_direcciones_id_direccion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.proveedor_direcciones_id_direccion_seq OWNED BY public.proveedor_direcciones.id_direccion;


--
-- Name: proveedor_productos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.proveedor_productos (
    codigo_proveedor text NOT NULL,
    codigo_producto text NOT NULL,
    observaciones text
);


--
-- Name: proveedores; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: reportes_incidentes; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: reportes_incidentes_id_incidente_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.reportes_incidentes_id_incidente_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: reportes_incidentes_id_incidente_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.reportes_incidentes_id_incidente_seq OWNED BY public.reportes_incidentes.id_incidente;


--
-- Name: reservas_inventario; Type: TABLE; Schema: public; Owner: -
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


--
-- Name: responsabilidades; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.responsabilidades (
    id_responsabilidad integer NOT NULL,
    descripcion text NOT NULL
);


--
-- Name: responsabilidades_id_responsabilidad_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.responsabilidades_id_responsabilidad_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: responsabilidades_id_responsabilidad_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.responsabilidades_id_responsabilidad_seq OWNED BY public.responsabilidades.id_responsabilidad;


--
-- Name: rol_documentos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rol_documentos (
    codigo_rol text NOT NULL,
    codigo_tipo_documento text NOT NULL,
    accion text NOT NULL,
    CONSTRAINT rol_documentos_accion_check CHECK ((accion = ANY (ARRAY['GENERA'::text, 'VALIDA'::text])))
);


--
-- Name: rol_reemplazos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rol_reemplazos (
    codigo_rol text NOT NULL,
    codigo_trabajador_reemplazo text NOT NULL,
    prioridad integer DEFAULT 1
);


--
-- Name: rol_responsabilidades; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rol_responsabilidades (
    codigo_rol text NOT NULL,
    id_responsabilidad integer NOT NULL
);


--
-- Name: roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.roles (
    codigo_rol text NOT NULL,
    codigo_cargo text NOT NULL,
    codigo_area text NOT NULL,
    reporta_a_rol text,
    nivel integer,
    descripcion text
);


--
-- Name: soa_compra_recepciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.soa_compra_recepciones (
    command_id text NOT NULL,
    codigo_compra text NOT NULL,
    compra_item bigint NOT NULL,
    cantidad_kg numeric(14,3) NOT NULL,
    payload jsonb NOT NULL,
    estado text DEFAULT 'PENDIENTE'::text NOT NULL,
    intentos integer DEFAULT 0 NOT NULL,
    ultimo_error text DEFAULT ''::text NOT NULL,
    proximo_intento timestamp with time zone DEFAULT now() NOT NULL,
    creado timestamp with time zone DEFAULT now() NOT NULL,
    aplicado timestamp with time zone,
    CONSTRAINT soa_compra_recepciones_cantidad_kg_check CHECK ((cantidad_kg > (0)::numeric)),
    CONSTRAINT soa_compra_recepciones_estado_check CHECK ((estado = ANY (ARRAY['PENDIENTE'::text, 'APLICADA'::text, 'REVISION'::text])))
);


--
-- Name: soa_inventario_consumos_prenda; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.soa_inventario_consumos_prenda (
    command_id text NOT NULL,
    codigo_pedido text NOT NULL,
    item integer NOT NULL,
    codigo_producto text NOT NULL,
    cantidad numeric(12,3) NOT NULL,
    gramos_consumidos numeric(14,3) NOT NULL,
    creado timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT soa_inventario_consumos_prenda_cantidad_check CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT soa_inventario_consumos_prenda_gramos_consumidos_check CHECK ((gramos_consumidos > (0)::numeric))
);


--
-- Name: soa_inventario_recepciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.soa_inventario_recepciones (
    command_id text NOT NULL,
    payload_hash text NOT NULL,
    codigo_lote text NOT NULL,
    creado timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: stock_producto_movimientos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_producto_movimientos (
    id bigint NOT NULL,
    codigo_pedido text NOT NULL,
    item integer NOT NULL,
    codigo_producto text NOT NULL,
    tipo text NOT NULL,
    cantidad numeric(12,2) NOT NULL,
    creado_el timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT stock_producto_movimientos_cantidad_check CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT stock_producto_movimientos_tipo_check CHECK ((tipo = ANY (ARRAY['RESERVA'::text, 'LIBERACION'::text, 'DESPACHO'::text])))
);


--
-- Name: stock_producto_movimientos_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stock_producto_movimientos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stock_producto_movimientos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stock_producto_movimientos_id_seq OWNED BY public.stock_producto_movimientos.id;


--
-- Name: stock_productos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_productos (
    codigo_producto text NOT NULL,
    unidades_disponibles numeric(12,2) DEFAULT 0 NOT NULL,
    unidades_reservadas numeric(12,2) DEFAULT 0 NOT NULL,
    actualizado_el timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT stock_productos_unidades_disponibles_check CHECK ((unidades_disponibles >= (0)::numeric)),
    CONSTRAINT stock_productos_unidades_reservadas_check CHECK ((unidades_reservadas >= (0)::numeric))
);


--
-- Name: tipos_documento_operativo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tipos_documento_operativo (
    codigo_tipo_documento text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: trabajador_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trabajador_roles (
    codigo_trabajador text NOT NULL,
    codigo_rol text NOT NULL,
    fecha_desde date NOT NULL,
    fecha_hasta date,
    es_principal integer DEFAULT 0,
    CONSTRAINT trabajador_roles_es_principal_check CHECK ((es_principal = ANY (ARRAY[0, 1])))
);


--
-- Name: trabajadores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trabajadores (
    codigo_trabajador text NOT NULL,
    nombres text NOT NULL,
    apellidos text NOT NULL,
    tipo_vinculo text,
    fecha_ingreso date,
    estado_actual text NOT NULL,
    correo_canal_interno text,
    sueldo_mensual numeric(12,2),
    moneda_sueldo text DEFAULT 'PEN'::text NOT NULL,
    CONSTRAINT trabajadores_estado_actual_check CHECK ((estado_actual = ANY (ARRAY['TRABAJA'::text, 'NO_TRABAJA'::text]))),
    CONSTRAINT trabajadores_moneda_sueldo_check CHECK ((moneda_sueldo = ANY (ARRAY['PEN'::text, 'USD'::text]))),
    CONSTRAINT trabajadores_sueldo_mensual_check CHECK ((sueldo_mensual >= (0)::numeric))
);


--
-- Name: ubicaciones_inventario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ubicaciones_inventario (
    codigo_ubicacion text NOT NULL,
    nombre text NOT NULL,
    descripcion text
);


--
-- Name: unidades_medida; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.unidades_medida (
    codigo text NOT NULL,
    nombre text NOT NULL
);


--
-- Name: vw_clientes_identidad; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_clientes_identidad AS
 SELECT codigo_cliente,
    razon_social,
    nombre_comercial,
    ruc_tax_id,
    tipo_cliente,
    estado,
    mercado_pais_destino,
    moneda_habitual,
    condicion_pago,
    incoterm_habitual,
    canal_venta,
    requisitos_particulares,
    responsable_comercial_interno,
    fecha_registro,
    observaciones,
    perfil_cliente,
    nombres,
    apellidos,
    tipo_documento,
    documento_numero,
        CASE
            WHEN (perfil_cliente = 'B2C'::text) THEN TRIM(BOTH FROM ((COALESCE(nombres, ''::text) || ' '::text) || COALESCE(apellidos, ''::text)))
            ELSE razon_social
        END AS nombre_cliente
   FROM public.clientes c;


--
-- Name: vw_comprobantes_saldo; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_comprobantes_saldo AS
 SELECT c.codigo_pago,
    c.monto_total,
    COALESCE(sum(a.monto_aplicado), (0)::double precision) AS monto_aplicado,
    round(((c.monto_total - COALESCE(sum(a.monto_aplicado), (0)::double precision)))::numeric, 2) AS saldo
   FROM (public.comprobantes_pago c
     LEFT JOIN public.aplicaciones_pago a ON ((a.codigo_pago = c.codigo_pago)))
  GROUP BY c.codigo_pago, c.monto_total;


--
-- Name: vw_existencias; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_existencias AS
 WITH movimientos AS (
         SELECT movimientos_inventario.codigo_lote,
            movimientos_inventario.codigo_ubicacion,
            sum(
                CASE
                    WHEN (movimientos_inventario.sentido = 'ENTRADA'::text) THEN movimientos_inventario.cantidad
                    ELSE (0)::double precision
                END) AS entradas,
            sum(
                CASE
                    WHEN (movimientos_inventario.sentido = 'SALIDA'::text) THEN movimientos_inventario.cantidad
                    ELSE (0)::double precision
                END) AS salidas
           FROM public.movimientos_inventario
          GROUP BY movimientos_inventario.codigo_lote, movimientos_inventario.codigo_ubicacion
        )
 SELECT si.codigo_lote,
    l.codigo_producto,
    l.codigo_materia,
    si.codigo_ubicacion,
    si.cantidad_inicial AS stock_inicial,
    COALESCE(m.entradas, (0)::double precision) AS entradas,
    COALESCE(m.salidas, (0)::double precision) AS salidas,
    ((si.cantidad_inicial + COALESCE(m.entradas, (0)::double precision)) - COALESCE(m.salidas, (0)::double precision)) AS stock_actual,
    si.unidad_codigo AS unidad,
    l.estado
   FROM ((public.inventario_saldos_iniciales si
     JOIN public.lotes l ON ((l.codigo_lote = si.codigo_lote)))
     LEFT JOIN movimientos m ON (((m.codigo_lote = si.codigo_lote) AND (m.codigo_ubicacion = si.codigo_ubicacion))));


--
-- Name: vw_historial_cliente_pedidos; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_historial_cliente_pedidos AS
 SELECT p.codigo_cliente,
    p.codigo_pedido,
    (p.fecha_hora_recepcion)::date AS fecha_pedido,
    p.estado,
    COALESCE(sum((d.cantidad * d.precio_unitario)), (0)::double precision) AS total
   FROM (public.pedidos p
     LEFT JOIN public.pedido_detalle d ON ((d.codigo_pedido = p.codigo_pedido)))
  GROUP BY p.codigo_cliente, p.fecha_hora_recepcion, p.codigo_pedido, p.estado;


--
-- Name: vw_lote_destinos; Type: VIEW; Schema: public; Owner: -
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


--
-- Name: vw_lote_ubicaciones_actuales; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_lote_ubicaciones_actuales AS
 SELECT codigo_lote,
    codigo_ubicacion,
    stock_actual,
    unidad,
    estado
   FROM public.vw_existencias
  WHERE (stock_actual > (0)::double precision);


--
-- Name: vw_pedido_detalle; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_pedido_detalle AS
 SELECT d.codigo_pedido,
    d.item,
    d.codigo_producto,
    p.nombre_comercial AS producto,
    d.descripcion,
    d.cantidad,
    d.unidad_codigo,
    d.precio_unitario,
    round(((d.cantidad * d.precio_unitario))::numeric, 2) AS subtotal
   FROM (public.pedido_detalle d
     JOIN public.productos p ON ((p.codigo_producto = d.codigo_producto)));


--
-- Name: web_catalogo_snapshot; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.web_catalogo_snapshot (
    codigo_producto text NOT NULL,
    web_product_id bigint NOT NULL,
    slug text NOT NULL,
    nombre text NOT NULL,
    categoria text NOT NULL,
    imagen text NOT NULL,
    fibra text NOT NULL,
    precio numeric(12,2) NOT NULL,
    stock_disponible integer NOT NULL,
    activo boolean NOT NULL,
    sincronizado_el timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: web_integracion_estado; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.web_integracion_estado (
    id integer NOT NULL,
    ultimo_exito timestamp with time zone NOT NULL,
    CONSTRAINT web_integracion_estado_id_check CHECK ((id = 1))
);


--
-- Name: web_pedidos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.web_pedidos (
    codigo_pedido text NOT NULL,
    web_order_id bigint NOT NULL,
    estado_web text NOT NULL,
    ultimo_estado_erp text NOT NULL,
    comprador text NOT NULL,
    correo text NOT NULL,
    telefono text NOT NULL,
    documento text NOT NULL,
    pais text NOT NULL,
    region text NOT NULL,
    ciudad text NOT NULL,
    direccion text NOT NULL,
    agencia text NOT NULL,
    metodo_pago text NOT NULL,
    notas text DEFAULT ''::text NOT NULL,
    subtotal numeric(12,2) NOT NULL,
    envio numeric(12,2) NOT NULL,
    total numeric(12,2) NOT NULL,
    seguimiento text DEFAULT ''::text NOT NULL,
    sincronizado_el timestamp with time zone DEFAULT now() NOT NULL,
    seguimiento_solicitado text
);


--
-- Name: abastecimientos id_abastecimiento; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.abastecimientos ALTER COLUMN id_abastecimiento SET DEFAULT nextval('public.abastecimientos_id_abastecimiento_seq'::regclass);


--
-- Name: aplicaciones_pago id_aplicacion; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aplicaciones_pago ALTER COLUMN id_aplicacion SET DEFAULT nextval('public.aplicaciones_pago_id_aplicacion_seq'::regclass);


--
-- Name: asistencias id_asistencia; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencias ALTER COLUMN id_asistencia SET DEFAULT nextval('public.asistencias_id_asistencia_seq'::regclass);


--
-- Name: certificados id_certificado; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificados ALTER COLUMN id_certificado SET DEFAULT nextval('public.certificados_id_certificado_seq'::regclass);


--
-- Name: cliente_contactos id_contacto; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_contactos ALTER COLUMN id_contacto SET DEFAULT nextval('public.cliente_contactos_id_contacto_seq'::regclass);


--
-- Name: cliente_direcciones id_direccion; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_direcciones ALTER COLUMN id_direccion SET DEFAULT nextval('public.cliente_direcciones_id_direccion_seq'::regclass);


--
-- Name: cliente_fechas_importantes id_fecha; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_fechas_importantes ALTER COLUMN id_fecha SET DEFAULT nextval('public.cliente_fechas_importantes_id_fecha_seq'::regclass);


--
-- Name: compra_articulos_detalle id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_articulos_detalle ALTER COLUMN id SET DEFAULT nextval('public.compra_articulos_detalle_id_seq'::regclass);


--
-- Name: compra_materias_detalle id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_materias_detalle ALTER COLUMN id SET DEFAULT nextval('public.compra_materias_detalle_id_seq'::regclass);


--
-- Name: documento_cambios id_cambio; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documento_cambios ALTER COLUMN id_cambio SET DEFAULT nextval('public.documento_cambios_id_cambio_seq'::regclass);


--
-- Name: incidencias_registro id_incidencia; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencias_registro ALTER COLUMN id_incidencia SET DEFAULT nextval('public.incidencias_registro_id_incidencia_seq'::regclass);


--
-- Name: movimientos_inventario id_movimiento; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movimientos_inventario ALTER COLUMN id_movimiento SET DEFAULT nextval('public.movimientos_inventario_id_movimiento_seq'::regclass);


--
-- Name: permisos_laborales id_permiso; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos_laborales ALTER COLUMN id_permiso SET DEFAULT nextval('public.permisos_laborales_id_permiso_seq'::regclass);


--
-- Name: producto_documentos id_documento; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_documentos ALTER COLUMN id_documento SET DEFAULT nextval('public.producto_documentos_id_documento_seq'::regclass);


--
-- Name: proveedor_certificados id_proveedor_certificado; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_certificados ALTER COLUMN id_proveedor_certificado SET DEFAULT nextval('public.proveedor_certificados_id_proveedor_certificado_seq'::regclass);


--
-- Name: proveedor_contactos id_contacto; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_contactos ALTER COLUMN id_contacto SET DEFAULT nextval('public.proveedor_contactos_id_contacto_seq'::regclass);


--
-- Name: proveedor_direcciones id_direccion; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_direcciones ALTER COLUMN id_direccion SET DEFAULT nextval('public.proveedor_direcciones_id_direccion_seq'::regclass);


--
-- Name: reportes_incidentes id_incidente; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reportes_incidentes ALTER COLUMN id_incidente SET DEFAULT nextval('public.reportes_incidentes_id_incidente_seq'::regclass);


--
-- Name: responsabilidades id_responsabilidad; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.responsabilidades ALTER COLUMN id_responsabilidad SET DEFAULT nextval('public.responsabilidades_id_responsabilidad_seq'::regclass);


--
-- Name: stock_producto_movimientos id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_producto_movimientos ALTER COLUMN id SET DEFAULT nextval('public.stock_producto_movimientos_id_seq'::regclass);


--
-- Name: abastecimientos abastecimientos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_pkey PRIMARY KEY (id_abastecimiento);


--
-- Name: aplicaciones_pago aplicaciones_pago_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_pkey PRIMARY KEY (id_aplicacion);


--
-- Name: areas areas_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.areas
    ADD CONSTRAINT areas_nombre_key UNIQUE (nombre);


--
-- Name: areas areas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.areas
    ADD CONSTRAINT areas_pkey PRIMARY KEY (codigo_area);


--
-- Name: asistencias asistencias_codigo_trabajador_fecha_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencias
    ADD CONSTRAINT asistencias_codigo_trabajador_fecha_key UNIQUE (codigo_trabajador, fecha);


--
-- Name: asistencias asistencias_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencias
    ADD CONSTRAINT asistencias_pkey PRIMARY KEY (id_asistencia);


--
-- Name: cargos cargos_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cargos
    ADD CONSTRAINT cargos_nombre_key UNIQUE (nombre);


--
-- Name: cargos cargos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cargos
    ADD CONSTRAINT cargos_pkey PRIMARY KEY (codigo_cargo);


--
-- Name: certificados certificados_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificados
    ADD CONSTRAINT certificados_pkey PRIMARY KEY (id_certificado);


--
-- Name: cliente_contactos cliente_contactos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_contactos
    ADD CONSTRAINT cliente_contactos_pkey PRIMARY KEY (id_contacto);


--
-- Name: cliente_direcciones cliente_direcciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_direcciones
    ADD CONSTRAINT cliente_direcciones_pkey PRIMARY KEY (id_direccion);


--
-- Name: cliente_fechas_importantes cliente_fechas_importantes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_fechas_importantes
    ADD CONSTRAINT cliente_fechas_importantes_pkey PRIMARY KEY (id_fecha);


--
-- Name: cliente_productos_interes cliente_productos_interes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_productos_interes
    ADD CONSTRAINT cliente_productos_interes_pkey PRIMARY KEY (codigo_cliente, codigo_producto);


--
-- Name: clientes clientes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_pkey PRIMARY KEY (codigo_cliente);


--
-- Name: clientes clientes_ruc_tax_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_ruc_tax_id_key UNIQUE (ruc_tax_id);


--
-- Name: compra_articulos_detalle compra_articulos_detalle_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_articulos_detalle
    ADD CONSTRAINT compra_articulos_detalle_pkey PRIMARY KEY (id);


--
-- Name: compra_materias_detalle compra_materias_detalle_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_materias_detalle
    ADD CONSTRAINT compra_materias_detalle_pkey PRIMARY KEY (id);


--
-- Name: compras compras_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_pkey PRIMARY KEY (codigo_compra);


--
-- Name: comprobantes_pago comprobantes_pago_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_pkey PRIMARY KEY (codigo_pago);


--
-- Name: despachos despachos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_pkey PRIMARY KEY (codigo_despacho);


--
-- Name: documento_cambios documento_cambios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_pkey PRIMARY KEY (id_cambio);


--
-- Name: documentos_maestros documentos_maestros_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documentos_maestros
    ADD CONSTRAINT documentos_maestros_pkey PRIMARY KEY (codigo_formato);


--
-- Name: erp_datos_cargados erp_datos_cargados_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_datos_cargados
    ADD CONSTRAINT erp_datos_cargados_pkey PRIMARY KEY (version);


--
-- Name: familias_producto familias_producto_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.familias_producto
    ADD CONSTRAINT familias_producto_nombre_key UNIQUE (nombre);


--
-- Name: familias_producto familias_producto_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.familias_producto
    ADD CONSTRAINT familias_producto_pkey PRIMARY KEY (codigo);


--
-- Name: hilo_lote_detalle hilo_lote_detalle_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilo_lote_detalle
    ADD CONSTRAINT hilo_lote_detalle_pkey PRIMARY KEY (codigo_lote);


--
-- Name: hilos_catalogo hilos_catalogo_codigo_proveedor_nombre_medida_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilos_catalogo
    ADD CONSTRAINT hilos_catalogo_codigo_proveedor_nombre_medida_key UNIQUE (codigo_proveedor, nombre, medida);


--
-- Name: hilos_catalogo hilos_catalogo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilos_catalogo
    ADD CONSTRAINT hilos_catalogo_pkey PRIMARY KEY (codigo_hilo);


--
-- Name: incidencias_registro incidencias_registro_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencias_registro
    ADD CONSTRAINT incidencias_registro_pkey PRIMARY KEY (id_incidencia);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_pkey PRIMARY KEY (codigo_lote, codigo_ubicacion);


--
-- Name: lote_proveedores lote_proveedores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_proveedores
    ADD CONSTRAINT lote_proveedores_pkey PRIMARY KEY (codigo_lote, codigo_proveedor);


--
-- Name: lote_relaciones lote_relaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_pkey PRIMARY KEY (lote_destino, lote_origen);


--
-- Name: lotes lotes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_pkey PRIMARY KEY (codigo_lote);


--
-- Name: materias_primas materias_primas_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.materias_primas
    ADD CONSTRAINT materias_primas_nombre_key UNIQUE (nombre);


--
-- Name: materias_primas materias_primas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.materias_primas
    ADD CONSTRAINT materias_primas_pkey PRIMARY KEY (codigo_materia);


--
-- Name: monedas monedas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.monedas
    ADD CONSTRAINT monedas_pkey PRIMARY KEY (codigo);


--
-- Name: movimientos_inventario movimientos_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_pkey PRIMARY KEY (id_movimiento);


--
-- Name: paises paises_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paises
    ADD CONSTRAINT paises_nombre_key UNIQUE (nombre);


--
-- Name: paises paises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paises
    ADD CONSTRAINT paises_pkey PRIMARY KEY (codigo_iso2);


--
-- Name: pedido_detalle pedido_detalle_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_pkey PRIMARY KEY (codigo_pedido, item);


--
-- Name: pedidos pedidos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_pkey PRIMARY KEY (codigo_pedido);


--
-- Name: permisos_laborales permisos_laborales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos_laborales
    ADD CONSTRAINT permisos_laborales_pkey PRIMARY KEY (id_permiso);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_codigo_cliente_codigo_externo_clie_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_codigo_cliente_codigo_externo_clie_key UNIQUE (codigo_cliente, codigo_externo_cliente);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_pkey PRIMARY KEY (codigo_producto, codigo_cliente);


--
-- Name: producto_colecciones producto_colecciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_colecciones
    ADD CONSTRAINT producto_colecciones_pkey PRIMARY KEY (nombre);


--
-- Name: producto_composicion producto_composicion_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_composicion
    ADD CONSTRAINT producto_composicion_pkey PRIMARY KEY (codigo_producto, codigo_materia);


--
-- Name: producto_documentos producto_documentos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_documentos
    ADD CONSTRAINT producto_documentos_pkey PRIMARY KEY (id_documento);


--
-- Name: producto_fibras_calculadas producto_fibras_calculadas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_fibras_calculadas
    ADD CONSTRAINT producto_fibras_calculadas_pkey PRIMARY KEY (codigo_producto);


--
-- Name: producto_ficha_tecnica producto_ficha_tecnica_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_ficha_tecnica
    ADD CONSTRAINT producto_ficha_tecnica_pkey PRIMARY KEY (codigo_producto);


--
-- Name: producto_publicaciones producto_publicaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_publicaciones
    ADD CONSTRAINT producto_publicaciones_pkey PRIMARY KEY (codigo_producto);


--
-- Name: producto_publicaciones producto_publicaciones_slug_tienda_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_publicaciones
    ADD CONSTRAINT producto_publicaciones_slug_tienda_key UNIQUE (slug_tienda);


--
-- Name: producto_subcategorias producto_subcategorias_categoria_codigo_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_subcategorias
    ADD CONSTRAINT producto_subcategorias_categoria_codigo_nombre_key UNIQUE (categoria_codigo, nombre);


--
-- Name: producto_subcategorias producto_subcategorias_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_subcategorias
    ADD CONSTRAINT producto_subcategorias_pkey PRIMARY KEY (codigo_subcategoria);


--
-- Name: productos productos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_pkey PRIMARY KEY (codigo_producto);


--
-- Name: productos productos_sku_interno_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_sku_interno_key UNIQUE (sku_interno);


--
-- Name: proveedor_certificados proveedor_certificados_codigo_proveedor_id_certificado_nume_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_codigo_proveedor_id_certificado_nume_key UNIQUE (codigo_proveedor, id_certificado, numero_certificado);


--
-- Name: proveedor_certificados proveedor_certificados_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_pkey PRIMARY KEY (id_proveedor_certificado);


--
-- Name: proveedor_contactos proveedor_contactos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_contactos
    ADD CONSTRAINT proveedor_contactos_pkey PRIMARY KEY (id_contacto);


--
-- Name: proveedor_datos_fiscales proveedor_datos_fiscales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_datos_fiscales
    ADD CONSTRAINT proveedor_datos_fiscales_pkey PRIMARY KEY (codigo_proveedor);


--
-- Name: proveedor_direcciones proveedor_direcciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_direcciones
    ADD CONSTRAINT proveedor_direcciones_pkey PRIMARY KEY (id_direccion);


--
-- Name: proveedor_productos proveedor_productos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_productos
    ADD CONSTRAINT proveedor_productos_pkey PRIMARY KEY (codigo_proveedor, codigo_producto);


--
-- Name: proveedores proveedores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_pkey PRIMARY KEY (codigo_proveedor);


--
-- Name: proveedores proveedores_ruc_documento_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_ruc_documento_key UNIQUE (ruc_documento);


--
-- Name: reportes_incidentes reportes_incidentes_codigo_incidente_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reportes_incidentes
    ADD CONSTRAINT reportes_incidentes_codigo_incidente_key UNIQUE (codigo_incidente);


--
-- Name: reportes_incidentes reportes_incidentes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reportes_incidentes
    ADD CONSTRAINT reportes_incidentes_pkey PRIMARY KEY (id_incidente);


--
-- Name: reservas_inventario reservas_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_pkey PRIMARY KEY (codigo_reserva);


--
-- Name: responsabilidades responsabilidades_descripcion_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.responsabilidades
    ADD CONSTRAINT responsabilidades_descripcion_key UNIQUE (descripcion);


--
-- Name: responsabilidades responsabilidades_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.responsabilidades
    ADD CONSTRAINT responsabilidades_pkey PRIMARY KEY (id_responsabilidad);


--
-- Name: rol_documentos rol_documentos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_documentos
    ADD CONSTRAINT rol_documentos_pkey PRIMARY KEY (codigo_rol, codigo_tipo_documento, accion);


--
-- Name: rol_reemplazos rol_reemplazos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_reemplazos
    ADD CONSTRAINT rol_reemplazos_pkey PRIMARY KEY (codigo_rol, codigo_trabajador_reemplazo);


--
-- Name: rol_responsabilidades rol_responsabilidades_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_responsabilidades
    ADD CONSTRAINT rol_responsabilidades_pkey PRIMARY KEY (codigo_rol, id_responsabilidad);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (codigo_rol);


--
-- Name: soa_compra_recepciones soa_compra_recepciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.soa_compra_recepciones
    ADD CONSTRAINT soa_compra_recepciones_pkey PRIMARY KEY (command_id);


--
-- Name: soa_inventario_consumos_prenda soa_inventario_consumos_prenda_codigo_pedido_item_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.soa_inventario_consumos_prenda
    ADD CONSTRAINT soa_inventario_consumos_prenda_codigo_pedido_item_key UNIQUE (codigo_pedido, item);


--
-- Name: soa_inventario_consumos_prenda soa_inventario_consumos_prenda_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.soa_inventario_consumos_prenda
    ADD CONSTRAINT soa_inventario_consumos_prenda_pkey PRIMARY KEY (command_id);


--
-- Name: soa_inventario_recepciones soa_inventario_recepciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.soa_inventario_recepciones
    ADD CONSTRAINT soa_inventario_recepciones_pkey PRIMARY KEY (command_id);


--
-- Name: stock_producto_movimientos stock_producto_movimientos_codigo_pedido_item_tipo_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_producto_movimientos
    ADD CONSTRAINT stock_producto_movimientos_codigo_pedido_item_tipo_key UNIQUE (codigo_pedido, item, tipo);


--
-- Name: stock_producto_movimientos stock_producto_movimientos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_producto_movimientos
    ADD CONSTRAINT stock_producto_movimientos_pkey PRIMARY KEY (id);


--
-- Name: stock_productos stock_productos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_productos
    ADD CONSTRAINT stock_productos_pkey PRIMARY KEY (codigo_producto);


--
-- Name: tipos_documento_operativo tipos_documento_operativo_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipos_documento_operativo
    ADD CONSTRAINT tipos_documento_operativo_nombre_key UNIQUE (nombre);


--
-- Name: tipos_documento_operativo tipos_documento_operativo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tipos_documento_operativo
    ADD CONSTRAINT tipos_documento_operativo_pkey PRIMARY KEY (codigo_tipo_documento);


--
-- Name: trabajador_roles trabajador_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trabajador_roles
    ADD CONSTRAINT trabajador_roles_pkey PRIMARY KEY (codigo_trabajador, codigo_rol, fecha_desde);


--
-- Name: trabajadores trabajadores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trabajadores
    ADD CONSTRAINT trabajadores_pkey PRIMARY KEY (codigo_trabajador);


--
-- Name: ubicaciones_inventario ubicaciones_inventario_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ubicaciones_inventario
    ADD CONSTRAINT ubicaciones_inventario_nombre_key UNIQUE (nombre);


--
-- Name: ubicaciones_inventario ubicaciones_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ubicaciones_inventario
    ADD CONSTRAINT ubicaciones_inventario_pkey PRIMARY KEY (codigo_ubicacion);


--
-- Name: unidades_medida unidades_medida_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.unidades_medida
    ADD CONSTRAINT unidades_medida_pkey PRIMARY KEY (codigo);


--
-- Name: web_catalogo_snapshot web_catalogo_snapshot_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_catalogo_snapshot
    ADD CONSTRAINT web_catalogo_snapshot_pkey PRIMARY KEY (codigo_producto);


--
-- Name: web_catalogo_snapshot web_catalogo_snapshot_slug_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_catalogo_snapshot
    ADD CONSTRAINT web_catalogo_snapshot_slug_key UNIQUE (slug);


--
-- Name: web_catalogo_snapshot web_catalogo_snapshot_web_product_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_catalogo_snapshot
    ADD CONSTRAINT web_catalogo_snapshot_web_product_id_key UNIQUE (web_product_id);


--
-- Name: web_integracion_estado web_integracion_estado_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_integracion_estado
    ADD CONSTRAINT web_integracion_estado_pkey PRIMARY KEY (id);


--
-- Name: web_pedidos web_pedidos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_pedidos
    ADD CONSTRAINT web_pedidos_pkey PRIMARY KEY (codigo_pedido);


--
-- Name: web_pedidos web_pedidos_web_order_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_pedidos
    ADD CONSTRAINT web_pedidos_web_order_id_key UNIQUE (web_order_id);


--
-- Name: clientes_perfil_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX clientes_perfil_idx ON public.clientes USING btree (perfil_cliente);


--
-- Name: compra_articulos_compra_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX compra_articulos_compra_idx ON public.compra_articulos_detalle USING btree (codigo_compra);


--
-- Name: ix_compra_materias_compra; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_compra_materias_compra ON public.compra_materias_detalle USING btree (codigo_compra);


--
-- Name: ix_hilos_proveedor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_hilos_proveedor ON public.hilos_catalogo USING btree (codigo_proveedor);


--
-- Name: ix_soa_recepciones_item; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_soa_recepciones_item ON public.soa_compra_recepciones USING btree (compra_item, estado);


--
-- Name: ix_soa_recepciones_pendientes; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_soa_recepciones_pendientes ON public.soa_compra_recepciones USING btree (estado, proximo_intento);


--
-- Name: abastecimientos abastecimientos_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra);


--
-- Name: abastecimientos abastecimientos_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: abastecimientos abastecimientos_lote_origen_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_lote_origen_fkey FOREIGN KEY (lote_origen) REFERENCES public.lotes(codigo_lote);


--
-- Name: abastecimientos abastecimientos_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.abastecimientos
    ADD CONSTRAINT abastecimientos_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: aplicaciones_pago aplicaciones_pago_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra);


--
-- Name: aplicaciones_pago aplicaciones_pago_codigo_pago_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_codigo_pago_fkey FOREIGN KEY (codigo_pago) REFERENCES public.comprobantes_pago(codigo_pago);


--
-- Name: aplicaciones_pago aplicaciones_pago_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- Name: aplicaciones_pago aplicaciones_pago_conciliado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.aplicaciones_pago
    ADD CONSTRAINT aplicaciones_pago_conciliado_por_fkey FOREIGN KEY (conciliado_por) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: asistencias asistencias_codigo_trabajador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencias
    ADD CONSTRAINT asistencias_codigo_trabajador_fkey FOREIGN KEY (codigo_trabajador) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: cliente_contactos cliente_contactos_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_contactos
    ADD CONSTRAINT cliente_contactos_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_direcciones cliente_direcciones_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_direcciones
    ADD CONSTRAINT cliente_direcciones_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_direcciones cliente_direcciones_pais_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_direcciones
    ADD CONSTRAINT cliente_direcciones_pais_codigo_fkey FOREIGN KEY (pais_codigo) REFERENCES public.paises(codigo_iso2);


--
-- Name: cliente_fechas_importantes cliente_fechas_importantes_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_fechas_importantes
    ADD CONSTRAINT cliente_fechas_importantes_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_productos_interes cliente_productos_interes_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_productos_interes
    ADD CONSTRAINT cliente_productos_interes_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: cliente_productos_interes cliente_productos_interes_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente_productos_interes
    ADD CONSTRAINT cliente_productos_interes_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: clientes clientes_mercado_pais_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_mercado_pais_destino_fkey FOREIGN KEY (mercado_pais_destino) REFERENCES public.paises(codigo_iso2);


--
-- Name: clientes clientes_moneda_habitual_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_moneda_habitual_fkey FOREIGN KEY (moneda_habitual) REFERENCES public.monedas(codigo);


--
-- Name: clientes clientes_responsable_comercial_interno_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_responsable_comercial_interno_fkey FOREIGN KEY (responsable_comercial_interno) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: compra_articulos_detalle compra_articulos_detalle_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_articulos_detalle
    ADD CONSTRAINT compra_articulos_detalle_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra) ON DELETE CASCADE;


--
-- Name: compra_articulos_detalle compra_articulos_detalle_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_articulos_detalle
    ADD CONSTRAINT compra_articulos_detalle_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: compra_materias_detalle compra_materias_detalle_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_materias_detalle
    ADD CONSTRAINT compra_materias_detalle_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra) ON DELETE CASCADE;


--
-- Name: compra_materias_detalle compra_materias_detalle_codigo_hilo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra_materias_detalle
    ADD CONSTRAINT compra_materias_detalle_codigo_hilo_fkey FOREIGN KEY (codigo_hilo) REFERENCES public.hilos_catalogo(codigo_hilo);


--
-- Name: compras compras_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: compras compras_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: comprobantes_pago comprobantes_pago_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: comprobantes_pago comprobantes_pago_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: comprobantes_pago comprobantes_pago_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: comprobantes_pago comprobantes_pago_responsable_registro_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comprobantes_pago
    ADD CONSTRAINT comprobantes_pago_responsable_registro_fkey FOREIGN KEY (responsable_registro) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: despachos despachos_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- Name: despachos despachos_pais_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_pais_destino_fkey FOREIGN KEY (pais_destino) REFERENCES public.paises(codigo_iso2);


--
-- Name: despachos despachos_responsable_cierre_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.despachos
    ADD CONSTRAINT despachos_responsable_cierre_fkey FOREIGN KEY (responsable_cierre) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: documento_cambios documento_cambios_aprobo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_aprobo_fkey FOREIGN KEY (aprobo) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: documento_cambios documento_cambios_codigo_formato_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_codigo_formato_fkey FOREIGN KEY (codigo_formato) REFERENCES public.documentos_maestros(codigo_formato);


--
-- Name: documento_cambios documento_cambios_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documento_cambios
    ADD CONSTRAINT documento_cambios_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: documentos_maestros documentos_maestros_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.documentos_maestros
    ADD CONSTRAINT documentos_maestros_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: hilo_lote_detalle hilo_lote_detalle_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilo_lote_detalle
    ADD CONSTRAINT hilo_lote_detalle_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: hilo_lote_detalle hilo_lote_detalle_compra_item_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilo_lote_detalle
    ADD CONSTRAINT hilo_lote_detalle_compra_item_fkey FOREIGN KEY (compra_item) REFERENCES public.compra_materias_detalle(id);


--
-- Name: hilo_lote_detalle hilo_lote_detalle_moneda_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilo_lote_detalle
    ADD CONSTRAINT hilo_lote_detalle_moneda_fkey FOREIGN KEY (moneda) REFERENCES public.monedas(codigo);


--
-- Name: hilos_catalogo hilos_catalogo_codigo_hilo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilos_catalogo
    ADD CONSTRAINT hilos_catalogo_codigo_hilo_fkey FOREIGN KEY (codigo_hilo) REFERENCES public.materias_primas(codigo_materia);


--
-- Name: hilos_catalogo hilos_catalogo_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hilos_catalogo
    ADD CONSTRAINT hilos_catalogo_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: incidencias_registro incidencias_registro_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidencias_registro
    ADD CONSTRAINT incidencias_registro_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_codigo_ubicacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_codigo_ubicacion_fkey FOREIGN KEY (codigo_ubicacion) REFERENCES public.ubicaciones_inventario(codigo_ubicacion);


--
-- Name: inventario_saldos_iniciales inventario_saldos_iniciales_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventario_saldos_iniciales
    ADD CONSTRAINT inventario_saldos_iniciales_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: lote_proveedores lote_proveedores_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_proveedores
    ADD CONSTRAINT lote_proveedores_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: lote_proveedores lote_proveedores_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_proveedores
    ADD CONSTRAINT lote_proveedores_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: lote_relaciones lote_relaciones_lote_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_lote_destino_fkey FOREIGN KEY (lote_destino) REFERENCES public.lotes(codigo_lote);


--
-- Name: lote_relaciones lote_relaciones_lote_origen_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_lote_origen_fkey FOREIGN KEY (lote_origen) REFERENCES public.lotes(codigo_lote);


--
-- Name: lote_relaciones lote_relaciones_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote_relaciones
    ADD CONSTRAINT lote_relaciones_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: lotes lotes_codigo_materia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_codigo_materia_fkey FOREIGN KEY (codigo_materia) REFERENCES public.materias_primas(codigo_materia);


--
-- Name: lotes lotes_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: lotes lotes_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lotes
    ADD CONSTRAINT lotes_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: materias_primas materias_primas_unidad_base_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.materias_primas
    ADD CONSTRAINT materias_primas_unidad_base_fkey FOREIGN KEY (unidad_base) REFERENCES public.unidades_medida(codigo);


--
-- Name: movimientos_inventario movimientos_inventario_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: movimientos_inventario movimientos_inventario_codigo_ubicacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_codigo_ubicacion_fkey FOREIGN KEY (codigo_ubicacion) REFERENCES public.ubicaciones_inventario(codigo_ubicacion);


--
-- Name: movimientos_inventario movimientos_inventario_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: movimientos_inventario movimientos_inventario_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: pedido_detalle pedido_detalle_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- Name: pedido_detalle pedido_detalle_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: pedido_detalle pedido_detalle_unidad_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedido_detalle
    ADD CONSTRAINT pedido_detalle_unidad_codigo_fkey FOREIGN KEY (unidad_codigo) REFERENCES public.unidades_medida(codigo);


--
-- Name: pedidos pedidos_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: pedidos pedidos_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: pedidos pedidos_vendedor_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pedidos
    ADD CONSTRAINT pedidos_vendedor_responsable_fkey FOREIGN KEY (vendedor_responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: permisos_laborales permisos_laborales_aprobado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos_laborales
    ADD CONSTRAINT permisos_laborales_aprobado_por_fkey FOREIGN KEY (aprobado_por) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: permisos_laborales permisos_laborales_codigo_trabajador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos_laborales
    ADD CONSTRAINT permisos_laborales_codigo_trabajador_fkey FOREIGN KEY (codigo_trabajador) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_codigo_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_codigo_cliente_fkey FOREIGN KEY (codigo_cliente) REFERENCES public.clientes(codigo_cliente);


--
-- Name: producto_codigos_cliente producto_codigos_cliente_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_codigos_cliente
    ADD CONSTRAINT producto_codigos_cliente_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_composicion producto_composicion_codigo_materia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_composicion
    ADD CONSTRAINT producto_composicion_codigo_materia_fkey FOREIGN KEY (codigo_materia) REFERENCES public.materias_primas(codigo_materia);


--
-- Name: producto_composicion producto_composicion_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_composicion
    ADD CONSTRAINT producto_composicion_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_documentos producto_documentos_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_documentos
    ADD CONSTRAINT producto_documentos_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_documentos producto_documentos_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_documentos
    ADD CONSTRAINT producto_documentos_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: producto_fibras_calculadas producto_fibras_calculadas_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_fibras_calculadas
    ADD CONSTRAINT producto_fibras_calculadas_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto) ON DELETE CASCADE;


--
-- Name: producto_ficha_tecnica producto_ficha_tecnica_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_ficha_tecnica
    ADD CONSTRAINT producto_ficha_tecnica_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: producto_ficha_tecnica producto_ficha_tecnica_unidad_peso_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_ficha_tecnica
    ADD CONSTRAINT producto_ficha_tecnica_unidad_peso_fkey FOREIGN KEY (unidad_peso) REFERENCES public.unidades_medida(codigo);


--
-- Name: producto_subcategorias producto_subcategorias_categoria_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.producto_subcategorias
    ADD CONSTRAINT producto_subcategorias_categoria_codigo_fkey FOREIGN KEY (categoria_codigo) REFERENCES public.familias_producto(codigo);


--
-- Name: productos productos_familia_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_familia_codigo_fkey FOREIGN KEY (familia_codigo) REFERENCES public.familias_producto(codigo);


--
-- Name: productos productos_responsable_catalogo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_responsable_catalogo_fkey FOREIGN KEY (responsable_catalogo) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: productos productos_unidad_inventario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_unidad_inventario_fkey FOREIGN KEY (unidad_inventario) REFERENCES public.unidades_medida(codigo);


--
-- Name: proveedor_certificados proveedor_certificados_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_certificados proveedor_certificados_id_certificado_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_certificados
    ADD CONSTRAINT proveedor_certificados_id_certificado_fkey FOREIGN KEY (id_certificado) REFERENCES public.certificados(id_certificado);


--
-- Name: proveedor_contactos proveedor_contactos_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_contactos
    ADD CONSTRAINT proveedor_contactos_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_datos_fiscales proveedor_datos_fiscales_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_datos_fiscales
    ADD CONSTRAINT proveedor_datos_fiscales_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_direcciones proveedor_direcciones_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_direcciones
    ADD CONSTRAINT proveedor_direcciones_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedor_direcciones proveedor_direcciones_pais_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_direcciones
    ADD CONSTRAINT proveedor_direcciones_pais_codigo_fkey FOREIGN KEY (pais_codigo) REFERENCES public.paises(codigo_iso2);


--
-- Name: proveedor_productos proveedor_productos_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_productos
    ADD CONSTRAINT proveedor_productos_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: proveedor_productos proveedor_productos_codigo_proveedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedor_productos
    ADD CONSTRAINT proveedor_productos_codigo_proveedor_fkey FOREIGN KEY (codigo_proveedor) REFERENCES public.proveedores(codigo_proveedor);


--
-- Name: proveedores proveedores_moneda_codigo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_moneda_codigo_fkey FOREIGN KEY (moneda_codigo) REFERENCES public.monedas(codigo);


--
-- Name: reportes_incidentes reportes_incidentes_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reportes_incidentes
    ADD CONSTRAINT reportes_incidentes_responsable_fkey FOREIGN KEY (responsable) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: reservas_inventario reservas_inventario_codigo_lote_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_codigo_lote_fkey FOREIGN KEY (codigo_lote) REFERENCES public.lotes(codigo_lote);


--
-- Name: reservas_inventario reservas_inventario_codigo_pedido_item_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_codigo_pedido_item_fkey FOREIGN KEY (codigo_pedido, item) REFERENCES public.pedido_detalle(codigo_pedido, item);


--
-- Name: reservas_inventario reservas_inventario_codigo_ubicacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservas_inventario
    ADD CONSTRAINT reservas_inventario_codigo_ubicacion_fkey FOREIGN KEY (codigo_ubicacion) REFERENCES public.ubicaciones_inventario(codigo_ubicacion);


--
-- Name: rol_documentos rol_documentos_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_documentos
    ADD CONSTRAINT rol_documentos_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: rol_documentos rol_documentos_codigo_tipo_documento_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_documentos
    ADD CONSTRAINT rol_documentos_codigo_tipo_documento_fkey FOREIGN KEY (codigo_tipo_documento) REFERENCES public.tipos_documento_operativo(codigo_tipo_documento);


--
-- Name: rol_reemplazos rol_reemplazos_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_reemplazos
    ADD CONSTRAINT rol_reemplazos_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: rol_reemplazos rol_reemplazos_codigo_trabajador_reemplazo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_reemplazos
    ADD CONSTRAINT rol_reemplazos_codigo_trabajador_reemplazo_fkey FOREIGN KEY (codigo_trabajador_reemplazo) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: rol_responsabilidades rol_responsabilidades_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_responsabilidades
    ADD CONSTRAINT rol_responsabilidades_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: rol_responsabilidades rol_responsabilidades_id_responsabilidad_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_responsabilidades
    ADD CONSTRAINT rol_responsabilidades_id_responsabilidad_fkey FOREIGN KEY (id_responsabilidad) REFERENCES public.responsabilidades(id_responsabilidad);


--
-- Name: roles roles_codigo_area_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_codigo_area_fkey FOREIGN KEY (codigo_area) REFERENCES public.areas(codigo_area);


--
-- Name: roles roles_codigo_cargo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_codigo_cargo_fkey FOREIGN KEY (codigo_cargo) REFERENCES public.cargos(codigo_cargo);


--
-- Name: roles roles_reporta_a_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_reporta_a_rol_fkey FOREIGN KEY (reporta_a_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: soa_compra_recepciones soa_compra_recepciones_codigo_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.soa_compra_recepciones
    ADD CONSTRAINT soa_compra_recepciones_codigo_compra_fkey FOREIGN KEY (codigo_compra) REFERENCES public.compras(codigo_compra);


--
-- Name: soa_compra_recepciones soa_compra_recepciones_compra_item_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.soa_compra_recepciones
    ADD CONSTRAINT soa_compra_recepciones_compra_item_fkey FOREIGN KEY (compra_item) REFERENCES public.compra_materias_detalle(id);


--
-- Name: stock_producto_movimientos stock_producto_movimientos_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_producto_movimientos
    ADD CONSTRAINT stock_producto_movimientos_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: stock_productos stock_productos_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_productos
    ADD CONSTRAINT stock_productos_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: trabajador_roles trabajador_roles_codigo_rol_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trabajador_roles
    ADD CONSTRAINT trabajador_roles_codigo_rol_fkey FOREIGN KEY (codigo_rol) REFERENCES public.roles(codigo_rol);


--
-- Name: trabajador_roles trabajador_roles_codigo_trabajador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trabajador_roles
    ADD CONSTRAINT trabajador_roles_codigo_trabajador_fkey FOREIGN KEY (codigo_trabajador) REFERENCES public.trabajadores(codigo_trabajador);


--
-- Name: web_catalogo_snapshot web_catalogo_snapshot_codigo_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_catalogo_snapshot
    ADD CONSTRAINT web_catalogo_snapshot_codigo_producto_fkey FOREIGN KEY (codigo_producto) REFERENCES public.productos(codigo_producto);


--
-- Name: web_pedidos web_pedidos_codigo_pedido_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_pedidos
    ADD CONSTRAINT web_pedidos_codigo_pedido_fkey FOREIGN KEY (codigo_pedido) REFERENCES public.pedidos(codigo_pedido);


--
-- PostgreSQL database dump complete
--

\unrestrict 228eGPdxQ17tlebgD06U9DzaMjc9tOHYAAcY10k8eNlG332f9qfsydIvZg202KR

