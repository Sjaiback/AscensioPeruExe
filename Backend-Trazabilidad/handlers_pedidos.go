package main

import (
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

func (a *App) hPedidosList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	canal := r.URL.Query().Get("canal")
	if canal != "" && canal != "WEB" {
		http.Error(w, "Canal no válido", http.StatusBadRequest)
		return
	}
	sqlStr := `SELECT p.codigo_pedido, p.fecha_hora_recepcion, p.estado, p.canal_ingreso, p.fecha_entrega_prevista, p.moneda_codigo,
		p.codigo_cliente,p.vendedor_responsable,
		(SELECT COUNT(*) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido) AS n_items,
		(SELECT ROUND(SUM(d.cantidad*d.precio_unitario),2) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido) AS total
		FROM pedidos p`
	args := []any{}
	if canal == "WEB" {
		sqlStr += ` WHERE p.canal_ingreso = ?`
		args = append(args, canal)
	}
	refs, err := a.pedidoReferences(r, false)
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	if buscar != "" {
		if canal == "WEB" {
			sqlStr += ` AND (`
		} else {
			sqlStr += ` WHERE (`
		}
		sqlStr += `p.codigo_pedido LIKE ? OR lower(p.estado) LIKE ? OR p.canal_ingreso LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, "%"+lowerStr(buscar)+"%", b)
		for _, client := range refs["clientes"] {
			if strings.Contains(strings.ToLower(strVal(client["nombre"])), strings.ToLower(buscar)) {
				sqlStr += ` OR p.codigo_cliente=?`
				args = append(args, strVal(client["codigo"]))
			}
		}
		sqlStr += ")"
	}
	sqlStr += ` ORDER BY p.fecha_hora_recepcion DESC LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	for _, row := range rows {
		row["cliente_nombre"] = refs.name("clientes", strVal(row["codigo_cliente"]))
		row["vendedor_nombre"] = refs.name("trabajadores", strVal(row["vendedor_responsable"]))
	}
	data := map[string]any{
		"Active": "/pedidos", "Nav": nav("/pedidos"), "Rows": rows, "Buscar": buscar, "Canal": canal,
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
	refs, err := a.pedidoReferences(r, false)
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	clientes, monedas, trabajadores, productos, unidades := refs.options("clientes"), refs.options("monedas"), refs.options("trabajadores"), refs.options("productos"), refs.options("unidades")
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
	f.Set("moneda_codigo", moneda)
	if err := a.validatePedidoReferences(r, f); err != nil {
		pedidoReferenceValidationError(w, r, err)
		return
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
	row, err := qOne(db, `SELECT p.* FROM pedidos p WHERE p.codigo_pedido=?`, id)
	if err != nil {
		redirectMsg(w, r, "/pedidos", "Pedido no encontrado", "danger")
		return
	}
	refs, err := a.pedidoReferences(r, true)
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	row["cliente_nombre"] = refs.name("clientes", strVal(row["codigo_cliente"]))
	row["vendedor_nombre"] = refs.name("trabajadores", strVal(row["vendedor_responsable"]))
	row["moneda_nombre"] = refs.name("monedas", strVal(row["moneda_codigo"]))
	detalle, err := pedidoLocalLines(db, id)
	if err != nil {
		http.Error(w, "No se pudo consultar el detalle del pedido", 500)
		return
	}
	composicion := make([]map[string]any, 0)
	seen := map[string]bool{}
	for _, line := range detalle {
		code := strVal(line["codigo_producto"])
		line["producto"] = refs.name("productos", code)
		if seen[code] {
			continue
		}
		seen[code] = true
		rows, e := a.referenceRows(r, "catalogo/referencias/composicion", url.Values{"codigo": {code}})
		if e != nil {
			soaDependencyUnavailable(w, r, e)
			return
		}
		composicion = append(composicion, rows...)
	}
	reservas, err := a.referenceRows(r, "inventario/referencias/reservas-pedido", url.Values{"pedido": {id}})
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	for _, item := range reservas {
		item["producto_nombre"] = refs.name("productos", strVal(item["codigo_producto"]))
	}
	despachos, err := qAll(db, `SELECT ds.* FROM despachos ds WHERE ds.codigo_pedido=? ORDER BY ds.fecha_despacho DESC NULLS LAST`, id)
	if err != nil {
		http.Error(w, "No se pudieron consultar los despachos", 500)
		return
	}
	for _, item := range despachos {
		item["pais_nombre"] = refs.name("paises", strVal(item["pais_destino"]))
		item["responsable_nombre"] = refs.name("trabajadores", strVal(item["responsable_cierre"]))
	}
	pagos, err := a.referenceRows(r, "pagos/referencias/pagos-pedido", url.Values{"pedido": {id}})
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	for _, item := range pagos {
		item["conciliado_nombre"] = refs.name("trabajadores", strVal(item["conciliado_por"]))
		item["moneda_nombre"] = refs.name("monedas", strVal(item["moneda_codigo"]))
	}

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
	refs, err := a.pedidoReferences(r, false)
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	clientes, monedas, trabajadores, productos, unidades := refs.options("clientes"), refs.options("monedas"), refs.options("trabajadores"), refs.options("productos"), refs.options("unidades")
	det, err := pedidoLocalLines(db, id)
	if err != nil {
		http.Error(w, "No se pudo consultar el detalle del pedido", 500)
		return
	}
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
	f.Set("moneda_codigo", moneda)
	if err := a.validatePedidoReferences(r, f); err != nil {
		pedidoReferenceValidationError(w, r, err)
		return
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
	var nDesp int
	if err := db.QueryRow(`SELECT COUNT(*) FROM despachos WHERE codigo_pedido=?`, id).Scan(&nDesp); err != nil {
		http.Error(w, "No se pudieron comprobar los despachos", 500)
		return
	}
	reservas, err := a.referenceRows(r, "inventario/referencias/reservas-pedido", url.Values{"pedido": {id}})
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	pagos, err := a.referenceRows(r, "pagos/referencias/pagos-pedido", url.Values{"pedido": {id}})
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	nResv, nApl := len(reservas), len(pagos)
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
