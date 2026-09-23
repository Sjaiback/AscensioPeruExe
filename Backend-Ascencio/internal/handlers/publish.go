package handlers

import (
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"

	"ascencio/backend/internal/store"
)

// HandlePublishProduct es el punto de entrada del puente CRM → ecommerce.
// El CRM (u otro emisor autorizado) sube una prenda en multipart con la foto;
// aquí se valida el token M2M, se guarda la imagen en STATIC_DIR/assets/uploads
// y se hace un upsert en `products` por slug. La tienda la muestra de inmediato.
//
// Solo se habilita cuando PUBLISH_TOKEN está configurado en el entorno del
// ecommerce; sin token la ruta responde 404 para no exponerla.
func (a *App) HandlePublishProduct(c *Ctx) {
	if a.CFG.PublishToken == "" {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "No encontrado."})
		return
	}
	if c.R.Header.Get("X-Publish-Token") != a.CFG.PublishToken {
		a.writeAPI(c.W, http.StatusUnauthorized, map[string]string{"error": "Token de publicación inválido."})
		return
	}
	if err := c.R.ParseMultipartForm(20 << 20); err != nil { // 20 MiB para la foto
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Formato de solicitud inválido."})
		return
	}

	str := func(name string) string {
		return strings.TrimSpace(c.R.FormValue(name))
	}
	strBool := func(name string) bool {
		v := strings.TrimSpace(c.R.FormValue(name))
		return v == "1" || v == "true" || v == "on"
	}
	toInt := func(name, def string) int {
		s := str(name)
		if s == "" {
			s = def
		}
		n := 0
		_, _ = fmt.Sscanf(s, "%d", &n)
		return n
	}

	p := &store.PublishedProduct{
		Slug:             str("slug"),
		Name:             str("name"),
		Category:         str("category"),
		Price:            0,
		Fiber:            str("fiber"),
		Summary:          str("summary"),
		Stock:            toInt("stock", "20"),
		Featured:         strBool("featured"),
		Active:           !strBool("inactive"),
		ExportEnabled:    strBool("export_enabled"),
		Countries:        str("countries"),
		Sku:              str("sku"),
		Composition:      str("composition"),
		Colors:           str("colors"),
		Sizes:            str("sizes"),
		Dimensions:       str("dimensions"),
		WeightGrams:      toInt("weight_grams", "0"),
		CareInstructions: str("care_instructions"),
		OriginCountry:    str("origin_country"),
		HsCode:           str("hs_code"),
		MinimumOrderQty:  toInt("minimum_order_qty", "1"),
		LeadTimeDays:     toInt("lead_time_days", "0"),
	}
	if _, err := fmt.Sscanf(str("price"), "%f", &p.Price); err != nil || p.Price < 0 {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Precio inválido."})
		return
	}
	if p.Slug == "" || p.Name == "" || p.Category == "" {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Faltan slug, name o category."})
		return
	}
	if p.Summary == "" {
		p.Summary = p.Name
	}

	// Foto (campo "image"): se guarda de forma persistente en assets/uploads
	imagePath := ""
	file, header, errFile := c.R.FormFile("image")
	switch {
	case errFile == nil:
		defer file.Close()
		ext := strings.ToLower(filepath.Ext(header.Filename))
		if ext == "" {
			ext = ".jpg"
		}
		uploadDir := filepath.Join(a.CFG.StaticDir, "assets", "uploads")
		if mkErr := os.MkdirAll(uploadDir, 0o755); mkErr != nil {
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo crear carpeta de subidas."})
			return
		}
		imagePath = fmt.Sprintf("assets/uploads/%s%s", p.Slug, ext)
		dst, err := os.Create(filepath.Join(uploadDir, p.Slug+ext))
		if err != nil {
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo guardar la imagen."})
			return
		}
		if _, err := io.Copy(dst, file); err != nil {
			dst.Close()
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo guardar la imagen."})
			return
		}
		dst.Close()
	case errors.Is(errFile, http.ErrMissingFile):
		// sin foto: permitimos publicar dejando la imagen anterior (upsert)
	default:
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Imagen inválida."})
		return
	}
	if imagePath != "" {
		p.Image = imagePath
	}

	id, created, err := a.Store.UpsertPublishedProduct(c.R.Context(), p)
	if err != nil {
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo publicar la prenda."})
		return
	}
	action := "updated"
	if created {
		action = "created"
	}
	imageURL := ""
	if p.Image != "" {
		imageURL = apiImagePath(p.Image)
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{
		"ok":     true,
		"id":     id,
		"slug":   p.Slug,
		"image":  imageURL,
		"action": action,
	})
}

// HandleUnpublishProduct quita una prenda publicada de la tienda
// (active=false). Mismo esquema de autorización que la publicación:
// requiere PUBLISH_TOKEN configurado y el header X-Publish-Token.
func (a *App) HandleUnpublishProduct(c *Ctx) {
	if a.CFG.PublishToken == "" {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "No encontrado."})
		return
	}
	if c.R.Header.Get("X-Publish-Token") != a.CFG.PublishToken {
		a.writeAPI(c.W, http.StatusUnauthorized, map[string]string{"error": "Token de publicación inválido."})
		return
	}
	slug := strings.TrimSpace(c.R.PathValue("slug"))
	if slug == "" {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Falta el slug."})
		return
	}
	if err := a.Store.UnpublishProduct(c.R.Context(), slug); err != nil {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "La prenda no está publicada."})
		return
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{"ok": true, "slug": slug, "action": "unpublished"})
}