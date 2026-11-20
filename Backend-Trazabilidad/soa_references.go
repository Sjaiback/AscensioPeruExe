package main

import (
	"context"
	"errors"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// Fixed, versioned DTO queries. Never accept SQL, tables or column names from
// a consumer. Each endpoint runs in its owner process, not in the ESB.
type soaReferenceContract struct{ Query, Key, Filter, Order string }

var soaReferenceContracts = map[string]soaReferenceContract{
	"inventario/referencias/ubicaciones":     {`SELECT codigo_ubicacion AS codigo,nombre FROM ubicaciones_inventario`, "codigo_ubicacion", "", "codigo_ubicacion"},
	"crm/referencias/clientes":               {`SELECT codigo_cliente AS codigo,nombre_cliente AS nombre,perfil_cliente FROM vw_clientes_identidad`, "codigo_cliente", "", "codigo_cliente"},
	"personal/referencias/trabajadores":      {`SELECT codigo_trabajador AS codigo,nombres||' '||apellidos AS nombre,estado_actual FROM trabajadores`, "codigo_trabajador", "", "codigo_trabajador"},
	"catalogo/referencias/productos":         {`SELECT codigo_producto AS codigo,nombre_comercial AS nombre,estado,unidad_inventario FROM productos`, "codigo_producto", "", "codigo_producto"},
	"catalogo/referencias/monedas":           {`SELECT codigo,nombre FROM monedas`, "codigo", "", "codigo"},
	"catalogo/referencias/unidades":          {`SELECT codigo,nombre FROM unidades_medida`, "codigo", "", "codigo"},
	"catalogo/referencias/paises":            {`SELECT codigo_iso2 AS codigo,nombre FROM paises`, "codigo_iso2", "", "codigo_iso2"},
	"catalogo/referencias/composicion":       {`SELECT pc.codigo_producto,pc.codigo_materia,pc.porcentaje,pc.es_principal,COALESCE(pc.gramos_por_prenda,0) AS gramos_por_prenda,COALESCE(pc.merma_gramos,0) AS merma_gramos,mp.nombre AS materia_nombre,mp.unidad_base FROM producto_composicion pc JOIN materias_primas mp ON mp.codigo_materia=pc.codigo_materia`, "pc.codigo_producto", "", "pc.codigo_producto,pc.porcentaje DESC,pc.codigo_materia"},
	"inventario/referencias/stock-productos": {`SELECT p.codigo_producto AS codigo,p.nombre_comercial,COALESCE(s.unidades_disponibles,0) AS unidades_disponibles,COALESCE(s.unidades_reservadas,0) AS unidades_reservadas FROM productos p LEFT JOIN stock_productos s ON s.codigo_producto=p.codigo_producto`, "p.codigo_producto", "codigo", "p.codigo_producto"},
	"inventario/referencias/stock-hilos":     {`SELECT mp.codigo_materia AS codigo,mp.nombre,COALESCE((SELECT SUM(e.stock_actual) FROM lotes l JOIN vw_existencias e ON e.codigo_lote=l.codigo_lote WHERE l.codigo_materia=mp.codigo_materia AND l.tipo_lote='MATERIA_PRIMA' AND l.unidad_codigo='KG' AND l.estado='DISPONIBLE' AND e.unidad='KG'),0)*1000 AS gramos_disponibles FROM materias_primas mp`, "mp.codigo_materia", "codigo", "mp.codigo_materia"},
	"inventario/referencias/reservas-pedido": {`SELECT ri.codigo_reserva,ri.item,ri.codigo_lote,ri.codigo_ubicacion,ri.cantidad,ri.estado,l.codigo_producto,COALESCE(u.nombre,'') AS ubicacion_nombre FROM reservas_inventario ri JOIN lotes l ON l.codigo_lote=ri.codigo_lote LEFT JOIN ubicaciones_inventario u ON u.codigo_ubicacion=ri.codigo_ubicacion`, "ri.codigo_pedido", "pedido", "ri.codigo_reserva,ri.item,ri.codigo_lote,ri.codigo_ubicacion"},
	"pagos/referencias/pagos-pedido":         {`SELECT ap.id_aplicacion,ap.codigo_pago,ap.monto_aplicado,ap.fecha,ap.conciliado_por,COALESCE(cp.serie,'') AS serie,COALESCE(cp.numero,'') AS numero,cp.tipo_documento,cp.estado AS comprobante_estado,cp.moneda_codigo,s.monto_total,s.saldo FROM aplicaciones_pago ap JOIN comprobantes_pago cp ON cp.codigo_pago=ap.codigo_pago JOIN vw_comprobantes_saldo s ON s.codigo_pago=ap.codigo_pago`, "ap.codigo_pedido", "pedido", "ap.fecha DESC,ap.id_aplicacion DESC"},
	"pedidos/referencias/historial-cliente":  {`SELECT p.codigo_pedido,p.fecha_hora_recepcion AS fecha_pedido,p.estado,COALESCE((SELECT ROUND(SUM(d.cantidad*d.precio_unitario),2) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido),0) AS total FROM pedidos p`, "p.codigo_cliente", "cliente", "p.fecha_hora_recepcion DESC,p.codigo_pedido"},
	"pedidos/referencias/pedido-detalle":     {`SELECT p.codigo_pedido,p.codigo_cliente,p.estado,d.item,d.codigo_producto,d.cantidad,d.unidad_codigo FROM pedidos p JOIN pedido_detalle d ON d.codigo_pedido=p.codigo_pedido`, "p.codigo_pedido", "pedido", "p.codigo_pedido,d.item"},
	"catalogo/referencias/codigos-cliente":   {`SELECT codigo_producto,codigo_cliente,codigo_externo_cliente FROM producto_codigos_cliente`, "codigo_cliente", "cliente", "codigo_producto,codigo_externo_cliente"},
}

// Explicit consumer grants, not a generic authenticated SQL gateway.
func soaReferenceAllowed(resource, caller string) bool {
	switch resource {
	case "inventario/referencias/ubicaciones":
		return caller == "compras"
	case "inventario/referencias/stock-productos", "inventario/referencias/stock-hilos":
		return caller == "orquestador"
	case "crm/referencias/clientes", "catalogo/referencias/productos", "catalogo/referencias/unidades", "catalogo/referencias/composicion", "inventario/referencias/reservas-pedido", "pagos/referencias/pagos-pedido":
		return caller == "pedidos" || (caller == "orquestador" && (resource == "catalogo/referencias/productos" || resource == "catalogo/referencias/composicion" || resource == "crm/referencias/clientes"))
	case "pedidos/referencias/pedido-detalle":
		return caller == "orquestador"
	case "personal/referencias/trabajadores", "catalogo/referencias/monedas", "catalogo/referencias/paises":
		return caller == "pedidos" || caller == "crm"
	case "pedidos/referencias/historial-cliente", "catalogo/referencias/codigos-cliente":
		return caller == "crm"
	default:
		return false
	}
}

func soaReferenceQuery(resource string, q url.Values) (string, []any, error) {
	c, ok := soaReferenceContracts[resource]
	if !ok {
		return "", nil, errors.New("contrato desconocido")
	}
	for key := range q {
		filter := c.Filter
		if filter == "" {
			filter = "codigo"
		}
		if key != filter && key != "limit" && key != "offset" {
			return "", nil, errors.New("parámetro no permitido")
		}
	}
	query := c.Query
	args := []any{}
	if c.Filter != "" {
		id := q.Get(c.Filter)
		if id == "" || len(id) > 128 {
			return "", nil, errors.New("identificador requerido")
		}
		query += " WHERE " + c.Key + "=?"
		args = append(args, id)
	} else {
		if id := q.Get("codigo"); id != "" {
			if len(id) > 128 {
				return "", nil, errors.New("identificador inválido")
			}
			query += " WHERE " + c.Key + "=?"
			args = append(args, id)
		}
	}
	return query + " ORDER BY " + c.Order, args, nil
}

func registerSOAReferenceEndpoints(mux *http.ServeMux, app *App, service string) {
	for resource := range soaReferenceContracts {
		resource := resource
		if service != "" && !strings.HasPrefix(resource, service+"/") {
			continue
		}
		mux.HandleFunc("GET /api/soa/v1/"+resource, func(w http.ResponseWriter, r *http.Request) {
			if !soaReferenceAllowed(resource, r.Header.Get("X-SOA-Caller")) {
				soaJSON(w, 403, map[string]string{"error": "reference_consumer_forbidden"})
				return
			}
			q := r.URL.Query()
			query, args, err := soaReferenceQuery(resource, q)
			if err != nil {
				soaJSON(w, 400, map[string]string{"error": "invalid_reference_filter"})
				return
			}
			limit, offset := 200, 0
			if raw := q.Get("limit"); raw != "" {
				limit, err = strconv.Atoi(raw)
				if err != nil {
					limit = 0
				}
			}
			if raw := q.Get("offset"); raw != "" {
				offset, err = strconv.Atoi(raw)
				if err != nil {
					offset = -1
				}
			}
			if limit < 1 || limit > 200 || offset < 0 || offset >= 100000 {
				soaJSON(w, 400, map[string]string{"error": "invalid_pagination"})
				return
			}
			ctx, cancel := context.WithTimeout(r.Context(), 4*time.Second)
			defer cancel()
			rows, err := soaRows(ctx, app, query+" LIMIT ? OFFSET ?", append(args, limit, offset)...)
			if err != nil {
				soaJSON(w, 503, map[string]string{"error": "reference_unavailable", "request_id": r.Header.Get("X-Request-ID")})
				return
			}
			soaJSON(w, 200, map[string]any{"data": rows, "limit": limit, "offset": offset})
		})
	}
}
