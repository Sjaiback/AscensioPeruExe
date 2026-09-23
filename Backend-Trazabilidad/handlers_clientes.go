package main

import (
	"net/http"
)

func (a *App) hClientesList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT c.codigo_cliente, c.razon_social, c.nombre_comercial, c.ruc_tax_id,
		c.tipo_cliente, c.estado, c.fecha_registro, c.canal_venta,
		COALESCE(p.nombre,'') AS mercado_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre
		FROM clientes c
		LEFT JOIN paises p ON p.codigo_iso2=c.mercado_pais_destino
		LEFT JOIN trabajadores t ON t.codigo_trabajador=c.responsable_comercial_interno`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE c.codigo_cliente LIKE ? OR c.razon_social LIKE ? OR c.nombre_comercial LIKE ? OR c.ruc_tax_id LIKE ? OR lower(c.tipo_cliente) LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b, b, "%"+lowerStr(buscar)+"%")
	}
	sqlStr += ` ORDER BY c.codigo_cliente LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/clientes", "Nav": nav("/clientes"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "clientes_list", data)
}

func (a *App) hClienteNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextCode(db, "clientes", "codigo_cliente", "CLI-")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	paises, _ := opts(db, "SELECT codigo_iso2, nombre FROM paises ORDER BY nombre")
	trabajadores, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	data := map[string]any{
		"Active": "/clientes", "Nav": nav("/clientes"),
		"Codigo": codigo, "Monedas": monedas, "Paises": paises,
		"Trabajadores": trabajadores, "Mode": "nuevo",
		"C": map[string]any{},
	}
	a.render(w, r, "cliente_form", data)
}

func (a *App) hClienteNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/clientes", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo_cliente")
	if codigo == "" {
		codigo, _ = nextCode(db, "clientes", "codigo_cliente", "CLI-")
	}
	moneda := f.Get("moneda_habitual")
	var monedaVal any
	if moneda == "" {
		monedaVal = nil
	} else {
		monedaVal = moneda
	}
	pais := f.Get("mercado_pais_destino")
	var paisVal any
	if pais == "" {
		paisVal = nil
	} else {
		paisVal = pais
	}
	responsable := f.Get("responsable_comercial_interno")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/clientes", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`INSERT INTO clientes(codigo_cliente,razon_social,nombre_comercial,ruc_tax_id,tipo_cliente,estado,mercado_pais_destino,moneda_habitual,condicion_pago,incoterm_habitual,canal_venta,requisitos_particulares,responsable_comercial_interno,fecha_registro,observaciones)
		VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
		codigo, f.Get("razon_social"), f.Get("nombre_comercial"), f.Get("ruc_tax_id"),
		f.Get("tipo_cliente"), f.Get("estado"), paisVal, monedaVal,
		f.Get("condicion_pago"), f.Get("incoterm_habitual"), f.Get("canal_venta"),
		f.Get("requisitos_particulares"), respVal, f.Get("fecha_registro"), f.Get("observaciones"))
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/clientes/nuevo", "Error al guardar cliente: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/clientes", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/clientes/"+codigo, "Cliente creado correctamente", "success")
}

func (a *App) hClienteDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT c.*, COALESCE(p.nombre,'') AS mercado_nombre,
		COALESCE(m.nombre,'') AS moneda_nombre,
		COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre
		FROM clientes c
		LEFT JOIN paises p ON p.codigo_iso2=c.mercado_pais_destino
		LEFT JOIN monedas m ON m.codigo=c.moneda_habitual
		LEFT JOIN trabajadores t ON t.codigo_trabajador=c.responsable_comercial_interno
		WHERE c.codigo_cliente=?`, id)
	if err != nil {
		redirectMsg(w, r, "/clientes", "Cliente no encontrado", "danger")
		return
	}
	contactos, _ := qAll(db, "SELECT * FROM cliente_contactos WHERE codigo_cliente=? ORDER BY es_principal DESC", id)
	direcciones, _ := qAll(db, "SELECT * FROM cliente_direcciones WHERE codigo_cliente=? ORDER BY tipo_direccion", id)
	fechas, _ := qAll(db, "SELECT * FROM cliente_fechas_importantes WHERE codigo_cliente=? ORDER BY fecha", id)
	historial, _ := qAll(db, `SELECT * FROM vw_historial_cliente_pedidos WHERE codigo_cliente=? ORDER BY fecha_pedido DESC`, id)

	data := map[string]any{
		"Active": "/clientes", "Nav": nav("/clientes"), "R": row,
		"Contactos": contactos, "Direcciones": direcciones,
		"Fechas": fechas, "Historial": historial,
	}
	a.render(w, r, "cliente_detail", data)
}

func (a *App) hClienteEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM clientes WHERE codigo_cliente=?", id)
	if err != nil {
		redirectMsg(w, r, "/clientes", "Cliente no encontrado", "danger")
		return
	}
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	paises, _ := opts(db, "SELECT codigo_iso2, nombre FROM paises ORDER BY nombre")
	trabajadores, _ := opts(db, `SELECT codigo_trabajador, nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
	data := map[string]any{
		"Active": "/clientes", "Nav": nav("/clientes"),
		"Monedas": monedas, "Paises": paises, "Trabajadores": trabajadores,
		"Mode": "editar", "C": row,
	}
	a.render(w, r, "cliente_form", data)
}

func (a *App) hClienteEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/clientes", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	moneda := f.Get("moneda_habitual")
	var monedaVal any
	if moneda == "" {
		monedaVal = nil
	} else {
		monedaVal = moneda
	}
	pais := f.Get("mercado_pais_destino")
	var paisVal any
	if pais == "" {
		paisVal = nil
	} else {
		paisVal = pais
	}
	responsable := f.Get("responsable_comercial_interno")
	var respVal any
	if responsable == "" {
		respVal = nil
	} else {
		respVal = responsable
	}
	_, err := db.Exec(`UPDATE clientes SET razon_social=?, nombre_comercial=?, ruc_tax_id=?, tipo_cliente=?, estado=?,
		mercado_pais_destino=?, moneda_habitual=?, condicion_pago=?, incoterm_habitual=?, canal_venta=?,
		requisitos_particulares=?, responsable_comercial_interno=?, observaciones=?
		WHERE codigo_cliente=?`,
		f.Get("razon_social"), f.Get("nombre_comercial"), f.Get("ruc_tax_id"),
		f.Get("tipo_cliente"), f.Get("estado"), paisVal, monedaVal,
		f.Get("condicion_pago"), f.Get("incoterm_habitual"), f.Get("canal_venta"),
		f.Get("requisitos_particulares"), respVal, f.Get("observaciones"), id)
	if err != nil {
		redirectMsg(w, r, "/clientes/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/clientes/"+id, "Cliente actualizado", "success")
}

func (a *App) hClienteDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var nPedidos, nProd, nCodigos int
	_ = db.QueryRow(`SELECT COUNT(*) FROM pedidos WHERE codigo_cliente=?`, id).Scan(&nPedidos)
	_ = db.QueryRow(`SELECT COUNT(*) FROM cliente_productos_interes WHERE codigo_cliente=?`, id).Scan(&nProd)
	_ = db.QueryRow(`SELECT COUNT(*) FROM producto_codigos_cliente WHERE codigo_cliente=?`, id).Scan(&nCodigos)
	if nPedidos > 0 || nProd > 0 || nCodigos > 0 {
		msg := "No se puede eliminar: tiene "
		parts := []string{}
		if nPedidos > 0 {
			parts = append(parts, itoa(nPedidos)+" pedido(s)")
		}
		if nProd > 0 {
			parts = append(parts, itoa(nProd)+" producto(s) de interés")
		}
		if nCodigos > 0 {
			parts = append(parts, itoa(nCodigos)+" código(s) de producto")
		}
		for i, p := range parts {
			if i > 0 {
				msg += ", "
			}
			msg += p
		}
		redirectMsg(w, r, "/clientes", msg, "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM cliente_contactos WHERE codigo_cliente=?`, id)
		tx.Exec(`DELETE FROM cliente_direcciones WHERE codigo_cliente=?`, id)
		tx.Exec(`DELETE FROM cliente_fechas_importantes WHERE codigo_cliente=?`, id)
		_, err = tx.Exec(`DELETE FROM clientes WHERE codigo_cliente=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/clientes", "Cliente eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/clientes", "No se pudo eliminar el cliente: "+err.Error(), "danger")
}
