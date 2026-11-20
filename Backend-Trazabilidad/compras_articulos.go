package main

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"regexp"
	"strings"
	"time"
)

const purchaseItemsDDL = `CREATE TABLE IF NOT EXISTS compra_articulos_detalle (
 id BIGSERIAL PRIMARY KEY,
 codigo_compra TEXT NOT NULL REFERENCES compras(codigo_compra) ON DELETE CASCADE,
 categoria TEXT NOT NULL,
 descripcion TEXT NOT NULL,
 cantidad NUMERIC(12,3) NOT NULL CHECK(cantidad>0),
 unidad_codigo TEXT NOT NULL REFERENCES unidades_medida(codigo),
 precio_unitario NUMERIC(12,2) NOT NULL CHECK(precio_unitario>=0));
 CREATE INDEX IF NOT EXISTS compra_articulos_compra_idx ON compra_articulos_detalle(codigo_compra);`

type purchaseItem struct{ Categoria, Descripcion, Cantidad, Unidad, Precio, Hilo string }

func purchaseItemsFromForm(f url.Values) ([]purchaseItem, error) {
	n := len(f["item_categoria"])
	if n > 100 {
		return nil, fmt.Errorf("Máximo 100 artículos por compra")
	}
	for _, key := range []string{"item_descripcion", "item_cantidad", "item_unidad", "item_precio", "item_hilo"} {
		if len(f[key]) != n {
			return nil, fmt.Errorf("El detalle de artículos está incompleto")
		}
	}
	lines := make([]purchaseItem, 0, n)
	for i := 0; i < n; i++ {
		line := purchaseItem{strings.TrimSpace(f["item_categoria"][i]), strings.TrimSpace(f["item_descripcion"][i]), strings.ReplaceAll(strings.TrimSpace(f["item_cantidad"][i]), ",", "."), f["item_unidad"][i], strings.ReplaceAll(strings.TrimSpace(f["item_precio"][i]), ",", "."), f["item_hilo"][i]}
		lines = append(lines, line)
	}
	for i, l := range lines {
		switch l.Categoria {
		case "HILOS", "MATERIA_PRIMA", "EQUIPOS", "HERRAMIENTAS", "INSUMOS", "EMPAQUES", "SERVICIOS", "OTRO":
		default:
			return lines, fmt.Errorf("Selecciona la categoría del artículo %d", i+1)
		}
		if l.Categoria == "HILOS" {
			if l.Hilo == "" {
				return lines, fmt.Errorf("Selecciona el hilo del artículo %d", i+1)
			}
		} else if l.Descripcion == "" || len([]rune(l.Descripcion)) > 300 {
			return lines, fmt.Errorf("Escribe el artículo %d (máximo 300 caracteres)", i+1)
		}
		if !regexp.MustCompile(`^[0-9]{1,9}(\.[0-9]{1,3})?$`).MatchString(l.Cantidad) || strings.Trim(l.Cantidad, "0.") == "" {
			return lines, fmt.Errorf("La cantidad del artículo %d debe ser positiva, con máximo 3 decimales", i+1)
		}
		if !regexp.MustCompile(`^[0-9]{1,10}(\.[0-9]{1,2})?$`).MatchString(l.Precio) {
			return lines, fmt.Errorf("Indica el precio unitario del artículo %d, con máximo 2 decimales", i+1)
		}
		if l.Unidad == "" {
			return lines, fmt.Errorf("Selecciona la unidad del artículo %d", i+1)
		}
	}
	return lines, nil
}

func (a *App) renderPurchaseItemsForm(w http.ResponseWriter, r *http.Request, mode string, row map[string]any, lines []purchaseItem, message string) {
	providers, _ := opts(a.db, "SELECT codigo_proveedor,razon_social_nombres FROM proveedores ORDER BY razon_social_nombres")
	currencies, _ := opts(a.db, "SELECT codigo,nombre FROM monedas ORDER BY codigo")
	units, _ := opts(a.db, "SELECT codigo,nombre FROM unidades_medida ORDER BY nombre")
	yarns, _ := qAll(a.db, "SELECT codigo_hilo,codigo_proveedor,nombre,medida_original,composicion FROM hilos_catalogo ORDER BY nombre,medida")
	code := strVal(row["codigo_compra"])
	var existing []map[string]any
	if mode == "nuevo" {
		code, _ = workerNextCode(a.db, "compras", "codigo_compra", "COM-")
	} else {
		existing, _, _ = a.compraMaterials(code)
	}
	returnTo := "/compras/nuevo"
	if mode == "editar" {
		returnTo = "/compras/" + url.PathEscape(code) + "/editar"
	}
	a.render(w, r, "compra_form", map[string]any{"Active": "/compras", "Nav": nav("/compras"), "Mode": mode, "R": row, "Codigo": code, "Proveedores": providers, "Monedas": currencies, "Unidades": units, "Hilos": yarns, "HilosJSON": mustJSON(yarns), "Articulos": lines, "HilosExistentes": existing, "FormError": message, "ReturnTo": returnTo})
}

func mustJSON(v any) string {
	b, err := json.Marshal(v)
	if err != nil {
		return "[]"
	}
	return string(b)
}

func (a *App) hCompraHilos(w http.ResponseWriter, r *http.Request) {
	provider := strings.TrimSpace(r.URL.Query().Get("proveedor"))
	if provider == "" {
		http.Error(w, "Selecciona un proveedor", http.StatusBadRequest)
		return
	}
	rows, err := qAll(a.db, `SELECT h.codigo_hilo,h.codigo_proveedor,h.nombre,h.medida_original,h.composicion,
		h.precio_catalogo_min_kg AS precio_min_kg
		FROM hilos_catalogo h JOIN proveedores p ON p.codigo_proveedor=h.codigo_proveedor
		WHERE h.codigo_proveedor=? AND p.estado='ACTIVO' ORDER BY h.nombre,h.medida`, provider)
	if err != nil {
		http.Error(w, "No se pudieron cargar los hilos", http.StatusInternalServerError)
		return
	}
	type yarnChoice struct {
		Code        string `json:"codigo_hilo"`
		Name        string `json:"nombre"`
		Measure     string `json:"medida_original"`
		Composition string `json:"composicion"`
		PriceMin    string `json:"precio_min_kg"`
	}
	choices := make([]yarnChoice, 0, len(rows))
	for _, row := range rows {
		choices = append(choices, yarnChoice{
			Code: strVal(row["codigo_hilo"]), Name: strVal(row["nombre"]),
			Measure: strVal(row["medida_original"]), Composition: strVal(row["composicion"]),
			PriceMin: strVal(row["precio_min_kg"]),
		})
	}
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	_ = json.NewEncoder(w).Encode(map[string]any{"hilos": choices})
}

func (a *App) savePurchaseItemsForm(w http.ResponseWriter, r *http.Request, isNew bool) {
	if err := r.ParseForm(); err != nil {
		http.Error(w, "Formulario inválido", 400)
		return
	}
	f := r.PostForm
	code := r.PathValue("id")
	mode := "editar"
	if isNew {
		mode = "nuevo"
	}
	lines, parseErr := purchaseItemsFromForm(f)
	row := map[string]any{"codigo_compra": code, "codigo_proveedor": f.Get("codigo_proveedor"), "fecha_compra": f.Get("fecha_compra"), "moneda_codigo": f.Get("moneda_codigo"), "estado": f.Get("estado"), "observaciones": f.Get("observaciones")}
	fail := func(message string) { a.renderPurchaseItemsForm(w, r, mode, row, lines, message) }
	if parseErr != nil {
		fail(parseErr.Error())
		return
	}
	if len(lines) > 0 && f.Get("moneda_codigo") == "" {
		fail("Selecciona la moneda de la compra")
		return
	}
	if f.Get("fecha_compra") != "" {
		if _, err := time.Parse("2006-01-02", f.Get("fecha_compra")); err != nil {
			fail("La fecha de compra no es válida")
			return
		}
	}
	switch f.Get("estado") {
	case "SOLICITADA", "PENDIENTE", "EN_ABASTECIMIENTO", "RECIBIDA", "CONCILIADA", "CERRADA", "CANCELADA":
	default:
		fail("Selecciona un estado válido")
		return
	}
	tx, err := a.db.Begin()
	if err != nil {
		fail("No se pudo iniciar el registro")
		return
	}
	// Roll back before rendering: a form render needs a free connection.
	abort := func(message string) { tx.Rollback(); fail(message) }
	defer tx.Rollback()
	if isNew {
		if _, err = tx.Exec("LOCK TABLE compras IN SHARE ROW EXCLUSIVE MODE"); err != nil {
			abort("No se pudo generar el código")
			return
		}
		code, err = workerNextCode(tx, "compras", "codigo_compra", "COM-")
		if err != nil {
			abort("No se pudo generar el código")
			return
		}
	} else {
		var provider, currency string
		if err = tx.QueryRow("SELECT codigo_proveedor,COALESCE(moneda_codigo,'') FROM compras WHERE codigo_compra=? FOR UPDATE", code).Scan(&provider, &currency); err != nil {
			tx.Rollback()
			http.NotFound(w, r)
			return
		}
		var count int
		if a.soa != nil {
			var receipts bool
			if err = tx.QueryRow(`SELECT EXISTS(SELECT 1 FROM soa_compra_recepciones WHERE codigo_compra=?)`, code).Scan(&receipts); err != nil {
				abort("No se pudo comprobar la sincronización")
				return
			}
			if receipts {
				abort("Esta compra tiene recepciones pendientes o confirmadas; no se reemplazan sus datos originales.")
				return
			}
		}
		if err = tx.QueryRow("SELECT count(*) FROM compra_materias_detalle WHERE codigo_compra=?", code).Scan(&count); err != nil {
			abort("No se pudieron comprobar los hilos existentes")
			return
		}
		if count > 0 && (provider != f.Get("codigo_proveedor") || currency != f.Get("moneda_codigo")) {
			abort("No cambies proveedor o moneda de una compra que ya tiene hilos registrados")
			return
		}
	}
	var valid bool
	if err = tx.QueryRow("SELECT EXISTS(SELECT 1 FROM proveedores WHERE codigo_proveedor=?)", f.Get("codigo_proveedor")).Scan(&valid); err != nil || !valid {
		abort("Selecciona un proveedor válido")
		return
	}
	for _, l := range lines {
		if err = tx.QueryRow("SELECT EXISTS(SELECT 1 FROM unidades_medida WHERE codigo=?)", l.Unidad).Scan(&valid); err != nil || !valid {
			abort("Selecciona una unidad válida")
			return
		}
		if l.Categoria == "HILOS" {
			if l.Unidad != "KG" || f.Get("moneda_codigo") != "USD" {
				abort("Los hilos del catálogo se compran en kg y dólares (USD)")
				return
			}
			if err = tx.QueryRow("SELECT EXISTS(SELECT 1 FROM hilos_catalogo WHERE codigo_hilo=? AND codigo_proveedor=?)", l.Hilo, f.Get("codigo_proveedor")).Scan(&valid); err != nil || !valid {
				abort("El hilo no pertenece al proveedor seleccionado")
				return
			}
			switch f.Get("estado") {
			case "RECIBIDA", "CONCILIADA", "CERRADA", "CANCELADA":
				abort("No se añaden hilos a una compra finalizada o cancelada")
				return
			}
		}
	}
	currency := nullableInventoryText(f.Get("moneda_codigo"))
	if isNew {
		_, err = tx.Exec(`INSERT INTO compras(codigo_compra,codigo_proveedor,fecha_compra,moneda_codigo,estado,observaciones) VALUES(?,?,COALESCE(NULLIF(?,'')::date,CURRENT_DATE),?,?,?)`, code, f.Get("codigo_proveedor"), f.Get("fecha_compra"), currency, f.Get("estado"), f.Get("observaciones"))
	} else {
		_, err = tx.Exec(`UPDATE compras SET codigo_proveedor=?,fecha_compra=COALESCE(NULLIF(?,'')::date,CURRENT_DATE),moneda_codigo=?,estado=?,observaciones=? WHERE codigo_compra=?`, f.Get("codigo_proveedor"), f.Get("fecha_compra"), currency, f.Get("estado"), f.Get("observaciones"), code)
	}
	if err != nil {
		abort("No se pudo guardar la compra. Revisa proveedor y moneda")
		return
	}
	if _, err = tx.Exec("DELETE FROM compra_articulos_detalle WHERE codigo_compra=?", code); err != nil {
		abort("No se pudo actualizar el detalle")
		return
	}
	for _, l := range lines {
		if l.Categoria == "HILOS" {
			_, err = tx.Exec("INSERT INTO compra_materias_detalle(codigo_compra,codigo_hilo,cantidad_kg,precio_kg) VALUES(?,?,?,?)", code, l.Hilo, l.Cantidad, l.Precio)
		} else {
			_, err = tx.Exec("INSERT INTO compra_articulos_detalle(codigo_compra,categoria,descripcion,cantidad,unidad_codigo,precio_unitario) VALUES(?,?,?,?,?,?)", code, l.Categoria, l.Descripcion, l.Cantidad, l.Unidad, l.Precio)
		}
		if err != nil {
			abort("No se pudieron guardar los artículos. No se modificó la compra")
			return
		}
	}
	if err = tx.Commit(); err != nil {
		fail("No se pudo confirmar la compra")
		return
	}
	redirectMsg(w, r, "/compras/"+code, "Compra guardada correctamente", "success")
}
