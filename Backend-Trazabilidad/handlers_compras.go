package main

import (
	"net/http"
	"strconv"
	"strings"
)

func (a *App) hComprasList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT cm.codigo_compra, cm.fecha_compra, cm.estado, cm.observaciones,
		COALESCE(pv.razon_social_nombres,'') AS proveedor_nombre,
		COALESCE(m.nombre,'') AS moneda_nombre,
		(SELECT COUNT(*) FROM abastecimientos a WHERE a.codigo_compra=cm.codigo_compra) AS n_abastecimientos
		FROM compras cm
		LEFT JOIN proveedores pv ON pv.codigo_proveedor=cm.codigo_proveedor
		LEFT JOIN monedas m ON m.codigo=cm.moneda_codigo`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE cm.codigo_compra LIKE ? OR COALESCE(pv.razon_social_nombres,'') LIKE ? OR lower(cm.estado) LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, "%"+lowerStr(buscar)+"%")
	}
	sqlStr += ` ORDER BY cm.fecha_compra DESC, cm.codigo_compra DESC LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/compras", "Nav": nav("/compras"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "compras_list", data)
}

func (a *App) hCompraNuevoForm(w http.ResponseWriter, r *http.Request) {
	row := map[string]any{"estado": "PENDIENTE", "moneda_codigo": "USD"}
	if code := strings.TrimSpace(r.URL.Query().Get("proveedor")); code != "" {
		var exists bool
		if err := a.db.QueryRow(`SELECT EXISTS(SELECT 1 FROM proveedores WHERE codigo_proveedor=?)`, code).Scan(&exists); err == nil && exists {
			row["codigo_proveedor"] = code
		}
	}
	a.renderPurchaseItemsForm(w, r, "nuevo", row, nil, "")
}

func (a *App) hCompraNuevoSave(w http.ResponseWriter, r *http.Request) {
	a.savePurchaseItemsForm(w, r, true)
}

func (a *App) hCompraDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT cm.*, COALESCE(pv.razon_social_nombres,'') AS proveedor_nombre,
		COALESCE(m.nombre,'') AS moneda_nombre
		FROM compras cm
		LEFT JOIN proveedores pv ON pv.codigo_proveedor=cm.codigo_proveedor
		LEFT JOIN monedas m ON m.codigo=cm.moneda_codigo
		WHERE cm.codigo_compra=?`, id)
	if err != nil {
		redirectMsg(w, r, "/compras", "Compra no encontrada", "danger")
		return
	}
	abastecimientos, _ := qAll(db, `SELECT ab.id_abastecimiento, ab.fecha, ab.cantidad, ab.unidad_codigo, ab.estado,
		COALESCE(ab.lote_origen,'') AS lote_origen,
		COALESCE(pr.razon_social_nombres,'') AS proveedor_nombre,
		COALESCE(l.codigo_producto,'') AS codigo_producto,
		COALESCE(pt.nombre_comercial,'') AS producto_nombre,
		COALESCE(mp.nombre,'') AS materia_nombre
		FROM abastecimientos ab
		LEFT JOIN lotes l ON l.codigo_lote=ab.lote_origen
		LEFT JOIN productos pt ON pt.codigo_producto=l.codigo_producto
		LEFT JOIN materias_primas mp ON mp.codigo_materia=l.codigo_materia
		LEFT JOIN proveedores pr ON pr.codigo_proveedor=ab.codigo_proveedor
		WHERE ab.codigo_compra=? ORDER BY ab.fecha DESC, ab.id_abastecimiento DESC`, id)
	pagos, _ := qAll(db, `SELECT ap.id_aplicacion, ap.codigo_pago, ap.monto_aplicado, ap.fecha,
		COALESCE(t.nombres||' '||t.apellidos,'') AS conciliado_nombre,
		COALESCE(cp.serie,'') AS serie, COALESCE(cp.numero,'') AS numero, cp.tipo_documento,
		cp.estado AS comprobante_estado, cp.concepto
		FROM aplicaciones_pago ap
		JOIN comprobantes_pago cp ON cp.codigo_pago=ap.codigo_pago
		LEFT JOIN trabajadores t ON t.codigo_trabajador=ap.conciliado_por
		WHERE ap.codigo_compra=? ORDER BY ap.fecha DESC, ap.id_aplicacion DESC`, id)

	data := map[string]any{
		"Active": "/compras", "Nav": nav("/compras"), "R": row,
		"Abastecimientos": abastecimientos, "Pagos": pagos,
	}
	data["Articulos"], _ = qAll(db, `SELECT categoria,descripcion,cantidad,unidad_codigo,precio_unitario,cantidad*precio_unitario AS subtotal FROM compra_articulos_detalle WHERE codigo_compra=? ORDER BY id`, id)
	data["Hilos"], _, _ = a.compraMaterials(id)
	if a.soa != nil {
		receipts, err := a.purchaseReceiptStatus(id)
		if err != nil {
			http.Error(w, "No se pudo comprobar la sincronización de recepciones", 503)
			return
		}
		data["RecepcionesSOA"] = receipts
	}
	data["Resumen"], _ = qOne(db, `SELECT COALESCE(SUM(subtotal),0) AS total,COUNT(*) FILTER(WHERE subtotal IS NULL) AS sin_precio FROM (SELECT cantidad*precio_unitario AS subtotal FROM compra_articulos_detalle WHERE codigo_compra=? UNION ALL SELECT cantidad_kg*precio_kg FROM compra_materias_detalle WHERE codigo_compra=?) items`, id, id)
	a.render(w, r, "compra_detail", data)
}

func (a *App) hCompraEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM compras WHERE codigo_compra=?", id)
	if err != nil {
		redirectMsg(w, r, "/compras", "Compra no encontrada", "danger")
		return
	}
	if selected := strings.TrimSpace(r.URL.Query().Get("proveedor")); selected != "" {
		var exists bool
		if e := db.QueryRow(`SELECT EXISTS(SELECT 1 FROM proveedores WHERE codigo_proveedor=?)`, selected).Scan(&exists); e == nil && exists {
			row["codigo_proveedor"] = selected
		}
	}
	items, err := qAll(db, "SELECT categoria,descripcion,cantidad,unidad_codigo,precio_unitario FROM compra_articulos_detalle WHERE codigo_compra=? ORDER BY id", id)
	if err != nil {
		http.Error(w, "No se pudieron cargar los artículos", 500)
		return
	}
	lines := []purchaseItem{}
	for _, item := range items {
		lines = append(lines, purchaseItem{Categoria: strVal(item["categoria"]), Descripcion: strVal(item["descripcion"]), Cantidad: strVal(item["cantidad"]), Unidad: strVal(item["unidad_codigo"]), Precio: strVal(item["precio_unitario"])})
	}
	a.renderPurchaseItemsForm(w, r, "editar", row, lines, "")
}

func (a *App) hCompraEditSave(w http.ResponseWriter, r *http.Request) {
	a.savePurchaseItemsForm(w, r, false)
}

func (a *App) hCompraDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if a.soa != nil {
		var receipts bool
		if err := db.QueryRow(`SELECT EXISTS(SELECT 1 FROM soa_compra_recepciones WHERE codigo_compra=?)`, id).Scan(&receipts); err != nil {
			http.Error(w, "No se pudo comprobar la sincronización", 503)
			return
		}
		if receipts {
			redirectMsg(w, r, "/compras/"+id, "No se elimina una compra con recepciones pendientes o confirmadas.", "warning")
			return
		}
	}
	var nAbast, nApl int
	_ = db.QueryRow(`SELECT COUNT(*) FROM abastecimientos WHERE codigo_compra=?`, id).Scan(&nAbast)
	_ = db.QueryRow(`SELECT COUNT(*) FROM aplicaciones_pago WHERE codigo_compra=?`, id).Scan(&nApl)
	if nAbast > 0 || nApl > 0 {
		msg := "No se puede eliminar: tiene "
		parts := []string{}
		if nAbast > 0 {
			parts = append(parts, itoa(nAbast)+" abastecimiento(s)")
		}
		if nApl > 0 {
			parts = append(parts, itoa(nApl)+" pago(s) aplicado(s)")
		}
		for i, p := range parts {
			if i > 0 {
				msg += ", "
			}
			msg += p
		}
		redirectMsg(w, r, "/compras", msg, "danger")
		return
	}
	_, err := db.Exec(`DELETE FROM compras WHERE codigo_compra=?`, id)
	if err != nil {
		redirectMsg(w, r, "/compras", "No se pudo eliminar la compra: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/compras", "Compra eliminada", "success")
}

// parseFloatOpt parses an optional float string, returning nil if empty/invalid.
func parseFloatOpt(s string) any {
	if s == "" {
		return nil
	}
	v, err := strconv.ParseFloat(s, 64)
	if err != nil {
		return nil
	}
	return v
}
