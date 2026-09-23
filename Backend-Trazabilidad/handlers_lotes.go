package main

import (
	"net/http"
	"strconv"
)

func (a *App) hLotesList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT l.codigo_lote, l.tipo_lote, l.codigo_producto, l.codigo_materia,
		l.fecha_produccion_recepcion, l.cantidad_inicial, l.unidad_codigo, l.estado,
		COALESCE(p.nombre_comercial,'') AS producto_nombre,
		COALESCE(m.nombre,'') AS materia_nombre,
		COALESCE(u.nombre,'') AS unidad_nombre,
		COALESCE((SELECT SUM(es.stock_actual) FROM vw_existencias es WHERE es.codigo_lote=l.codigo_lote), 0) AS saldo_actual
		FROM lotes l
		LEFT JOIN productos p ON p.codigo_producto=l.codigo_producto
		LEFT JOIN materias_primas m ON m.codigo_materia=l.codigo_materia
		LEFT JOIN unidades_medida u ON u.codigo=l.unidad_codigo`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE l.codigo_lote LIKE ? OR p.nombre_comercial LIKE ? OR m.nombre LIKE ? OR l.estado LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b, "%"+buscar+"%")
	}
	sqlStr += ` ORDER BY l.fecha_produccion_recepcion DESC LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/lotes", "Nav": nav("/lotes"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "lotes_list", data)
}

func (a *App) hLoteNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextCode(db, "lotes", "codigo_lote", "LOT-")
	productos, _ := opts(db, "SELECT codigo_producto, nombre_comercial FROM productos ORDER BY nombre_comercial")
	materias, _ := opts(db, "SELECT codigo_materia, nombre FROM materias_primas ORDER BY nombre")
	unidades, _ := opts(db, "SELECT codigo, nombre FROM unidades_medida ORDER BY nombre")
	now := "2026-01-01 00:00:00"

	data := map[string]any{
		"Active": "/lotes", "Nav": nav("/lotes"),
		"Codigo": codigo, "Productos": productos, "Materias": materias,
		"Unidades": unidades, "Now": now,
		"Mode": "nuevo", "L": map[string]any{},
	}
	a.render(w, r, "lote_form", data)
}

func (a *App) hLoteNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/lotes", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo")
	if codigo == "" {
		codigo, _ = nextCode(db, "lotes", "codigo_lote", "LOT-")
	}
	tipoLote := f.Get("tipo_lote")
	if tipoLote == "" {
		tipoLote = "PRODUCTO_TERMINADO"
	}
	fecha := f.Get("fecha_produccion_recepcion")
	if fecha == "" {
		fecha = "2026-01-01 00:00:00"
	}
	cantidadStr := f.Get("cantidad_inicial")
	cantidad, err := strconv.ParseFloat(cantidadStr, 64)
	if err != nil || cantidad <= 0 {
		redirectMsg(w, r, "/lotes/nuevo", "Cantidad inválida", "danger")
		return
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "DISPONIBLE"
	}

	var codigoProducto, codigoMateria any
	if tipoLote == "PRODUCTO_TERMINADO" {
		codigoProducto = f.Get("codigo_producto")
		codigoMateria = nil
	} else {
		codigoProducto = nil
		codigoMateria = f.Get("codigo_materia")
	}

	_, err = db.Exec(`INSERT INTO lotes(codigo_lote,tipo_lote,codigo_producto,codigo_materia,fecha_produccion_recepcion,cantidad_inicial,unidad_codigo,estado)
		VALUES (?,?,?,?,?,?,?,?)`,
		codigo, tipoLote, codigoProducto, codigoMateria, fecha, cantidad, f.Get("unidad_codigo"), estado)
	if err != nil {
		redirectMsg(w, r, "/lotes/nuevo", "Error al guardar lote: "+err.Error(), "danger")
		return
	}
	// Proveedores del lote
	for _, prov := range f["proveedores"] {
		if prov == "" {
			continue
		}
		_, _ = db.Exec(`INSERT OR IGNORE INTO lote_proveedores(codigo_lote,codigo_proveedor) VALUES (?,?)`, codigo, prov)
	}

	redirectMsg(w, r, "/lotes/"+codigo, "Lote creado correctamente", "success")
}

func (a *App) hLoteDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT l.*,
		COALESCE(p.nombre_comercial,'') AS producto_nombre,
		COALESCE(m.nombre,'') AS materia_nombre,
		COALESCE(u.nombre,'') AS unidad_nombre,
		COALESCE((SELECT SUM(es.stock_actual) FROM vw_existencias es WHERE es.codigo_lote=l.codigo_lote), 0) AS saldo_actual
		FROM lotes l
		LEFT JOIN productos p ON p.codigo_producto=l.codigo_producto
		LEFT JOIN materias_primas m ON m.codigo_materia=l.codigo_materia
		LEFT JOIN unidades_medida u ON u.codigo=l.unidad_codigo
		WHERE l.codigo_lote=?`, id)
	if err != nil {
		redirectMsg(w, r, "/lotes", "Lote no encontrado", "danger")
		return
	}
	proveedores, _ := qAll(db, `SELECT lp.codigo_proveedor, pr.razon_social_nombres
		FROM lote_proveedores lp
		LEFT JOIN proveedores pr ON pr.codigo_proveedor=lp.codigo_proveedor
		WHERE lp.codigo_lote=?`, id)
	ubicaciones, _ := qAll(db, `SELECT es.codigo_ubicacion, ui.nombre AS ubicacion_nombre, es.stock_actual AS cantidad, es.unidad
		FROM vw_existencias es
		LEFT JOIN ubicaciones_inventario ui ON ui.codigo_ubicacion=es.codigo_ubicacion
		WHERE es.codigo_lote=? AND es.stock_actual > 0`, id)
	movimientos, _ := qAll(db, `SELECT mv.id_movimiento, mv.fecha_hora, mv.tipo_movimiento, mv.sentido,
		mv.codigo_ubicacion, mv.cantidad, mv.unidad_codigo, mv.referencia,
		COALESCE(ui.nombre,'') AS ubicacion_nombre
		FROM movimientos_inventario mv
		LEFT JOIN ubicaciones_inventario ui ON ui.codigo_ubicacion=mv.codigo_ubicacion
		WHERE mv.codigo_lote=? ORDER BY mv.fecha_hora DESC LIMIT 30`, id)
	origenes, _ := qAll(db, `SELECT lr.lote_destino, lr.lote_origen, lr.cantidad_usada, lr.unidad_codigo,
		COALESCE(l2.codigo_producto,'') AS origen_producto,
		COALESCE(l2.codigo_materia,'') AS origen_materia
		FROM lote_relaciones lr
		LEFT JOIN lotes l2 ON l2.codigo_lote=lr.lote_origen
		WHERE lr.lote_destino=?`, id)
	destinos, _ := qAll(db, `SELECT lr.lote_destino, lr.lote_origen, lr.cantidad_usada, lr.unidad_codigo,
		COALESCE(p.nombre_comercial,'') AS destino_producto
		FROM lote_relaciones lr
		LEFT JOIN lotes l2 ON l2.codigo_lote=lr.lote_destino
		LEFT JOIN productos p ON p.codigo_producto=l2.codigo_producto
		WHERE lr.lote_origen=?`, id)

	data := map[string]any{
		"Active": "/lotes", "Nav": nav("/lotes"), "L": row,
		"Proveedores": proveedores, "Ubicaciones": ubicaciones,
		"Movimientos": movimientos, "Origenes": origenes, "Destinos": destinos,
	}
	a.render(w, r, "lote_detail", data)
}

func (a *App) hLoteEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM lotes WHERE codigo_lote=?", id)
	if err != nil {
		redirectMsg(w, r, "/lotes", "Lote no encontrado", "danger")
		return
	}
	productos, _ := opts(db, "SELECT codigo_producto, nombre_comercial FROM productos ORDER BY nombre_comercial")
	materias, _ := opts(db, "SELECT codigo_materia, nombre FROM materias_primas ORDER BY nombre")
	unidades, _ := opts(db, "SELECT codigo, nombre FROM unidades_medida ORDER BY nombre")
	proveedores, _ := opts(db, "SELECT codigo_proveedor, razon_social_nombres FROM proveedores ORDER BY razon_social_nombres")

	provSel := map[string]bool{}
	if pp, e := qAll(db, "SELECT codigo_proveedor FROM lote_proveedores WHERE codigo_lote=?", id); e == nil {
		for _, p := range pp {
			provSel[strVal(p["codigo_proveedor"])] = true
		}
	}

	data := map[string]any{
		"Active": "/lotes", "Nav": nav("/lotes"), "L": row,
		"Productos": productos, "Materias": materias, "Unidades": unidades,
		"ProveedoresOpc": proveedores, "ProvSel": provSel, "Mode": "editar",
	}
	a.render(w, r, "lote_form", data)
}

func (a *App) hLoteEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/lotes", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	tipoLote := f.Get("tipo_lote")
	if tipoLote == "" {
		tipoLote = "PRODUCTO_TERMINADO"
	}
	var codigoProducto, codigoMateria any
	if tipoLote == "PRODUCTO_TERMINADO" {
		codigoProducto = f.Get("codigo_producto")
		codigoMateria = nil
	} else {
		codigoProducto = nil
		codigoMateria = f.Get("codigo_materia")
	}

	_, err := db.Exec(`UPDATE lotes SET tipo_lote=?, codigo_producto=?, codigo_materia=?, fecha_produccion_recepcion=?, cantidad_inicial=?, unidad_codigo=?, estado=? WHERE codigo_lote=?`,
		tipoLote, codigoProducto, codigoMateria, f.Get("fecha_produccion_recepcion"),
		f.Get("cantidad_inicial"), f.Get("unidad_codigo"), f.Get("estado"), id)
	if err != nil {
		redirectMsg(w, r, "/lotes/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}

	// Reemplazar proveedores
	db.Exec(`DELETE FROM lote_proveedores WHERE codigo_lote=?`, id)
	for _, prov := range f["proveedores"] {
		if prov == "" {
			continue
		}
		_, _ = db.Exec(`INSERT OR IGNORE INTO lote_proveedores(codigo_lote,codigo_proveedor) VALUES (?,?)`, id, prov)
	}

	redirectMsg(w, r, "/lotes/"+id, "Lote actualizado", "success")
}

func (a *App) hLoteDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var refCount int
	_ = db.QueryRow(`SELECT COUNT(*) FROM lote_relaciones WHERE lote_origen=? OR lote_destino=?`, id, id).Scan(&refCount)
	if refCount > 0 {
		redirectMsg(w, r, "/lotes", "No se puede eliminar: lote tiene "+strconv.Itoa(refCount)+" relación(es) de trazabilidad", "danger")
		return
	}
	var movCount int
	_ = db.QueryRow(`SELECT COUNT(*) FROM movimientos_inventario WHERE codigo_lote=?`, id).Scan(&movCount)
	if movCount > 0 {
		redirectMsg(w, r, "/lotes", "No se puede eliminar: lote tiene "+strconv.Itoa(movCount)+" movimiento(s) de inventario", "danger")
		return
	}
	var saldoCount int
	_ = db.QueryRow(`SELECT COUNT(*) FROM inventario_saldos_iniciales WHERE codigo_lote=?`, id).Scan(&saldoCount)
	if saldoCount > 0 {
		redirectMsg(w, r, "/lotes", "No se puede eliminar: lote tiene saldos iniciales registrados", "danger")
		return
	}
	// Verificar reservas (reservas_inventario)
	var reservaCount int
	_ = db.QueryRow(`SELECT COUNT(*) FROM reservas_inventario WHERE codigo_lote=?`, id).Scan(&reservaCount)
	if reservaCount > 0 {
		redirectMsg(w, r, "/lotes", "No se puede eliminar: lote tiene "+strconv.Itoa(reservaCount)+" reserva(s) activa(s)", "danger")
		return
	}

	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM lote_proveedores WHERE codigo_lote=?`, id)
		_, err = tx.Exec(`DELETE FROM lotes WHERE codigo_lote=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/lotes", "Lote eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/lotes", "No se pudo eliminar el lote: "+err.Error(), "danger")
}
