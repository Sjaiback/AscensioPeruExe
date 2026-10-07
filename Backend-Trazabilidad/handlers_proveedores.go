package main

import (
	"net/http"
)

func (a *App) hProveedoresList(w http.ResponseWriter, r *http.Request) {
	db := a.db
	buscar := r.URL.Query().Get("buscar")
	sqlStr := `SELECT p.codigo_proveedor, p.razon_social_nombres, p.ruc_documento, p.tipo_proveedor,
		p.estado, p.fecha_registro, p.nivel_criticidad,
		COALESCE((SELECT pc.nombre FROM proveedor_contactos pc WHERE pc.codigo_proveedor=p.codigo_proveedor AND pc.es_principal=1 LIMIT 1),'') AS contacto_principal,
		COALESCE((SELECT pd.ciudad FROM proveedor_direcciones pd WHERE pd.codigo_proveedor=p.codigo_proveedor AND pd.es_principal=1 LIMIT 1),'') AS ciudad_principal
		FROM proveedores p`
	args := []any{}
	if buscar != "" {
		sqlStr += ` WHERE p.codigo_proveedor LIKE ? OR p.razon_social_nombres LIKE ? OR p.ruc_documento LIKE ? OR lower(p.tipo_proveedor) LIKE ?`
		b := "%" + buscar + "%"
		args = append(args, b, b, b, "%"+lowerStr(buscar)+"%")
	}
	sqlStr += ` ORDER BY p.codigo_proveedor LIMIT 100`
	rows, err := qAll(db, sqlStr, args...)
	if err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	data := map[string]any{
		"Active": "/proveedores", "Nav": nav("/proveedores"), "Rows": rows, "Buscar": buscar,
	}
	a.render(w, r, "proveedores_list", data)
}

func (a *App) hProveedorNuevoForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	codigo, _ := nextCode(db, "proveedores", "codigo_proveedor", "PRV-")
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	data := map[string]any{
		"Active": "/proveedores", "Nav": nav("/proveedores"),
		"Codigo": codigo, "Monedas": monedas, "Mode": "nuevo",
		"P": map[string]any{},
	}
	a.render(w, r, "proveedor_form", data)
}

func (a *App) hProveedorNuevoSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/proveedores", "Error de formulario", "danger")
		return
	}
	f := r.PostForm
	codigo := f.Get("codigo_proveedor")
	if codigo == "" {
		codigo, _ = nextCode(db, "proveedores", "codigo_proveedor", "PRV-")
	}
	moneda := f.Get("moneda_codigo")
	var monedaVal any
	if moneda == "" {
		monedaVal = nil
	} else {
		monedaVal = moneda
	}
	tx, err := db.Begin()
	if err != nil {
		redirectMsg(w, r, "/proveedores", "Error: "+err.Error(), "danger")
		return
	}
	_, err = tx.Exec(`INSERT INTO proveedores(codigo_proveedor,razon_social_nombres,ruc_documento,tipo_proveedor,estado,fecha_registro,moneda_codigo,condiciones_compra,plazo_entrega_dias,forma_pago_pactada,incoterm,nivel_criticidad,observaciones)
		VALUES (?,?,?,COALESCE(NULLIF(?,''),'OTRO'),?,COALESCE(NULLIF(?,'')::date,CURRENT_DATE),?,?,?,?,?,?,?)`,
		codigo, f.Get("razon_social_nombres"), nullableInventoryText(f.Get("ruc_documento")), f.Get("tipo_proveedor"),
		f.Get("estado"), f.Get("fecha_registro"), monedaVal, f.Get("condiciones_compra"),
		parseFloatOpt(f.Get("plazo_entrega_dias")), nil, nil,
		nullableInventoryText(f.Get("nivel_criticidad")), f.Get("observaciones"))
	if err != nil {
		tx.Rollback()
		redirectMsg(w, r, "/proveedores/nuevo", "Error al guardar proveedor: "+err.Error(), "danger")
		return
	}
	if err := tx.Commit(); err != nil {
		redirectMsg(w, r, "/proveedores", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/proveedores/"+codigo, "Proveedor creado correctamente", "success")
}

func (a *App) hProveedorDetail(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, `SELECT p.*, COALESCE(m.nombre,'') AS moneda_nombre
		FROM proveedores p
		LEFT JOIN monedas m ON m.codigo=p.moneda_codigo
		WHERE p.codigo_proveedor=?`, id)
	if err != nil {
		redirectMsg(w, r, "/proveedores", "Proveedor no encontrado", "danger")
		return
	}
	contactos, _ := qAll(db, "SELECT * FROM proveedor_contactos WHERE codigo_proveedor=? ORDER BY es_principal DESC", id)
	direcciones, _ := qAll(db, "SELECT * FROM proveedor_direcciones WHERE codigo_proveedor=? ORDER BY es_principal DESC", id)
	certificados, _ := qAll(db, `SELECT pc.numero_certificado, pc.fecha_emision, pc.fecha_vencimiento, pc.ubicacion_documento,
		COALESCE(c.nombre,'') AS certificado_nombre
		FROM proveedor_certificados pc
		LEFT JOIN certificados c ON c.id_certificado=pc.id_certificado
		WHERE pc.codigo_proveedor=? ORDER BY pc.fecha_vencimiento DESC`, id)
	productos, _ := qAll(db, `SELECT pp.codigo_producto, p.nombre_comercial
		FROM proveedor_productos pp
		JOIN productos p ON p.codigo_producto=pp.codigo_producto
		WHERE pp.codigo_proveedor=? ORDER BY p.nombre_comercial`, id)

	data := map[string]any{
		"Active": "/proveedores", "Nav": nav("/proveedores"), "R": row,
		"Contactos": contactos, "Direcciones": direcciones,
		"Certificados": certificados, "Productos": productos,
	}
	data["Fiscal"], _ = qOne(db, `SELECT * FROM proveedor_datos_fiscales WHERE codigo_proveedor=?`, id)
	a.render(w, r, "proveedor_detail", data)
}

func (a *App) hProveedorEditForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	row, err := qOne(db, "SELECT * FROM proveedores WHERE codigo_proveedor=?", id)
	if err != nil {
		redirectMsg(w, r, "/proveedores", "Proveedor no encontrado", "danger")
		return
	}
	monedas, _ := opts(db, "SELECT codigo, nombre FROM monedas ORDER BY codigo")
	data := map[string]any{
		"Active": "/proveedores", "Nav": nav("/proveedores"),
		"Monedas": monedas, "Mode": "editar", "P": row,
	}
	a.render(w, r, "proveedor_form", data)
}

func (a *App) hProveedorEditSave(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		redirectMsg(w, r, "/proveedores", "Error de formulario", "danger")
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
	_, err := db.Exec(`UPDATE proveedores SET razon_social_nombres=?, ruc_documento=?, tipo_proveedor=?, estado=?,
		moneda_codigo=?, condiciones_compra=?, plazo_entrega_dias=?, nivel_criticidad=?, observaciones=?
		WHERE codigo_proveedor=?`,
		f.Get("razon_social_nombres"), f.Get("ruc_documento"), f.Get("tipo_proveedor"), f.Get("estado"),
		monedaVal, f.Get("condiciones_compra"), parseFloatOpt(f.Get("plazo_entrega_dias")),
		nullableInventoryText(f.Get("nivel_criticidad")), f.Get("observaciones"), id)
	if err != nil {
		redirectMsg(w, r, "/proveedores/"+id+"/editar", "Error: "+err.Error(), "danger")
		return
	}
	redirectMsg(w, r, "/proveedores/"+id, "Proveedor actualizado", "success")
}

func (a *App) hProveedorDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var nCompras, nLotes, nProd int
	_ = db.QueryRow(`SELECT COUNT(*) FROM compras WHERE codigo_proveedor=?`, id).Scan(&nCompras)
	_ = db.QueryRow(`SELECT COUNT(*) FROM lote_proveedores WHERE codigo_proveedor=?`, id).Scan(&nLotes)
	_ = db.QueryRow(`SELECT COUNT(*) FROM proveedor_productos WHERE codigo_proveedor=?`, id).Scan(&nProd)
	if nCompras > 0 || nLotes > 0 || nProd > 0 {
		msg := "No se puede eliminar: tiene "
		parts := []string{}
		if nCompras > 0 {
			parts = append(parts, itoa(nCompras)+" compra(s)")
		}
		if nLotes > 0 {
			parts = append(parts, itoa(nLotes)+" lote(s)")
		}
		if nProd > 0 {
			parts = append(parts, itoa(nProd)+" producto(s)")
		}
		for i, p := range parts {
			if i > 0 {
				msg += ", "
			}
			msg += p
		}
		redirectMsg(w, r, "/proveedores", msg, "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM proveedor_contactos WHERE codigo_proveedor=?`, id)
		tx.Exec(`DELETE FROM proveedor_direcciones WHERE codigo_proveedor=?`, id)
		tx.Exec(`DELETE FROM proveedor_certificados WHERE codigo_proveedor=?`, id)
		_, err = tx.Exec(`DELETE FROM proveedores WHERE codigo_proveedor=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/proveedores", "Proveedor eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/proveedores", "No se pudo eliminar el proveedor: "+err.Error(), "danger")
}
