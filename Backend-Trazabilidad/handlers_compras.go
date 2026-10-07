package main

import (
	"net/http"
	"strconv"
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
	db := a.db
	codigo, _ := nextCode(db, "compras", "codigo_compra", "COM-")
	proveedores, _ := opts(db, "SELECT codigo_proveedor, razon_social_nombres FROM proveedores ORDER BY razon_social_nombres")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	R := map[string]any{"estado": "PENDIENTE", "moneda_codigo": "USD"}
	data := map[string]any{
		"Active": "/compras", "Nav": nav("/compras"),
		"Codigo": codigo, "Proveedores": proveedores, "Monedas": monedas,
		"Mode": "nuevo", "R": R,
	}
	a.render(w, r, "compra_form", data)
}

func (a *App) hCompraNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/compras", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo_compra")
	if codigo == "" {
		codigo, _ = nextCode(db, "compras", "codigo_compra", "COM-")
	}
	moneda := f.Get("moneda_codigo")
	var monedaVal any
	if moneda == "" {
		monedaVal = nil
	} else {
		monedaVal = moneda
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "PENDIENTE"
	}
	_, err := db.Exec(`INSERT INTO compras(codigo_compra,codigo_proveedor,fecha_compra,moneda_codigo,estado,observaciones)
		VALUES (?,?,?,?,?,?)`,
		codigo, f.Get("codigo_proveedor"), f.Get("fecha_compra"), monedaVal, estado, f.Get("observaciones"))
	if err != nil {
		redirectMsg(w, r, "/compras/nuevo", "Error al guardar compra: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/compras/"+codigo, "Compra creada correctamente", "success")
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
	proveedores, _ := opts(db, "SELECT codigo_proveedor, razon_social_nombres FROM proveedores ORDER BY razon_social_nombres")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	data := map[string]any{
		"Active": "/compras", "Nav": nav("/compras"),
		"Proveedores": proveedores, "Monedas": monedas, "Mode": "editar", "R": row,
	}
	a.render(w, r, "compra_form", data)
}

func (a *App) hCompraEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/compras", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	moneda := f.Get("moneda_codigo")
	var monedaVal any
	if moneda == "" {
		monedaVal = nil
	} else {
		monedaVal = moneda
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w,r,"/compras","No se pudo abrir la actualización","danger")
		return
	}
	defer tx.Rollback()
	var provider, currency string
	if err := tx.QueryRow(`SELECT codigo_proveedor,COALESCE(moneda_codigo,'') FROM compras WHERE codigo_compra=? FOR UPDATE`, id).Scan(&provider,&currency); err != nil {
		redirectMsg(w,r,"/compras","Compra no encontrada","danger")
		return
	}
	var locked int
	if err := tx.QueryRow(`SELECT COUNT(*) FROM compra_materias_detalle WHERE codigo_compra=?`, id).Scan(&locked); err != nil {
		redirectMsg(w, r, "/compras/"+id+"/editar", "No se pudo verificar el detalle de compra", "danger")
		return
	}
	if locked > 0 {
		if provider != f.Get("codigo_proveedor") || currency != moneda {
			redirectMsg(w,r,"/compras/"+id+"/editar","No cambies proveedor o moneda después de añadir hilos; registra una compra separada.","danger")
			return
		}
	}
	_, err = tx.Exec(`UPDATE compras SET codigo_proveedor=?, fecha_compra=?, moneda_codigo=?, estado=?, observaciones=?
		WHERE codigo_compra=?`,
		f.Get("codigo_proveedor"), f.Get("fecha_compra"), monedaVal, f.Get("estado"), f.Get("observaciones"), id)
	if err != nil {
		redirectMsg(w, r, "/compras/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w,r,"/compras/"+id+"/editar","No se pudo confirmar la actualización","danger")
		return
	}
	redirectMsg(w, r, "/compras/"+id, "Compra actualizada", "success")
}

func (a *App) hCompraDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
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
