package main

import (
	"net/http"
	"net/url"
	"strconv"
	"time"
)

func (a *App) hPagosList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT gp.codigo_pago, gp.tipo_documento, gp.serie, gp.numero, gp.fecha_emision, gp.fecha_pago,
		gp.rol_contraparte, gp.estado, gp.monto_total, gp.concepto,
		COALESCE(c.nombre_cliente,'') AS cliente_nombre,
		COALESCE(pv.razon_social_nombres,'') AS proveedor_nombre,
		COALESCE(m.nombre,'') AS moneda_nombre,
		COALESCE(s.saldo, gp.monto_total) AS saldo
		FROM comprobantes_pago gp
		LEFT JOIN vw_clientes_identidad c ON c.codigo_cliente=gp.codigo_cliente
		LEFT JOIN proveedores pv ON pv.codigo_proveedor=gp.codigo_proveedor
		LEFT JOIN monedas m ON m.codigo=gp.moneda_codigo
		LEFT JOIN vw_comprobantes_saldo s ON s.codigo_pago=gp.codigo_pago`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE gp.codigo_pago LIKE ? OR gp.tipo_documento LIKE ? OR gp.serie LIKE ? OR gp.numero LIKE ?
			OR gp.concepto LIKE ? OR COALESCE(c.nombre_cliente,'') LIKE ? OR COALESCE(pv.razon_social_nombres,'') LIKE ?
			OR lower(gp.estado) LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b, b, b, b, b, "%"+lowerStr(buscar)+"%")
	}
	sqlStr += ` ORDER BY gp.fecha_emision DESC, gp.codigo_pago DESC LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/pagos", "Nav": nav("/pagos"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "pagos_list", data)
}

func (a *App) hPagoNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextCode(db, "comprobantes_pago", "codigo_pago", "PAG-")
	hoy := time.Now().Format("2006-01-02")
	clientes, _ := opts(db, "SELECT codigo_cliente, nombre_cliente FROM vw_clientes_identidad ORDER BY nombre_cliente")
	proveedores, _ := opts(db, "SELECT codigo_proveedor, razon_social_nombres FROM proveedores ORDER BY razon_social_nombres")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	trabajadores, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	pedidos, _ := opts(db, `SELECT codigo_pedido, codigo_pedido||' - '||COALESCE((SELECT nombre_cliente FROM vw_clientes_identidad c WHERE c.codigo_cliente=p.codigo_cliente),'') FROM pedidos p ORDER BY codigo_pedido DESC`)
	compras, _ := opts(db, `SELECT codigo_compra, codigo_compra||' - '||COALESCE((SELECT razon_social_nombres FROM proveedores pv WHERE pv.codigo_proveedor=c.codigo_proveedor),'') FROM compras c ORDER BY codigo_compra DESC`)
	G := map[string]any{
		"tipo_documento": "FACTURA", "rol_contraparte": "EMISOR", "estado": "EMITIDO",
		"moneda_codigo": "PEN", "fecha_emision": hoy, "fecha_pago": hoy,
	}
	data := map[string]any{
		"Active": "/pagos", "Nav": nav("/pagos"), "Codigo": codigo, "Hoy": hoy,
		"Clientes": clientes, "Proveedores": proveedores, "Monedas": monedas,
		"Trabajadores": trabajadores, "Pedidos": pedidos, "Compras": compras,
		"AplicarA": "PEDIDO", "Mode": "nuevo", "G": G,
	}
	a.render(w, r, "pago_form", data)
}

// guardarAplicacion inserta la aplicaciÃ³n opcional del comprobante dentro de la transacciÃ³n.
func guardarAplicacion(aplic *App, w http.ResponseWriter, r *http.Request, tx interface{}, f map[string][]string, codigo string, aplicarA string) error {
	return nil
}

func (a *App) hPagoNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/pagos", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo_pago")
	if codigo == "" {
		codigo, _ = nextCode(db, "comprobantes_pago", "codigo_pago", "PAG-")
	}
	tipoDoc := f.Get("tipo_documento")
	if tipoDoc == "" {
		tipoDoc = "FACTURA"
	}
	rol := f.Get("rol_contraparte")
	if rol == "" {
		rol = "EMISOR"
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "EMITIDO"
	}
	moneda := f.Get("moneda_codigo")
	if moneda == "" {
		moneda = "PEN"
	}
	montoTotal := 0.0
	if v, err := strconv.ParseFloat(f.Get("monto_total"), 64); err == nil {
		montoTotal = v
	}
	aplicarA := f.Get("aplicar_a")
	var cliVal, provVal any
	if aplicarA == "COMPRA" {
		provVal = f.Get("codigo_proveedor")
		if strVal(provVal) == "" {
			provVal = nil
		}
		cliVal = nil
	} else {
		cliVal = f.Get("codigo_cliente")
		if strVal(cliVal) == "" {
			cliVal = nil
		}
		provVal = nil
	}
	responsable := f.Get("responsable_registro")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/pagos", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`INSERT INTO comprobantes_pago(codigo_pago,tipo_documento,serie,numero,fecha_emision,fecha_pago,codigo_cliente,codigo_proveedor,rol_contraparte,estado,concepto,base_imponible,impuestos,monto_total,moneda_codigo,tipo_cambio,medio_pago,cuenta_referencia_bancaria,responsable_registro,fecha_compra)
		VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
		codigo, tipoDoc, f.Get("serie"), f.Get("numero"), f.Get("fecha_emision"), f.Get("fecha_pago"),
		cliVal, provVal, rol, estado, f.Get("concepto"),
		parseFloatOpt(f.Get("base_imponible")), parseFloatOpt(f.Get("impuestos")), montoTotal,
		moneda, parseFloatOpt(f.Get("tipo_cambio")), f.Get("medio_pago"),
		f.Get("cuenta_referencia_bancaria"), respVal, f.Get("fecha_compra"))
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pagos/nuevo", "Error al guardar comprobante: "+err.Error(), "danger")
		return
	}
	if err := insertarAplicacion(tx, f, codigo, aplicarA); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pagos/nuevo", "Error en la aplicaciÃ³n: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/pagos", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/pagos/"+codigo, "Comprobante registrado correctamente", "success")
}

func (a *App) hPagoDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT gp.*, COALESCE(c.nombre_cliente,'') AS cliente_nombre,
		COALESCE(pv.razon_social_nombres,'') AS proveedor_nombre,
		COALESCE(m.nombre,'') AS moneda_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre
		FROM comprobantes_pago gp
		LEFT JOIN vw_clientes_identidad c ON c.codigo_cliente=gp.codigo_cliente
		LEFT JOIN proveedores pv ON pv.codigo_proveedor=gp.codigo_proveedor
		LEFT JOIN monedas m ON m.codigo=gp.moneda_codigo
		LEFT JOIN trabajadores t ON t.codigo_trabajador=gp.responsable_registro
		WHERE gp.codigo_pago=?`, id)
	if err != nil {
		redirectMsg(w, r, "/pagos", "Comprobante no encontrado", "danger")
		return
	}
	saldo, _ := qOne(db, "SELECT * FROM vw_comprobantes_saldo WHERE codigo_pago=?", id)
	aplicaciones, _ := qAll(db, `SELECT ap.id_aplicacion, ap.codigo_pago, ap.codigo_pedido, ap.codigo_compra, ap.monto_aplicado, ap.fecha,
		COALESCE(t.nombres||' '||t.apellidos,'') AS conciliado_nombre,
		COALESCE(cl.nombre_cliente,'') AS cliente_nombre,
		COALESCE(pv.razon_social_nombres,'') AS proveedor_nombre
		FROM aplicaciones_pago ap
		LEFT JOIN trabajadores t ON t.codigo_trabajador=ap.conciliado_por
		LEFT JOIN pedidos pd ON pd.codigo_pedido=ap.codigo_pedido
		LEFT JOIN vw_clientes_identidad cl ON cl.codigo_cliente=pd.codigo_cliente
		LEFT JOIN compras cm ON cm.codigo_compra=ap.codigo_compra
		LEFT JOIN proveedores pv ON pv.codigo_proveedor=cm.codigo_proveedor
		WHERE ap.codigo_pago=? ORDER BY ap.fecha DESC, ap.id_aplicacion DESC`, id)

	data := map[string]any{
		"Active": "/pagos", "Nav": nav("/pagos"), "R": row,
		"Saldo": saldo, "Aplicaciones": aplicaciones,
	}
	a.render(w, r, "pago_detail", data)
}

func (a *App) hPagoEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM comprobantes_pago WHERE codigo_pago=?", id)
	if err != nil {
		redirectMsg(w, r, "/pagos", "Comprobante no encontrado", "danger")
		return
	}
	clientes, _ := opts(db, "SELECT codigo_cliente, nombre_cliente FROM vw_clientes_identidad ORDER BY nombre_cliente")
	proveedores, _ := opts(db, "SELECT codigo_proveedor, razon_social_nombres FROM proveedores ORDER BY razon_social_nombres")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	trabajadores, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	pedidos, _ := opts(db, `SELECT codigo_pedido, codigo_pedido||' - '||COALESCE((SELECT nombre_cliente FROM vw_clientes_identidad c WHERE c.codigo_cliente=p.codigo_cliente),'') FROM pedidos p ORDER BY codigo_pedido DESC`)
	compras, _ := opts(db, `SELECT codigo_compra, codigo_compra||' - '||COALESCE((SELECT razon_social_nombres FROM proveedores pv WHERE pv.codigo_proveedor=c.codigo_proveedor),'') FROM compras c ORDER BY codigo_compra DESC`)
	aplicarA := "PEDIDO"
	if strVal(row["codigo_proveedor"]) != "" {
		aplicarA = "COMPRA"
	}
	data := map[string]any{
		"Active": "/pagos", "Nav": nav("/pagos"),
		"Clientes": clientes, "Proveedores": proveedores, "Monedas": monedas,
		"Trabajadores": trabajadores, "Pedidos": pedidos, "Compras": compras,
		"AplicarA": aplicarA, "Mode": "editar", "G": row,
	}
	a.render(w, r, "pago_form", data)
}

func (a *App) hPagoEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/pagos", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	tipoDoc := f.Get("tipo_documento")
	if tipoDoc == "" {
		tipoDoc = "FACTURA"
	}
	rol := f.Get("rol_contraparte")
	if rol == "" {
		rol = "EMISOR"
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "EMITIDO"
	}
	moneda := f.Get("moneda_codigo")
	if moneda == "" {
		moneda = "PEN"
	}
	montoTotal := 0.0
	if v, err := strconv.ParseFloat(f.Get("monto_total"), 64); err == nil {
		montoTotal = v
	}
	aplicarA := f.Get("aplicar_a")
	var cliVal, provVal any
	if aplicarA == "COMPRA" {
		provVal = f.Get("codigo_proveedor")
		if strVal(provVal) == "" {
			provVal = nil
		}
		cliVal = nil
	} else {
		cliVal = f.Get("codigo_cliente")
		if strVal(cliVal) == "" {
			cliVal = nil
		}
		provVal = nil
	}
	responsable := f.Get("responsable_registro")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/pagos", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`UPDATE comprobantes_pago SET tipo_documento=?, serie=?, numero=?, fecha_emision=?, fecha_pago=?,
		codigo_cliente=?, codigo_proveedor=?, rol_contraparte=?, estado=?, concepto=?, base_imponible=?, impuestos=?,
		monto_total=?, moneda_codigo=?, tipo_cambio=?, medio_pago=?, cuenta_referencia_bancaria=?, responsable_registro=?, fecha_compra=?
		WHERE codigo_pago=?`,
		tipoDoc, f.Get("serie"), f.Get("numero"), f.Get("fecha_emision"), f.Get("fecha_pago"),
		cliVal, provVal, rol, estado, f.Get("concepto"),
		parseFloatOpt(f.Get("base_imponible")), parseFloatOpt(f.Get("impuestos")), montoTotal,
		moneda, parseFloatOpt(f.Get("tipo_cambio")), f.Get("medio_pago"),
		f.Get("cuenta_referencia_bancaria"), respVal, f.Get("fecha_compra"), id)
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pagos/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	if err := insertarAplicacion(tx, f, id, aplicarA); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pagos/"+id+"/editar", "Error en la aplicaciÃ³n: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/pagos", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/pagos/"+id, "Comprobante actualizado", "success")
}

// insertarAplicacion crea la aplicaciÃ³n de pago si se proporciona cÃ³digo y monto.
func insertarAplicacion(tx *RebindTx, f url.Values, codigoPago string, aplicarA string) error {
	montoApl, _ := strconv.ParseFloat(f.Get("monto_aplicado"), 64)
	if montoApl <= 0 {
		return nil
	}
	fecha := f.Get("fecha_aplicacion")
	if fecha == "" {
		fecha = f.Get("fecha_pago")
	}
	if fecha == "" {
		fecha = time.Now().Format("2006-01-02")
	}
	var pedidoVal, compraVal any
	if aplicarA == "COMPRA" {
		compraVal = f.Get("codigo_compra_ref")
		if strVal(compraVal) == "" {
			compraVal = f.Get("codigo_compra")
		}
		if strVal(compraVal) == "" {
			return nil
		}
		pedidoVal = nil
	} else {
		pedidoVal = f.Get("codigo_pedido_ref")
		if strVal(pedidoVal) == "" {
			pedidoVal = f.Get("codigo_pedido")
		}
		if strVal(pedidoVal) == "" {
			return nil
		}
		compraVal = nil
	}
	var conciliador any
	if v := f.Get("responsable_registro"); v != "" {
		conciliador = v
	}
	_, err := tx.Exec(`INSERT INTO aplicaciones_pago(codigo_pago,codigo_pedido,codigo_compra,monto_aplicado,fecha,conciliado_por)
		VALUES (?,?,?,?,?,?)`, codigoPago, pedidoVal, compraVal, montoApl, fecha, conciliador)
	return err
}

func (a *App) hPagoDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var nApl int
	_ = db.QueryRow(`SELECT COUNT(*) FROM aplicaciones_pago WHERE codigo_pago=?`, id).Scan(&nApl)
	if nApl > 0 {
		redirectMsg(w, r, "/pagos", "No se puede eliminar: tiene "+itoa(nApl)+" pago(s) aplicado(s)", "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		_, err = tx.Exec(`DELETE FROM comprobantes_pago WHERE codigo_pago=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/pagos", "Comprobante eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/pagos", "No se pudo eliminar el comprobante: "+err.Error(), "danger")
}
