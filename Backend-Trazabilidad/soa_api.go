package main

import (
	"context"
	_ "embed"
	"net/http"
	"strconv"
	"time"
)

//go:embed contracts/soa-openapi.json
var soaOpenAPI []byte

// Read contracts expose bounded DTOs, not arbitrary SQL/table access.
var soaQueries = map[string]string{
	"crm/clientes":           `SELECT codigo_cliente,nombre_cliente,perfil_cliente FROM vw_clientes_identidad ORDER BY codigo_cliente LIMIT ? OFFSET ?`,
	"catalogo/productos":     `SELECT codigo_producto,nombre_comercial,familia_codigo AS categoria_codigo,estado,unidad_inventario,sku_interno FROM productos ORDER BY codigo_producto LIMIT ? OFFSET ?`,
	"inventario/existencias": `SELECT codigo_lote,codigo_ubicacion,stock_actual,unidad FROM vw_existencias ORDER BY codigo_lote,codigo_ubicacion LIMIT ? OFFSET ?`,
	"compras/compras":        `SELECT codigo_compra,codigo_proveedor,fecha_compra,moneda_codigo,estado FROM compras ORDER BY codigo_compra LIMIT ? OFFSET ?`,
	"pedidos/pedidos":        `SELECT codigo_pedido,codigo_cliente,fecha_hora_recepcion,moneda_codigo,estado FROM pedidos ORDER BY codigo_pedido LIMIT ? OFFSET ?`,
	"pagos/comprobantes":     `SELECT codigo_pago,tipo_documento,estado,monto_total,moneda_codigo FROM comprobantes_pago ORDER BY codigo_pago LIMIT ? OFFSET ?`,
	"personal/trabajadores":  `SELECT codigo_trabajador,nombres,apellidos,estado_actual FROM trabajadores ORDER BY codigo_trabajador LIMIT ? OFFSET ?`,
}

func soaRows(ctx context.Context, app *App, query string, args ...any) ([]map[string]any, error) {
	rows, err := app.db.DB.QueryContext(ctx, rebindSQL(query), args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	columns, err := rows.Columns()
	if err != nil {
		return nil, err
	}
	result := make([]map[string]any, 0)
	for rows.Next() {
		values := make([]any, len(columns))
		pointers := make([]any, len(columns))
		for i := range values {
			pointers[i] = &values[i]
		}
		if err = rows.Scan(pointers...); err != nil {
			return nil, err
		}
		row := map[string]any{}
		for i, name := range columns {
			if b, ok := values[i].([]byte); ok {
				row[name] = string(b)
			} else {
				row[name] = values[i]
			}
		}
		result = append(result, row)
	}
	return result, rows.Err()
}

func registerSOAEndpoints(mux *http.ServeMux, app *App, service string) {
	mux.HandleFunc("GET /internal/health", func(w http.ResponseWriter, r *http.Request) {
		ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
		defer cancel()
		if err := app.db.PingContext(ctx); err != nil {
			soaJSON(w, 503, map[string]string{"status": "database_unavailable", "service": service})
			return
		}
		soaJSON(w, 200, map[string]string{"status": "ok", "service": service})
	})
	for path, query := range soaQueries {
		path, query := path, query
		mux.HandleFunc("GET /api/soa/v1/"+path, func(w http.ResponseWriter, r *http.Request) {
			limit, offset := 100, 0
			var err error
			if raw := r.URL.Query().Get("limit"); raw != "" {
				limit, err = strconv.Atoi(raw)
				if err != nil {
					limit = 0
				}
			}
			if raw := r.URL.Query().Get("offset"); raw != "" {
				offset, err = strconv.Atoi(raw)
				if err != nil {
					offset = -1
				}
			}
			if limit < 1 || limit > 200 || offset < 0 || offset > 1000000 {
				soaJSON(w, 400, map[string]string{"error": "invalid_pagination"})
				return
			}
			ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
			defer cancel()
			rows, err := soaRows(ctx, app, query, limit, offset)
			if err != nil {
				soaJSON(w, 503, map[string]string{"error": "query_unavailable", "request_id": r.Header.Get("X-Request-ID")})
				return
			}
			soaJSON(w, 200, map[string]any{"data": rows, "limit": limit, "offset": offset})
		})
	}
	mux.HandleFunc("GET /api/soa/v1/inventario/trazabilidad/{id}", func(w http.ResponseWriter, r *http.Request) {
		ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
		defer cancel()
		id := r.PathValue("id")
		if len(id) > 128 {
			soaJSON(w, 400, map[string]string{"error": "invalid_id"})
			return
		}
		lot, err := soaRows(ctx, app, `SELECT codigo_lote,tipo_lote,codigo_producto,codigo_materia,cantidad_inicial,unidad_codigo,estado FROM lotes WHERE codigo_lote=?`, id)
		if err != nil {
			soaJSON(w, 503, map[string]string{"error": "query_unavailable"})
			return
		}
		if len(lot) == 0 {
			soaJSON(w, 404, map[string]string{"error": "lot_not_found"})
			return
		}
		data := map[string]any{"inventario": lot[0]}
		queries := map[string]string{
			"origenes":    `SELECT lote_destino,lote_origen,cantidad_usada,unidad_codigo FROM lote_relaciones WHERE lote_destino=? ORDER BY lote_origen`,
			"movimientos": `SELECT id_movimiento,fecha_hora,tipo_movimiento,sentido,cantidad,unidad_codigo,referencia FROM movimientos_inventario WHERE codigo_lote=? ORDER BY fecha_hora,id_movimiento LIMIT 200`,
			"existencias": `SELECT codigo_ubicacion,stock_actual,unidad FROM vw_existencias WHERE codigo_lote=? ORDER BY codigo_ubicacion`,
			"reservas":    `SELECT codigo_reserva,codigo_pedido,cantidad,estado FROM reservas_inventario WHERE codigo_lote=? ORDER BY codigo_reserva LIMIT 200`,
		}
		for name, query := range queries {
			rows, err := soaRows(ctx, app, query, id)
			if err != nil {
				soaJSON(w, 503, map[string]string{"error": "query_unavailable"})
				return
			}
			data[name] = rows
		}
		soaJSON(w, 200, map[string]any{"data": data, "history_limit": 200})
	})
}
