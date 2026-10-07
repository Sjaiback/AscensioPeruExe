package main

import (
	"net/http"
	"net/url"
	"strconv"
	"time"
)

func (a *App) hPedidosList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT p.codigo_pedido, p.fecha_hora_recepcion, p.estado, p.canal_ingreso, p.fecha_entrega_prevista, p.moneda_codigo,
		COALESCE(c.nombre_cliente,'') AS cliente_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS vendedor_nombre,
		(SELECT COUNT(*) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido) AS n_items,
		(SELECT ROUND(SUM(d.cantidad*d.precio_unitario),2) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido) AS total
		FROM pedidos p
		LEFT JOIN vw_clientes_identidad c ON c.codigo_cliente=p.codigo_cliente
		LEFT JOIN trabajadores t ON t.codigo_trabajador=p.vendedor_responsable`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE p.codigo_pedido LIKE ? OR COALESCE(c.nombre_cliente,'') LIKE ? OR lower(p.estado) LIKE ? OR p.canal_ingreso LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, "%"+lowerStr(buscar)+"%", b)
	}
	sqlStr += ` ORDER BY p.fecha_hora_recepcion DESC LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/pedidos", "Nav": nav("/pedidos"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "pedidos_list", data)
}

func pedidoFilasVacias() []map[string]any {
	f := make([]map[string]any, 5)
	for i := 0; i < 5; i++ {
		f[i] = map[string]any{"N": i + 1, "Producto": "", "Cantidad": "", "Unidad": "", "Precio": ""}
	}
	return f
}

func (a *App) hPedidoNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextCode(db, "pedidos", "codigo_pedido", "PED-")
	now := time.Now().Format("2006-01-02 15:04:05")
	clientes, _ := opts(db, "SELECT codigo_cliente, nombre_cliente FROM vw_clientes_identidad ORDER BY nombre_cliente")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	trabajadores, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	productos, _ := opts(db, "SELECT codigo_producto, nombre_comercial FROM productos ORDER BY nombre_comercial")
	unidades, _ := opts(db, "SELECT codigo, nombre FROM unidades_medida ORDER BY codigo")
	R := map[string]any{"estado": "COTIZADO", "canal_ingreso": "CORREO", "moneda_codigo": "PEN"}
	data := map[string]any{
		"Active": "/pedidos", "Nav": nav("/pedidos"),
		"Codigo": codigo, "Now": now, "Clientes": clientes, "Monedas": monedas,
		"Trabajadores": trabajadores, "Productos": productos, "Unidades": unidades,
		"Filas": pedidoFilasVacias(), "Mode": "nuevo", "R": R,
	}
	a.render(w, r, "pedido_form", data)
}

// savePedidoDetalle graba las filas de producto del form (item 1..n, omitiendo vacías).
func savePedidoDetalle(tx *RebindTx, codigo string, f url.Values) error {
	prods := f["productos"]
	cants := f["cantidad"]
	unds := f["unidad"]
	precios := f["precio"]
	n := 0
	for i := 0; i < 5; i++ {
		prod := ""
		if i < len(prods) {
			prod = prods[i]
		}
		if prod == "" {
			continue
		}
		cant := "0"
		if i < len(cants) {
			cant = cants[i]
		}
		cantidad, err := strconv.ParseFloat(cant, 64)
		if err != nil || cantidad <= 0 {
			continue
		}
		und := ""
		if i < len(unds) {
			und = unds[i]
		}
		precio := "0"
		if i < len(precios) {
			precio = precios[i]
		}
		p, err := strconv.ParseFloat(precio, 64)
		if err != nil {
			p = 0
		}
		n++
		if _, err := tx.Exec(`INSERT INTO pedido_detalle(codigo_pedido,item,codigo_producto,descripcion,cantidad,unidad_codigo,precio_unitario)
			VALUES (?,?,?,?,?,?,?)`, codigo, n, prod, "", cantidad, und, p); err != nil {
			return err
		}
	}
	return nil
}

func (a *App) hPedidoNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/pedidos", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo_pedido")
	if codigo == "" {
		codigo, _ = nextCode(db, "pedidos", "codigo_pedido", "PED-")
	}
	fechaHora := f.Get("fecha_hora_recepcion")
	if fechaHora == "" {
		fechaHora = time.Now().Format("2006-01-02 15:04:05")
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "COTIZADO"
	}
	canal := f.Get("canal_ingreso")
	if canal == "" {
		canal = "OTRO"
	}
	moneda := f.Get("moneda_codigo")
	if moneda == "" {
		moneda = "PEN"
	}
	vendedor := f.Get("vendedor_responsable")
	var vendVal any
	if vendedor == "" {
		vendVal = nil
	} else {
		vendVal = vendedor
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/pedidos", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`INSERT INTO pedidos(codigo_pedido,fecha_hora_recepcion,codigo_cliente,canal_ingreso,vendedor_responsable,moneda_codigo,condicion_pago,incoterm,fecha_entrega_prevista,estado)
		VALUES (?,?,?,?,?,?,?,?,?,?)`,
		codigo, fechaHora, f.Get("codigo_cliente"), canal, vendVal, moneda,
		f.Get("condicion_pago"), f.Get("incoterm"), f.Get("fecha_entrega_prevista"), estado)
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pedidos/nuevo", "Error al guardar pedido: "+err.Error(), "danger")
		return
	}
	if err := savePedidoDetalle(tx, codigo, f); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pedidos/nuevo", "Error en el detalle: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/pedidos", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/pedidos/"+codigo, "Pedido creado correctamente", "success")
}

func (a *App) hPedidoDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT p.*, COALESCE(c.nombre_cliente,'') AS cliente_nombre,
		COALESCE(m.nombre,'') AS moneda_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS vendedor_nombre
		FROM pedidos p
		LEFT JOIN vw_clientes_identidad c ON c.codigo_cliente=p.codigo_cliente
		LEFT JOIN monedas m ON m.codigo=p.moneda_codigo
		LEFT JOIN trabajadores t ON t.codigo_trabajador=p.vendedor_responsable
		WHERE p.codigo_pedido=?`, id)
	if err != nil {
		redirectMsg(w, r, "/pedidos", "Pedido no encontrado", "danger")
		return
	}
	detalle, _ := qAll(db, `SELECT * FROM vw_pedido_detalle WHERE codigo_pedido=? ORDER BY item`, id)
	composicion, _ := qAll(db, `SELECT pc.codigo_producto, pc.porcentaje, pc.es_principal, mp.nombre AS materia_nombre, mp.unidad_base
		FROM producto_composicion pc JOIN materias_primas mp ON mp.codigo_materia=pc.codigo_materia
		WHERE pc.codigo_producto IN (SELECT DISTINCT codigo_producto FROM pedido_detalle WHERE codigo_pedido=?)
		ORDER BY pc.codigo_producto, pc.porcentaje DESC`, id)
	reservas, _ := qAll(db, `SELECT ri.codigo_reserva, ri.item, ri.codigo_lote, ri.codigo_ubicacion, ri.cantidad, ri.estado,
		COALESCE(u.nombre,'') AS ubicacion_nombre,
		COALESCE(pr.nombre_comercial,'') AS producto_nombre
		FROM reservas_inventario ri
		JOIN lotes l ON l.codigo_lote=ri.codigo_lote
		LEFT JOIN ubicaciones_inventario u ON u.codigo_ubicacion=ri.codigo_ubicacion
		LEFT JOIN productos pr ON pr.codigo_producto=l.codigo_producto
		WHERE ri.codigo_pedido=? ORDER BY ri.item, ri.codigo_lote`, id)
	despachos, _ := qAll(db, `SELECT ds.*, COALESCE(pa.nombre,'') AS pais_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre
		FROM despachos ds
		LEFT JOIN paises pa ON pa.codigo_iso2=ds.pais_destino
		LEFT JOIN trabajadores t ON t.codigo_trabajador=ds.responsable_cierre
		WHERE ds.codigo_pedido=? ORDER BY COALESCE(ds.fecha_despacho,'') DESC`, id)
	pagos, _ := qAll(db, `SELECT ap.id_aplicacion, ap.codigo_pago, ap.monto_aplicado, ap.fecha,
		COALESCE(t.nombres||' '||t.apellidos,'') AS conciliado_nombre,
		COALESCE(cp.serie,'') AS serie, COALESCE(cp.numero,'') AS numero, cp.tipo_documento,
		cp.estado AS comprobante_estado, COALESCE(md.nombre,'') AS moneda_nombre, s.monto_total, s.saldo
		FROM aplicaciones_pago ap
		JOIN comprobantes_pago cp ON cp.codigo_pago=ap.codigo_pago
		JOIN vw_comprobantes_saldo s ON s.codigo_pago=ap.codigo_pago
		LEFT JOIN monedas md ON md.codigo=cp.moneda_codigo
		LEFT JOIN trabajadores t ON t.codigo_trabajador=ap.conciliado_por
		WHERE ap.codigo_pedido=? ORDER BY ap.fecha DESC, ap.id_aplicacion DESC`, id)

	data := map[string]any{
		"Active": "/pedidos", "Nav": nav("/pedidos"), "R": row,
		"Detalle": detalle, "Composicion": composicion, "Reservas": reservas,
		"Despachos": despachos, "Pagos": pagos,
	}
	data["WebPedido"], _ = qOne(db, `SELECT * FROM web_pedidos WHERE codigo_pedido=?`, id)
	a.render(w, r, "pedido_detail", data)
}

func (a *App) hPedidoEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if a.isWebPedido(id) {
		redirectMsg(w, r, "/pedidos/"+id, "Usa el panel de seguimiento web; los datos originales de compra se conservan.", "info")
		return
	}
	row, err := qOne(db, "SELECT * FROM pedidos WHERE codigo_pedido=?", id)
	if err != nil {
		redirectMsg(w, r, "/pedidos", "Pedido no encontrado", "danger")
		return
	}
	clientes, _ := opts(db, "SELECT codigo_cliente, nombre_cliente FROM vw_clientes_identidad ORDER BY nombre_cliente")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	trabajadores, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	productos, _ := opts(db, "SELECT codigo_producto, nombre_comercial FROM productos ORDER BY nombre_comercial")
	unidades, _ := opts(db, "SELECT codigo, nombre FROM unidades_medida ORDER BY codigo")
	det, _ := qAll(db, "SELECT * FROM vw_pedido_detalle WHERE codigo_pedido=? ORDER BY item", id)
	filas := pedidoFilasVacias()
	for i, d := range det {
		if i >= 5 {
			break
		}
		filas[i] = map[string]any{
			"N": i + 1, "Producto": strVal(d["codigo_producto"]),
			"Cantidad": strVal(d["cantidad"]), "Unidad": strVal(d["unidad_codigo"]),
			"Precio": strVal(d["precio_unitario"]),
		}
	}
	data := map[string]any{
		"Active": "/pedidos", "Nav": nav("/pedidos"),
		"Clientes": clientes, "Monedas": monedas, "Trabajadores": trabajadores,
		"Productos": productos, "Unidades": unidades, "Filas": filas,
		"Mode": "editar", "R": row,
	}
	a.render(w, r, "pedido_form", data)
}

func (a *App) hPedidoEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if a.isWebPedido(id) {
		http.Error(w, "Los datos originales del pedido web no se pueden reemplazar. Usa seguimiento web.", http.StatusConflict)
		return
	}
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/pedidos", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	fechaHora := f.Get("fecha_hora_recepcion")
	if fechaHora == "" {
		fechaHora = time.Now().Format("2006-01-02 15:04:05")
	}
	estado := f.Get("estado")
	if estado == "" {
		estado = "COTIZADO"
	}
	canal := f.Get("canal_ingreso")
	if canal == "" {
		canal = "OTRO"
	}
	moneda := f.Get("moneda_codigo")
	if moneda == "" {
		moneda = "PEN"
	}
	vendedor := f.Get("vendedor_responsable")
	var vendVal any
	if vendedor == "" {
		vendVal = nil
	} else {
		vendVal = vendedor
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/pedidos", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`UPDATE pedidos SET fecha_hora_recepcion=?, codigo_cliente=?, canal_ingreso=?, vendedor_responsable=?,
		moneda_codigo=?, condicion_pago=?, incoterm=?, fecha_entrega_prevista=?, estado=? WHERE codigo_pedido=?`,
		fechaHora, f.Get("codigo_cliente"), canal, vendVal, moneda,
		f.Get("condicion_pago"), f.Get("incoterm"), f.Get("fecha_entrega_prevista"), estado, id)
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pedidos/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	tx.Exec(`DELETE FROM pedido_detalle WHERE codigo_pedido=?`, id)
	if err := savePedidoDetalle(tx, id, f); err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/pedidos/"+id+"/editar", "Error en el detalle: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/pedidos", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/pedidos/"+id, "Pedido actualizado", "success")
}

func (a *App) hPedidoDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if a.isWebPedido(id) {
		redirectMsg(w, r, "/pedidos/"+id, "Conserva la trazabilidad: cancela el pedido web en lugar de eliminarlo.", "warning")
		return
	}
	var nDesp, nResv, nApl int
	_ = db.QueryRow(`SELECT COUNT(*) FROM despachos WHERE codigo_pedido=?`, id).Scan(&nDesp)
	_ = db.QueryRow(`SELECT COUNT(*) FROM reservas_inventario WHERE codigo_pedido=?`, id).Scan(&nResv)
	_ = db.QueryRow(`SELECT COUNT(*) FROM aplicaciones_pago WHERE codigo_pedido=?`, id).Scan(&nApl)
	if nDesp > 0 || nResv > 0 || nApl > 0 {
		msg := "No se puede eliminar: tiene "
		parts := []string{}
		if nDesp > 0 {
			parts = append(parts, itoa(nDesp)+" despacho(s)")
		}
		if nResv > 0 {
			parts = append(parts, itoa(nResv)+" reserva(s)")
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
		redirectMsg(w, r, "/pedidos", msg, "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM pedido_detalle WHERE codigo_pedido=?`, id)
		_, err = tx.Exec(`DELETE FROM pedidos WHERE codigo_pedido=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/pedidos", "Pedido eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/pedidos", "No se pudo eliminar el pedido: "+err.Error(), "danger")
}
