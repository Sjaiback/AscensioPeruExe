package main

import (
	"fmt"
	"net/http"
	"strconv"
	"strings"
)

func (a *App) hProductosList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT p.codigo_producto, p.nombre_comercial, p.familia_codigo, p.estado,
		p.sku_interno, p.fecha_alta, COALESCE(fp.nombre,'') AS familia_nombre,
		COALESCE(u.nombre,'') AS unidad_nombre,
		COALESCE(ws.imagen,'') AS imagen_url,
		COALESCE(ps.unidades_disponibles,0) AS stock_disponible
		FROM productos p
		LEFT JOIN familias_producto fp ON fp.codigo=p.familia_codigo
		LEFT JOIN unidades_medida u ON u.codigo=p.unidad_inventario
		LEFT JOIN web_catalogo_snapshot ws ON ws.codigo_producto=p.codigo_producto
		LEFT JOIN stock_productos ps ON ps.codigo_producto=p.codigo_producto`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE p.codigo_producto LIKE ? OR p.nombre_comercial LIKE ? OR p.sku_interno LIKE ? OR p.familia_codigo LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b, b)
	}
	sqlStr += ` ORDER BY p.codigo_producto LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/productos", "Nav": nav("/productos"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "productos_list", data)
}

func (a *App) hProductoNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	familias, _ := opts(db, "SELECT codigo, nombre FROM familias_producto ORDER BY nombre")
	colecciones, _ := opts(db, "SELECT nombre,nombre FROM producto_colecciones ORDER BY nombre")
	unidades, _ := opts(db, "SELECT codigo, nombre FROM unidades_medida ORDER BY nombre")
	responsables, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	materias, _ := qAll(db, "SELECT codigo_materia, nombre, unidad_base FROM materias_primas WHERE codigo_materia IN ('ALPACA','BABY_ALPACA','MEZCLA','OTRO') ORDER BY codigo_materia")

	data := map[string]any{
		"Active": "/productos", "Nav": nav("/productos"),
		"Codigo": "", "Colecciones": colecciones, "Familias": familias, "Unidades": unidades,
		"Responsables": responsables, "Materias": materias,
		"Mode": "nuevo", "P": map[string]any{}, "Stock": 0,
		"Comp": map[string]string{}, "CompPrincipal": map[string]bool{},
		"Ficha": map[string]any{},
	}
	if err := a.yarnEditorData(data, ""); err != nil {
		http.Error(w, "No se pudo cargar el catálogo de hilos", 500)
		return
	}
	a.render(w, r, "producto_form", data)
}

func (a *App) hProductoNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/productos", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo")
	estado := f.Get("estado")
	if estado == "" {
		estado = "DESARROLLO"
	}
	responsable := f.Get("responsable_catalogo")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/productos", "Error: "+err.Error(), "danger")
		return
	}
	defer tx.Rollback()
	if _, err = tx.Exec("LOCK TABLE productos IN SHARE ROW EXCLUSIVE MODE"); err != nil {
		redirectMsg(w, r, "/productos/nuevo", "No se pudo preparar el registro", "danger")
		return
	}
	err = resolveProductOptions(tx, f, "", true)
	if err == nil {
		codigo, err = nextProductCode(tx, f.Get("familia_codigo"))
		if err == nil {
			err = resolveProductOptions(tx, f, codigo, true)
		}
	}
	if err != nil {
		redirectMsg(w, r, "/productos/nuevo", err.Error(), "danger")
		return
	}
	// El código visible y el SKU interno representan el mismo identificador.
	// Si el formulario no envía un SKU separado, heredamos el código generado.
	skuInterno := strings.TrimSpace(f.Get("sku_interno"))
	if skuInterno == "" {
		skuInterno = codigo
	}
	_, err = tx.Exec(`INSERT INTO productos(codigo_producto,nombre_comercial,familia_codigo,coleccion_temporada,estado,unidad_inventario,sku_interno,fecha_alta,responsable_catalogo)
		VALUES (?,?,NULLIF(?,''),?,?,?,NULLIF(?,''),COALESCE(NULLIF(?,'')::date,current_date),?)`,
		codigo, f.Get("nombre_comercial"), f.Get("familia_codigo"), f.Get("coleccion_temporada"),
		estado, f.Get("unidad_inventario"), skuInterno, f.Get("fecha_alta"), respVal)
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/productos/nuevo", "Error al guardar producto: "+err.Error(), "danger")
		return
	}
	stockInicial, _ := strconv.ParseFloat(strings.TrimSpace(f.Get("stock_inicial")), 64)
	if stockInicial < 0 {
		stockInicial = 0
	}
	if _, err = tx.Exec(`INSERT INTO stock_productos(codigo_producto,unidades_disponibles,actualizado_el) VALUES (?,?,now()) ON CONFLICT(codigo_producto) DO UPDATE SET unidades_disponibles=EXCLUDED.unidades_disponibles,actualizado_el=now()`, codigo, stockInicial); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/productos/nuevo", "No se pudo guardar el stock comercial", "danger")
		return
	}

	if err := saveGarmentComposition(tx, codigo, f.Get("composicion_hilos")); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/productos/nuevo", err.Error(), "danger")
		return
	}

	// Ficha técnica básica
	titulo := f.Get("titulo_calibre_hilo")
	if titulo != "" || f.Get("tejido_estructura") != "" || f.Get("peso_referencial") != "" {
		peso := 0.0
		if ps := f.Get("peso_referencial"); ps != "" {
			peso, _ = strconv.ParseFloat(ps, 64)
		}
		_, _ = tx.Exec(`INSERT OR REPLACE INTO producto_ficha_tecnica(codigo_producto,titulo_calibre_hilo,tejido_estructura,color_variante,dimensiones_medidas,peso_referencial,unidad_peso,acabados,empaque,especificaciones_calidad)
			VALUES (?,?,?,?,?,?,?,?,?,?)`,
			codigo, titulo, f.Get("tejido_estructura"), f.Get("color_variante"),
			f.Get("dimensiones_medidas"), peso, f.Get("unidad_peso"),
			f.Get("acabados"), f.Get("empaque"), f.Get("especificaciones_calidad"))
	}

	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/productos", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/productos/"+codigo, "Producto creado correctamente", "success")
}

func (a *App) hProductoDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT p.*, COALESCE(fp.nombre,'') AS familia_nombre,
		COALESCE(u.nombre,'') AS unidad_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre
		FROM productos p
		LEFT JOIN familias_producto fp ON fp.codigo=p.familia_codigo
		LEFT JOIN unidades_medida u ON u.codigo=p.unidad_inventario
		LEFT JOIN trabajadores t ON t.codigo_trabajador=p.responsable_catalogo
		WHERE p.codigo_producto=?`, id)
	if err != nil {
		redirectMsg(w, r, "/productos", "Producto no encontrado", "danger")
		return
	}
	composicion, _ := qAll(db, `SELECT pc.codigo_materia, pc.porcentaje, pc.es_principal, COALESCE(pc.gramos_por_prenda,0) AS gramos_por_prenda, COALESCE(pc.merma_gramos,0) AS merma_gramos, mp.nombre AS materia_nombre
		FROM producto_composicion pc
		LEFT JOIN materias_primas mp ON mp.codigo_materia=pc.codigo_materia
		WHERE pc.codigo_producto=? ORDER BY pc.porcentaje DESC`, id)
	costoMateriales, costoMaterialesMax, costoCompleto, _ := a.garmentMaterialCost(id)
	ficha, _ := qOne(db, `SELECT ft.*, COALESCE(up.nombre,'') AS unidad_peso_nombre
		FROM producto_ficha_tecnica ft
		LEFT JOIN unidades_medida up ON up.codigo=ft.unidad_peso
		WHERE ft.codigo_producto=?`, id)
	if ficha == nil {
		ficha = map[string]any{}
	}
	codigosCliente, _ := qAll(db, "SELECT codigo_cliente, codigo_externo_cliente FROM producto_codigos_cliente WHERE codigo_producto=?", id)
	documentos, _ := qAll(db, `SELECT id_documento, tipo_documento, codigo_version, ubicacion_referencia, fecha_registro, motivo_cambio, observaciones
		FROM producto_documentos WHERE codigo_producto=? ORDER BY fecha_registro DESC`, id)
	proveedores, _ := qAll(db, `SELECT pp.codigo_proveedor, pr.razon_social_nombres
		FROM proveedor_productos pp
		LEFT JOIN proveedores pr ON pr.codigo_proveedor=pp.codigo_proveedor
		WHERE pp.codigo_producto=?`, id)
	clientesInteres, _ := qAll(db, `SELECT ci.codigo_cliente, cl.nombre_cliente AS razon_social
		FROM cliente_productos_interes ci
		LEFT JOIN vw_clientes_identidad cl ON cl.codigo_cliente=ci.codigo_cliente
		WHERE ci.codigo_producto=?`, id)

	publicado := false
	slugTienda, estadoPub := "", ""
	if pub, err := qOne(db, `SELECT slug_tienda, estado FROM producto_publicaciones WHERE codigo_producto=?`, id); err == nil && pub != nil {
		slugTienda = fmt.Sprint(pub["slug_tienda"])
		estadoPub = fmt.Sprint(pub["estado"])
		publicado = true
	}
	if estadoPub == "retirado" {
		publicado = false
	}

	data := map[string]any{
		"Active": "/productos", "Nav": nav("/productos"), "P": row,
		"Composicion": composicion, "Ficha": ficha,
		"CodigosCliente": codigosCliente, "Documentos": documentos,
		"Proveedores": proveedores, "ClientesInteres": clientesInteres,
		"Publicado": publicado, "SlugTienda": slugTienda, "EstadoPub": estadoPub,
		"CostoMateriales": costoMateriales, "CostoMaterialesMax": costoMaterialesMax, "CostoMaterialesCompleto": costoCompleto,
	}
	data["FibrasCalculadas"], _ = a.garmentFibers(id)
	data["WebStock"], _ = qOne(db, `SELECT * FROM web_catalogo_snapshot WHERE codigo_producto=?`, id)
	a.render(w, r, "producto_detail", data)
}

func (a *App) hProductoEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM productos WHERE codigo_producto=?", id)
	if err != nil {
		redirectMsg(w, r, "/productos", "Producto no encontrado", "danger")
		return
	}
	familias, _ := opts(db, "SELECT codigo, nombre FROM familias_producto ORDER BY nombre")
	colecciones, _ := opts(db, "SELECT nombre,nombre FROM producto_colecciones ORDER BY nombre")
	unidades, _ := opts(db, "SELECT codigo, nombre FROM unidades_medida ORDER BY nombre")
	responsables, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	materias, _ := qAll(db, "SELECT codigo_materia, nombre, unidad_base FROM materias_primas WHERE codigo_materia IN ('ALPACA','BABY_ALPACA','MEZCLA','OTRO') ORDER BY codigo_materia")

	comp := map[string]string{}
	if cc, e := qAll(db, "SELECT codigo_materia, porcentaje, es_principal FROM producto_composicion WHERE codigo_producto=?", id); e == nil {
		for _, c := range cc {
			comp[strVal(c["codigo_materia"])] = strVal(c["porcentaje"])
		}
	}
	compPrincipal := map[string]bool{}
	if cc, e := qAll(db, "SELECT codigo_materia FROM producto_composicion WHERE codigo_producto=? AND es_principal=1", id); e == nil {
		for _, c := range cc {
			compPrincipal[strVal(c["codigo_materia"])] = true
		}
	}

	ficha, _ := qOne(db, "SELECT * FROM producto_ficha_tecnica WHERE codigo_producto=?", id)
	if ficha == nil {
		ficha = map[string]any{}
	}
	stock := 0.0
	_ = db.QueryRow(`SELECT COALESCE(unidades_disponibles,0) FROM stock_productos WHERE codigo_producto=?`, id).Scan(&stock)

	data := map[string]any{
		"Active": "/productos", "Nav": nav("/productos"), "P": row,
		"Colecciones": colecciones, "Familias": familias, "Unidades": unidades, "Responsables": responsables,
		"Materias": materias, "Comp": comp, "CompPrincipal": compPrincipal,
		"Ficha": ficha, "Mode": "editar",
		"Stock": stock,
	}
	if err := a.yarnEditorData(data, id); err != nil {
		http.Error(w, "No se pudo cargar la composición de hilos", 500)
		return
	}
	a.render(w, r, "producto_form", data)
}

func (a *App) hProductoEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/productos", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	responsable := f.Get("responsable_catalogo")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/productos", "Error: "+err.Error(), "danger")
		return
	}
	defer tx.Rollback()
	if _, err = tx.Exec("LOCK TABLE productos IN SHARE ROW EXCLUSIVE MODE"); err != nil {
		redirectMsg(w, r, "/productos/"+id+"/editar", "No se pudo preparar el registro", "danger")
		return
	}
	if err = resolveProductOptions(tx, f, id, false); err != nil {
		redirectMsg(w, r, "/productos/"+id+"/editar", err.Error(), "danger")
		return
	}
	skuInterno := strings.TrimSpace(f.Get("sku_interno"))
	if skuInterno == "" {
		skuInterno = id
	}
	_, err = tx.Exec(`UPDATE productos SET nombre_comercial=?, familia_codigo=NULLIF(?,''), coleccion_temporada=?, estado=?, unidad_inventario=?, sku_interno=NULLIF(?,''), fecha_alta=COALESCE(NULLIF(?,'')::date,fecha_alta), responsable_catalogo=? WHERE codigo_producto=?`,
		f.Get("nombre_comercial"), f.Get("familia_codigo"), f.Get("coleccion_temporada"),
		f.Get("estado"), f.Get("unidad_inventario"), skuInterno, f.Get("fecha_alta"), respVal, id)
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/productos/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	stockInicial, _ := strconv.ParseFloat(strings.TrimSpace(f.Get("stock_inicial")), 64)
	if stockInicial < 0 {
		stockInicial = 0
	}
	if _, err = tx.Exec(`INSERT INTO stock_productos(codigo_producto,unidades_disponibles,actualizado_el) VALUES (?,?,now()) ON CONFLICT(codigo_producto) DO UPDATE SET unidades_disponibles=EXCLUDED.unidades_disponibles,actualizado_el=now()`, id, stockInicial); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/productos/"+id+"/editar", "No se pudo guardar el stock comercial", "danger")
		return
	}

	if err := saveGarmentComposition(tx, id, f.Get("composicion_hilos")); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/productos/"+id+"/editar", err.Error(), "danger")
		return
	}

	// Ficha técnica
	titulo := f.Get("titulo_calibre_hilo")
	if titulo != "" || f.Get("tejido_estructura") != "" || f.Get("peso_referencial") != "" {
		peso := 0.0
		if ps := f.Get("peso_referencial"); ps != "" {
			peso, _ = strconv.ParseFloat(ps, 64)
		}
		_, _ = tx.Exec(`INSERT OR REPLACE INTO producto_ficha_tecnica(codigo_producto,titulo_calibre_hilo,tejido_estructura,color_variante,dimensiones_medidas,peso_referencial,unidad_peso,acabados,empaque,especificaciones_calidad)
			VALUES (?,?,?,?,?,?,?,?,?,?)`,
			id, titulo, f.Get("tejido_estructura"), f.Get("color_variante"),
			f.Get("dimensiones_medidas"), peso, f.Get("unidad_peso"),
			f.Get("acabados"), f.Get("empaque"), f.Get("especificaciones_calidad"))
	}

	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/productos", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/productos/"+id, "Producto actualizado", "success")
}

func (a *App) hProductoDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var nLotes int
	_ = db.QueryRow(`SELECT COUNT(*) FROM lotes WHERE codigo_producto=?`, id).Scan(&nLotes)
	if nLotes > 0 {
		redirectMsg(w, r, "/productos", "No se puede eliminar: producto tiene "+strconv.Itoa(nLotes)+" lote(s) asociado(s)", "danger")
		return
	}
	var nStockMov int
	_ = db.QueryRow(`SELECT COUNT(*) FROM stock_producto_movimientos WHERE codigo_producto=?`, id).Scan(&nStockMov)
	if nStockMov > 0 {
		redirectMsg(w, r, "/productos", "No se puede eliminar: el stock comercial ya tiene movimientos", "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM producto_composicion WHERE codigo_producto=?`, id)
		tx.Exec(`DELETE FROM producto_ficha_tecnica WHERE codigo_producto=?`, id)
		tx.Exec(`DELETE FROM producto_codigos_cliente WHERE codigo_producto=?`, id)
		tx.Exec(`DELETE FROM producto_documentos WHERE codigo_producto=?`, id)
		tx.Exec(`DELETE FROM proveedor_productos WHERE codigo_producto=?`, id)
		tx.Exec(`DELETE FROM cliente_productos_interes WHERE codigo_producto=?`, id)
		tx.Exec(`DELETE FROM stock_productos WHERE codigo_producto=?`, id)
		_, err = tx.Exec(`DELETE FROM productos WHERE codigo_producto=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/productos", "Producto eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/productos", "No se pudo eliminar el producto: "+err.Error(), "danger")
}

// extrae materiasPrimas del form para composición de forma genérica
// (no se usa como helper separado, el loops está inline arriba)

func productosTrimSpaces(s string) string {
	return strings.TrimSpace(s)
}
