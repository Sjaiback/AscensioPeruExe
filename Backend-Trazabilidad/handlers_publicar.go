package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"mime/multipart"
	"net/http"
	"os"
	"strconv"
	"strings"
)

// hProductoPublicarForm muestra el formulario de publicación a la tienda.
// Trae los datos ya registrados en la ficha del producto para pre-rellenar
// los campos de la tienda (nombre, categoría, composición, ficha técnica,
// dimensiones, peso).
func (a *App) hProductoPublicarForm(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")

	row, err := qOne(db, `SELECT p.*, COALESCE(fp.nombre,'') AS familia_nombre
		FROM productos p
		LEFT JOIN familias_producto fp ON fp.codigo=p.familia_codigo
		WHERE p.codigo_producto=?`, id)
	if err != nil {
		redirectMsg(w, r, "/productos", "Producto no encontrado", "danger")
		return
	}
	composicion, _ := qAll(db, `SELECT pc.porcentaje, mp.nombre AS materia_nombre
		FROM producto_composicion pc
		LEFT JOIN materias_primas mp ON mp.codigo_materia=pc.codigo_materia
		WHERE pc.codigo_producto=? ORDER BY pc.porcentaje DESC`, id)
	ficha, _ := qOne(db, `SELECT ft.* FROM producto_ficha_tecnica ft WHERE ft.codigo_producto=?`, id)
	if ficha == nil {
		ficha = map[string]any{}
	}

	// composición → resumen legible ("Algodón Pima 70%, Lana 30%")
	var fibra, composicionTxt string
	parts := make([]string, 0, len(composicion))
	for _, c := range composicion {
		name := fmt.Sprint(c["materia_nombre"])
		pct := fmt.Sprint(c["porcentaje"])
		if name == "" && pct == "" {
			continue
		}
		parts = append(parts, strings.TrimSpace(name+" "+pct+"%"))
	}
	if calculated, err := a.garmentFibers(id); err == nil && len(calculated) > 0 {
		parts = parts[:0]
		for _, fiber := range calculated {
			parts = append(parts, fmt.Sprintf("%s %g%%", fiber.Name, fiber.Percent))
		}
	}
	composicionTxt = strings.Join(parts, ", ")
	fibra = composicionTxt

	nombre := fmt.Sprint(row["nombre_comercial"])
	categoria := fmt.Sprint(row["familia_nombre"])

	prevSlug, prevEstado := "", ""
	if pub, err := qOne(db, `SELECT slug_tienda, estado FROM producto_publicaciones WHERE codigo_producto=?`, id); err == nil && pub != nil {
		prevSlug = fmt.Sprint(pub["slug_tienda"])
		prevEstado = fmt.Sprint(pub["estado"])
	}
	stockComercial := 0.0
	_ = db.QueryRow(`SELECT COALESCE(unidades_disponibles,0) FROM stock_productos WHERE codigo_producto=?`, id).Scan(&stockComercial)
	costoMateriales, costoMaterialesMax, costoCompleto, _ := a.garmentMaterialCost(id)

	data := map[string]any{
		"Active":          "/productos",
		"Nav":             nav("/productos"),
		"P":               row,
		"Codigo":          id,
		"Nombre":          nombre,
		"Slug":            slugify(nombre),
		"Categoria":       categoria,
		"Sku":             fmt.Sprint(row["sku_interno"]),
		"Ficha":           ficha,
		"Fibra":           fibra,
		"Composicion":     composicionTxt,
		"PrevSlug":        prevSlug,
		"PrevEstado":      prevEstado,
		"StockComercial":  stockComercial,
		"CostoMateriales": costoMateriales, "CostoMaterialesMax": costoMaterialesMax, "CostoMaterialesCompleto": costoCompleto,
	}
	a.render(w, r, "producto_publicar", data)
}

// hProductoPublicarSave envía el formulario multipart (datos + foto) al
// endpoint de publicación del ecommerce y registra el resultado en el CRM.
func (a *App) hProductoPublicarSave(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")

	endpoint := os.Getenv("ELECTRONICA_PUBLISH_URL")
	token := os.Getenv("ELECTRONICA_PUBLISH_TOKEN")
	if endpoint == "" || token == "" {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id),
			"El puente a la tienda no está configurado (ELECTRONICA_PUBLISH_URL / ELECTRONICA_PUBLISH_TOKEN)", "danger")
		return
	}
	if !strings.HasSuffix(endpoint, "/api/v1/admin/products") {
		endpoint = strings.TrimRight(endpoint, "/") + "/api/v1/admin/products"
	}

	if err := r.ParseMultipartForm(20 << 20); err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "Formulario inválido", "danger")
		return
	}

	price, _ := strconv.ParseFloat(strings.TrimSpace(r.FormValue("price")), 64)
	stock, _ := strconv.Atoi(strings.TrimSpace(r.FormValue("stock")))
	if price <= 0 {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "El precio debe ser mayor a 0", "danger")
		return
	}

	// Reenvía el multipart recibido hacia el ecommerce con campos estables.
	var buf bytes.Buffer
	mw := multipart.NewWriter(&buf)
	fields := map[string]string{
		"slug":              strings.TrimSpace(r.FormValue("slug")),
		"name":              strings.TrimSpace(r.FormValue("name")),
		"category":          strings.TrimSpace(r.FormValue("category")),
		"summary":           strings.TrimSpace(r.FormValue("summary")),
		"fiber":             strings.TrimSpace(r.FormValue("fiber")),
		"composition":       strings.TrimSpace(r.FormValue("composition")),
		"colors":            strings.TrimSpace(r.FormValue("colors")),
		"sizes":             strings.TrimSpace(r.FormValue("sizes")),
		"dimensions":        strings.TrimSpace(r.FormValue("dimensions")),
		"care_instructions": strings.TrimSpace(r.FormValue("care_instructions")),
		"countries":         strings.TrimSpace(r.FormValue("countries")),
		"visibility":        strings.TrimSpace(r.FormValue("visibility")),
		"origin_country":    strings.TrimSpace(r.FormValue("origin_country")),
		"hs_code":           strings.TrimSpace(r.FormValue("hs_code")),
	}
	for k, v := range fields {
		if err := mw.WriteField(k, v); err != nil {
			redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "No se pudo preparar la solicitud", "danger")
			return
		}
	}
	numfields := map[string]int{"stock": stock, "weight_grams": atoiDef(r.FormValue("weight_grams"), 0),
		"minimum_order_qty": atoiDef(r.FormValue("minimum_order_qty"), 1),
		"lead_time_days":    atoiDef(r.FormValue("lead_time_days"), 0)}
	for k, v := range numfields {
		if err := mw.WriteField(k, strconv.Itoa(v)); err != nil {
			redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "No se pudo preparar la solicitud", "danger")
			return
		}
	}
	bools := map[string]bool{"featured": r.FormValue("featured") == "on",
		"export_enabled": r.FormValue("export_enabled") == "on"}
	for k, v := range bools {
		val := "0"
		if v {
			val = "1"
		}
		if err := mw.WriteField(k, val); err != nil {
			redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "No se pudo preparar la solicitud", "danger")
			return
		}
	}
	priceStr := strconv.FormatFloat(price, 'f', 2, 64)
	if err := mw.WriteField("price", priceStr); err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "No se pudo preparar la solicitud", "danger")
		return
	}

	if file, header, err := r.FormFile("image"); err == nil {
		part, werr := mw.CreateFormFile("image", header.Filename)
		if werr == nil {
			_, _ = io.Copy(part, file)
		}
		file.Close()
	}
	mw.Close()

	req, err := http.NewRequestWithContext(r.Context(), http.MethodPost, endpoint, &buf)
	if err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "No se pudo crear la solicitud", "danger")
		return
	}
	req.Header.Set("Content-Type", mw.FormDataContentType())
	req.Header.Set("X-Publish-Token", token)

	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), "No se pudo conectar con la tienda", "danger")
		return
	}
	defer resp.Body.Close()

	var outcome struct {
		OK     bool   `json:"ok"`
		Slug   string `json:"slug"`
		Action string `json:"action"`
		Error  string `json:"error"`
	}
	_ = json.NewDecoder(resp.Body).Decode(&outcome)
	if resp.StatusCode != http.StatusOK || !outcome.OK {
		msg := "La tienda rechazó la publicación"
		if outcome.Error != "" {
			msg += ": " + outcome.Error
		}
		redirectMsg(w, r, fmt.Sprintf("/productos/%s/publicar", id), msg, "danger")
		return
	}

	estado := "actualizado"
	if outcome.Action == "created" {
		estado = "publicado"
	}
	db := a.db
	_, err = db.Exec(`INSERT INTO producto_publicaciones
		(codigo_producto, slug_tienda, precio, estado, mensaje, publicado_el)
		VALUES (?,?,?,?,?,now())
		ON CONFLICT (codigo_producto) DO UPDATE SET
			slug_tienda=EXCLUDED.slug_tienda, precio=EXCLUDED.precio,
			estado=EXCLUDED.estado, mensaje=EXCLUDED.mensaje, publicado_el=now()`,
		id, outcome.Slug, price, estado, endpoint)
	if err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Publicado, pero no se pudo guardar el registro local", "warning")
		return
	}
	// El stock definido al publicar es el mismo saldo inicial/comercial que
	// maneja el ERP. Las reservas existentes se conservan.
	if _, err = db.Exec(`INSERT INTO stock_productos(codigo_producto,unidades_disponibles)
		VALUES(?,?) ON CONFLICT(codigo_producto) DO UPDATE SET
		unidades_disponibles=excluded.unidades_disponibles,actualizado_el=now()`, id, stock); err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Publicado, pero no se pudo sincronizar el stock del ERP", "warning")
		return
	}

	redirectMsg(w, r, fmt.Sprintf("/productos/%s", id),
		fmt.Sprintf("Prenda %s en la tienda: %s", estado, outcome.Slug), "success")
}

func atoiDef(s string, def int) int {
	if n, err := strconv.Atoi(strings.TrimSpace(s)); err == nil {
		return n
	}
	return def
}

// hProductoQuitarWeb oculta una prenda ya publicada de la tienda. Llama al
// endpoint DELETE del ecommerce (con el token M2M) y actualiza el registro
// local de ProductoPublicaciones a "retirado" para que el botón vuelva a ser
// "Publicar en tienda".
func (a *App) hProductoQuitarWeb(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")

	endpoint := os.Getenv("ELECTRONICA_PUBLISH_URL")
	token := os.Getenv("ELECTRONICA_PUBLISH_TOKEN")
	if endpoint == "" || token == "" {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id),
			"El puente a la tienda no está configurado (ELECTRONICA_PUBLISH_URL / ELECTRONICA_PUBLISH_TOKEN)", "danger")
		return
	}
	if strings.HasSuffix(endpoint, "/api/v1/admin/products") {
		endpoint = strings.TrimSuffix(endpoint, "/api/v1/admin/products")
	}
	endpoint = strings.TrimRight(endpoint, "/") + "/api/v1/admin/products/"

	db := a.db
	pub, err := qOne(db, `SELECT slug_tienda FROM producto_publicaciones WHERE codigo_producto=?`, id)
	if err != nil || pub == nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Este producto no está publicado en la tienda", "warning")
		return
	}
	slug := strings.TrimSpace(fmt.Sprint(pub["slug_tienda"]))
	if slug == "" {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Registro de publicación incompleto (sin slug)", "warning")
		return
	}

	req, err := http.NewRequestWithContext(r.Context(), http.MethodDelete, endpoint+slug, nil)
	if err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "No se pudo crear la solicitud", "danger")
		return
	}
	req.Header.Set("X-Publish-Token", token)

	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "No se pudo conectar con la tienda", "danger")
		return
	}
	defer resp.Body.Close()

	var outcome struct {
		OK    bool   `json:"ok"`
		Error string `json:"error"`
	}
	_ = json.NewDecoder(resp.Body).Decode(&outcome)

	switch {
	case resp.StatusCode == http.StatusNotFound:
		// La prenda ya no existe en la tienda: igual limpiamos el registro local.
		_, _ = db.Exec(`UPDATE producto_publicaciones SET estado='retirado' WHERE codigo_producto=?`, id)
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Prenda retirada de la tienda", "success")
		return
	case resp.StatusCode != http.StatusOK || !outcome.OK:
		msg := "La tienda rechazó la operación"
		if outcome.Error != "" {
			msg += ": " + outcome.Error
		}
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), msg, "danger")
		return
	}

	if _, err := db.Exec(`UPDATE producto_publicaciones SET estado='retirado' WHERE codigo_producto=?`, id); err != nil {
		redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Retirada de la tienda, pero no se pudo actualizar el registro local", "warning")
		return
	}
	redirectMsg(w, r, fmt.Sprintf("/productos/%s", id), "Prenda retirada de la tienda", "success")
}

func slugify(s string) string {
	s = strings.ToLower(strings.TrimSpace(s))
	var b strings.Builder
	lastDash := false
	for _, r := range s {
		if (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '-' {
			b.WriteRune(r)
			lastDash = false
			continue
		}
		if !lastDash && b.Len() > 0 {
			b.WriteRune('-')
			lastDash = true
		}
	}
	out := strings.Trim(b.String(), "-")
	if out == "" {
		return "prenda"
	}
	return out
}
