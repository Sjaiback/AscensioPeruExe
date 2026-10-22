package main

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"math"
	"net/http"
	"strconv"
	"strings"
)

func inventoryToken() string {
	b := make([]byte, 16)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}

func nullableInventoryText(s string) any {
	if strings.TrimSpace(s) == "" {
		return nil
	}
	return strings.TrimSpace(s)
}

func (a *App) hCompraMateriaForm(w http.ResponseWriter, r *http.Request) {
	code := r.PathValue("id")
	row, err := qOne(a.db, `SELECT c.*,p.razon_social_nombres AS proveedor FROM compras c JOIN proveedores p ON p.codigo_proveedor=c.codigo_proveedor WHERE c.codigo_compra=?`, code)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	lines, yarns, err := a.compraMaterials(code)
	if err != nil {
		http.Error(w, "No se pudieron cargar los hilos de la compra", 500)
		return
	}
	locations, err := a.referenceOptions(r, "inventario/referencias/ubicaciones")
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	var receipts []map[string]any
	if a.soa != nil {
		receipts, err = a.purchaseReceiptStatus(code)
		if err != nil {
			http.Error(w, "No se pudo consultar la sincronización", 503)
			return
		}
	}
	state := strVal(row["estado"])
	canReceive := state != "CANCELADA" && state != "CERRADA" && state != "CONCILIADA"
	a.render(w, r, "compra_materias", map[string]any{"Active": "/compras", "Nav": nav("/compras"), "R": row, "Lineas": lines, "Hilos": yarns, "Ubicaciones": locations, "RecepcionesSOA": receipts, "PuedeAgregar": canReceive && state != "RECIBIDA", "PuedeRecibir": canReceive})
}

func parseKg(value string) (float64, error) {
	n, err := strconv.ParseFloat(strings.TrimSpace(value), 64)
	if err != nil || math.IsNaN(n) || math.IsInf(n, 0) || n <= 0 || n > 99999999999 || math.Abs(n*1000-math.Round(n*1000)) > .00001 {
		return 0, fmt.Errorf("indica una cantidad positiva en kg, con máximo tres decimales")
	}
	return n, nil
}

const hiloStockSQL = `SELECT h.*,p.razon_social_nombres AS proveedor,p.moneda_codigo,
	    COALESCE(s.stock,0)*1000 AS stock_gramos,COALESCE(s.disponible,0)*1000 AS disponible_gramos
    FROM hilos_catalogo h JOIN proveedores p ON p.codigo_proveedor=h.codigo_proveedor
    LEFT JOIN (SELECT l.codigo_materia,SUM(e.stock_actual) AS stock,
       SUM(CASE WHEN l.estado='DISPONIBLE' THEN e.stock_actual ELSE 0 END) AS disponible
       FROM lotes l JOIN vw_existencias e ON e.codigo_lote=l.codigo_lote
       WHERE l.tipo_lote='MATERIA_PRIMA' AND l.unidad_codigo='KG' GROUP BY l.codigo_materia) s ON s.codigo_materia=h.codigo_hilo`

func (a *App) hInventario(w http.ResponseWriter, r *http.Request) {
	query, provider := strings.TrimSpace(r.URL.Query().Get("buscar")), r.URL.Query().Get("proveedor")
	rows, err := qAll(a.db, hiloStockSQL+` WHERE (?='' OR h.codigo_proveedor=?) AND (?='' OR h.nombre ILIKE ? OR h.composicion ILIKE ? OR h.medida ILIKE ?) ORDER BY proveedor,h.nombre,h.medida`, provider, provider, query, "%"+query+"%", "%"+query+"%", "%"+query+"%")
	if err != nil {
		http.Error(w, "No se pudo cargar el inventario", 500)
		return
	}
	providers, _ := opts(a.db, `SELECT DISTINCT p.codigo_proveedor,p.razon_social_nombres FROM proveedores p JOIN hilos_catalogo h ON h.codigo_proveedor=p.codigo_proveedor ORDER BY p.razon_social_nombres`)
	summary, _ := qOne(a.db, `SELECT COUNT(*) AS variantes,COUNT(DISTINCT (codigo_proveedor,nombre)) AS hilos FROM hilos_catalogo`)
	stock, _ := qOne(a.db, `SELECT COALESCE(SUM(e.stock_actual),0)*1000 AS gramos FROM vw_existencias e JOIN hilos_catalogo h ON h.codigo_hilo=e.codigo_materia WHERE e.unidad='KG'`)
	a.render(w, r, "inventario_list", map[string]any{"Active": "/inventario", "Nav": nav("/inventario"), "Rows": rows, "Proveedores": providers, "Proveedor": provider, "Buscar": query, "Resumen": summary, "Stock": stock})
}

func (a *App) hHiloDetail(w http.ResponseWriter, r *http.Request) {
	code := r.PathValue("id")
	hilo, err := qOne(a.db, hiloStockSQL+` WHERE h.codigo_hilo=?`, code)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	fibers, _ := qAll(a.db, `SELECT f->>'name' AS nombre,f->>'percent' AS porcentaje FROM hilos_catalogo h CROSS JOIN LATERAL jsonb_array_elements(h.fibras) f WHERE h.codigo_hilo=?`, code)
	lots, _ := qAll(a.db, `SELECT l.codigo_lote,l.estado,l.fecha_produccion_recepcion,e.codigo_ubicacion,e.stock_actual,e.stock_actual*1000 AS stock_gramos,
       u.nombre AS ubicacion,COALESCE(d.color,'') AS color,COALESCE(d.lote_proveedor,'') AS lote_proveedor,
       c.codigo_compra,d.precio_kg,d.moneda
       FROM lotes l JOIN vw_existencias e ON e.codigo_lote=l.codigo_lote
       JOIN ubicaciones_inventario u ON u.codigo_ubicacion=e.codigo_ubicacion
       LEFT JOIN hilo_lote_detalle d ON d.codigo_lote=l.codigo_lote
       LEFT JOIN compra_materias_detalle c ON c.id=d.compra_item
       WHERE l.codigo_materia=? AND l.unidad_codigo='KG' ORDER BY l.fecha_produccion_recepcion DESC`, code)
	movements, _ := qAll(a.db, `SELECT mv.*,mv.cantidad*1000 AS cantidad_gramos,u.nombre AS ubicacion FROM movimientos_inventario mv JOIN lotes l ON l.codigo_lote=mv.codigo_lote JOIN ubicaciones_inventario u ON u.codigo_ubicacion=mv.codigo_ubicacion WHERE l.codigo_materia=? ORDER BY mv.fecha_hora DESC,mv.id_movimiento DESC LIMIT 100`, code)
	a.render(w, r, "inventario_detail", map[string]any{"Active": "/inventario", "Nav": nav("/inventario"), "H": hilo, "Fibras": fibers, "Lotes": lots, "Movimientos": movements})
}

func (a *App) compraMaterials(code string) ([]map[string]any, []Opt, error) {
	rows, err := qAll(a.db, `SELECT d.*,h.nombre,h.medida_original,h.composicion,
        d.cantidad_kg-d.recibido_kg AS pendiente_kg,d.cantidad_kg*d.precio_kg AS subtotal
        FROM compra_materias_detalle d JOIN hilos_catalogo h ON h.codigo_hilo=d.codigo_hilo WHERE d.codigo_compra=? ORDER BY d.id`, code)
	yarns, e := opts(a.db, `SELECT h.codigo_hilo,h.nombre||' · '||h.medida_original||' · '||h.composicion FROM hilos_catalogo h JOIN compras c ON c.codigo_proveedor=h.codigo_proveedor WHERE c.codigo_compra=? ORDER BY h.nombre,h.medida`, code)
	if err == nil {
		err = e
	}
	if a.soa != nil && err == nil {
		pending, e := qAll(a.db, `SELECT compra_item,COALESCE(SUM(cantidad_kg),0) AS kg FROM soa_compra_recepciones WHERE codigo_compra=? AND estado IN ('PENDIENTE','REVISION') GROUP BY compra_item`, code)
		if e != nil {
			return nil, nil, e
		}
		for _, row := range rows {
			for _, receipt := range pending {
				if strVal(row["id"]) == strVal(receipt["compra_item"]) {
					left, _ := strconv.ParseFloat(strVal(row["pendiente_kg"]), 64)
					reserved, _ := strconv.ParseFloat(strVal(receipt["kg"]), 64)
					row["pendiente_kg"] = fmt.Sprintf("%.3f", math.Max(0, left-reserved))
				}
			}
		}
	}
	for _, row := range rows {
		row["recepcion_token"] = inventoryToken()
		n, _ := strconv.ParseFloat(strVal(row["pendiente_kg"]), 64)
		row["pendiente"] = n > 0
	}
	return rows, yarns, err
}

func (a *App) hCompraMateriaAdd(w http.ResponseWriter, r *http.Request) {
	code := r.PathValue("id")
	dest := "/compras/" + code
	fail := func(msg string) { redirectMsg(w, r, dest, msg, "danger") }
	if err := r.ParseForm(); err != nil {
		fail("Formulario inválido")
		return
	}
	kg, err := parseKg(r.FormValue("cantidad_kg"))
	if err != nil {
		fail(err.Error())
		return
	}
	var price any
	if s := strings.TrimSpace(r.FormValue("precio_kg")); s != "" {
		n, e := strconv.ParseFloat(s, 64)
		if e != nil || math.IsNaN(n) || math.IsInf(n, 0) || n < 0 || n > 999999999 {
			fail("Precio por kg inválido")
			return
		}
		price = n
	}
	tx, err := a.db.Begin()
	if err != nil {
		fail("No se pudo iniciar el registro")
		return
	}
	defer tx.Rollback()
	var provider, state, currency string
	if err = tx.QueryRow(`SELECT codigo_proveedor,estado,COALESCE(moneda_codigo,'') FROM compras WHERE codigo_compra=? FOR UPDATE`, code).Scan(&provider, &state, &currency); err != nil {
		fail("Compra no encontrada")
		return
	}
	if state == "CANCELADA" || state == "CERRADA" || state == "CONCILIADA" || state == "RECIBIDA" {
		fail("No se añaden hilos a una compra finalizada o cancelada")
		return
	}
	var valid bool
	if err = tx.QueryRow(`SELECT EXISTS(SELECT 1 FROM hilos_catalogo WHERE codigo_hilo=? AND codigo_proveedor=?)`, r.FormValue("codigo_hilo"), provider).Scan(&valid); err != nil || !valid {
		fail("El hilo no pertenece al proveedor de esta compra")
		return
	}
	if currency != "USD" {
		fail("Los hilos de Inca Tops y Michell se compran en USD. Selecciona esa moneda primero.")
		return
	}
	if _, err = tx.Exec(`INSERT INTO compra_materias_detalle(codigo_compra,codigo_hilo,cantidad_kg,precio_kg) VALUES (?,?,?,?)`, code, r.FormValue("codigo_hilo"), kg, price); err != nil {
		fail("No se pudo registrar el hilo")
		return
	}
	if err = tx.Commit(); err != nil {
		fail("No se pudo guardar")
		return
	}
	redirectMsg(w, r, dest, "Hilo añadido. El stock aumentará al registrar su recepción, no al crear la compra.", "success")
}

func (a *App) hCompraMateriaReceive(w http.ResponseWriter, r *http.Request) {
	if a.soa != nil {
		a.hSOACompraReceive(w, r)
		return
	}
	code := r.PathValue("id")
	dest := "/compras/" + code
	fail := func(msg string) { redirectMsg(w, r, dest, msg, "danger") }
	if err := r.ParseForm(); err != nil {
		fail("Formulario inválido")
		return
	}
	kg, err := parseKg(r.FormValue("cantidad_kg"))
	if err != nil {
		fail(err.Error())
		return
	}
	token := r.FormValue("recepcion_token")
	b, err := hex.DecodeString(token)
	if err != nil || len(b) != 16 {
		fail("Recarga la compra antes de recibir")
		return
	}
	lot := "LOT-MP-" + token
	tx, err := a.db.Begin()
	if err != nil {
		fail("No se pudo iniciar la recepción")
		return
	}
	defer tx.Rollback()
	var provider, state, currency string
	if err = tx.QueryRow(`SELECT codigo_proveedor,estado,COALESCE(moneda_codigo,'') FROM compras WHERE codigo_compra=? FOR UPDATE`, code).Scan(&provider, &state, &currency); err != nil {
		fail("Compra no encontrada")
		return
	}
	var exists bool
	if err = tx.QueryRow(`SELECT EXISTS(SELECT 1 FROM lotes WHERE codigo_lote=?)`, lot).Scan(&exists); err != nil {
		fail("No se pudo comprobar la recepción")
		return
	}
	if exists {
		redirectMsg(w, r, dest, "Esta recepción ya fue registrada; no se duplicó el stock.", "info")
		return
	}
	if state == "CANCELADA" || state == "CERRADA" || state == "CONCILIADA" {
		fail("Esta compra no admite recepciones")
		return
	}
	if currency != "USD" {
		fail("La moneda debe ser USD para estos proveedores")
		return
	}
	var hilo string
	var ordered, received float64
	var price any
	if err = tx.QueryRow(`SELECT codigo_hilo,cantidad_kg,recibido_kg,precio_kg FROM compra_materias_detalle WHERE id=? AND codigo_compra=? FOR UPDATE`, r.PathValue("item"), code).Scan(&hilo, &ordered, &received, &price); err != nil {
		fail("Línea de compra no encontrada")
		return
	}
	if kg > ordered-received+.000001 {
		fail("La recepción supera los kg pendientes de esta línea")
		return
	}
	location := r.FormValue("codigo_ubicacion")
	if location == "" {
		location = "MP-PRINCIPAL"
	}
	checks := []struct {
		sql  string
		args []any
	}{
		{`INSERT INTO lotes(codigo_lote,tipo_lote,codigo_materia,fecha_produccion_recepcion,cantidad_inicial,unidad_codigo,estado) VALUES (?,'MATERIA_PRIMA',?,now(),?,'KG','DISPONIBLE')`, []any{lot, hilo, kg}},
		{`INSERT INTO inventario_saldos_iniciales(codigo_lote,codigo_ubicacion,cantidad_inicial,unidad_codigo) VALUES (?,?,0,'KG')`, []any{lot, location}},
		{`INSERT INTO lote_proveedores(codigo_lote,codigo_proveedor) VALUES (?,?)`, []any{lot, provider}},
		{`INSERT INTO hilo_lote_detalle(codigo_lote,color,lote_proveedor,compra_item,precio_kg,moneda) VALUES (?,?,?,?,?,'USD')`, []any{lot, strings.TrimSpace(r.FormValue("color")), strings.TrimSpace(r.FormValue("lote_proveedor")), r.PathValue("item"), price}},
		{`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,referencia) VALUES (now(),'RECEPCION_COMPRA','ENTRADA',?,?,?,'KG',?)`, []any{lot, location, kg, code}},
		{`INSERT INTO abastecimientos(fecha,codigo_proveedor,lote_origen,cantidad,unidad_codigo,codigo_compra,estado) VALUES (current_date,?,?,?,'KG',?,'RECIBIDO')`, []any{provider, lot, kg, code}},
		{`UPDATE compra_materias_detalle SET recibido_kg=recibido_kg+? WHERE id=?`, []any{kg, r.PathValue("item")}},
	}
	for _, c := range checks {
		if _, err = tx.Exec(c.sql, c.args...); err != nil {
			fail("No se pudo guardar la recepción. Comprueba la ubicación e inténtalo otra vez.")
			return
		}
	}
	if _, err = tx.Exec(`UPDATE compras SET estado=CASE WHEN EXISTS(SELECT 1 FROM compra_materias_detalle WHERE codigo_compra=? AND recibido_kg<cantidad_kg) THEN 'EN_ABASTECIMIENTO' ELSE 'RECIBIDA' END WHERE codigo_compra=?`, code, code); err != nil {
		fail("No se pudo actualizar la compra")
		return
	}
	if err = tx.Commit(); err != nil {
		fail("No se pudo confirmar la recepción")
		return
	}
	redirectMsg(w, r, dest, fmt.Sprintf("Recepción registrada: %.3f kg. Lote y entrada de inventario creados.", kg), "success")
}

func (a *App) hHiloSalida(w http.ResponseWriter, r *http.Request) {
	dest := "/inventario"
	fail := func(msg string) { redirectMsg(w, r, dest, msg, "danger") }
	if err := r.ParseForm(); err != nil {
		fail("Formulario inválido")
		return
	}
	kg, err := parseKg(r.FormValue("cantidad_kg"))
	if err != nil {
		fail(err.Error())
		return
	}
	reference := strings.TrimSpace(r.FormValue("referencia"))
	if reference == "" {
		fail("Indica el motivo o referencia de la salida")
		return
	}
	tx, err := a.db.Begin()
	if err != nil {
		fail("No se pudo iniciar la salida")
		return
	}
	defer tx.Rollback()
	var hilo, state string
	if err = tx.QueryRow(`SELECT l.codigo_materia,l.estado FROM lotes l JOIN hilos_catalogo h ON h.codigo_hilo=l.codigo_materia WHERE l.codigo_lote=? AND l.unidad_codigo='KG' FOR UPDATE OF l`, r.PathValue("id")).Scan(&hilo, &state); err != nil {
		fail("Lote no encontrado")
		return
	}
	dest = "/inventario/" + hilo
	if state != "DISPONIBLE" {
		fail("Solo se permiten salidas de lotes disponibles")
		return
	}
	var stock float64
	if err = tx.QueryRow(`SELECT stock_actual FROM vw_existencias WHERE codigo_lote=? AND codigo_ubicacion=?`, r.PathValue("id"), r.FormValue("codigo_ubicacion")).Scan(&stock); err != nil || kg > stock+.000001 {
		fail("La salida supera el stock de esta ubicación")
		return
	}
	if _, err = tx.Exec(`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,referencia) VALUES (now(),'CONSUMO_MATERIA_PRIMA','SALIDA',?,?,?,'KG',?)`, r.PathValue("id"), r.FormValue("codigo_ubicacion"), kg, reference); err != nil {
		fail("No se pudo registrar la salida")
		return
	}
	if err = tx.Commit(); err != nil {
		fail("No se pudo guardar la salida")
		return
	}
	redirectMsg(w, r, dest, "Salida registrada. Las existencias se actualizaron.", "success")
}
