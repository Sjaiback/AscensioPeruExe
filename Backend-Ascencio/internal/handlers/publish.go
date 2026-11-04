package handlers

import (
	"crypto/subtle"
	"errors"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"

	"ascencio/backend/internal/store"
)

const (
	maxPublishImageBytes = 8 << 20  // 8 MiB por foto
	maxPublishBodyBytes  = 12 << 20 // margen para el resto del formulario
)

// Un slug seguro solo usa minúsculas, números y guiones: nunca puede escapar de
// assets/uploads ni colisionar con rutas del servidor.
var publishSlugPattern = regexp.MustCompile(`^[a-z0-9]+(?:-[a-z0-9]+)*$`)

// Solo formatos raster: SVG y HTML se sirven desde /assets y permitirían XSS.
var publishImageTypes = map[string]string{
	"image/jpeg": ".jpg",
	"image/png":  ".png",
	"image/webp": ".webp",
	"image/gif":  ".gif",
}

// publishAuthorized valida el token M2M en tiempo constante. Devuelve false y
// ya ha escrito la respuesta cuando la petición no está autorizada.
func (a *App) publishAuthorized(c *Ctx) bool {
	if a.CFG.PublishToken == "" {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "No encontrado."})
		return false
	}
	provided := c.R.Header.Get("X-Publish-Token")
	if subtle.ConstantTimeCompare([]byte(provided), []byte(a.CFG.PublishToken)) != 1 {
		a.writeAPI(c.W, http.StatusUnauthorized, map[string]string{"error": "Token de publicación inválido."})
		return false
	}
	return true
}

// HandlePublishProduct es el punto de entrada del puente CRM → ecommerce.
// El CRM (u otro emisor autorizado) sube una prenda en multipart con la foto;
// aquí se valida el token M2M, se guarda la imagen en STATIC_DIR/assets/uploads
// y se hace un upsert en `products` por slug. La tienda la muestra de inmediato.
//
// Solo se habilita cuando PUBLISH_TOKEN está configurado en el entorno del
// ecommerce; sin token la ruta responde 404 para no exponerla.
func (a *App) HandlePublishProduct(c *Ctx) {
	if !a.publishAuthorized(c) {
		return
	}
	c.R.Body = http.MaxBytesReader(c.W, c.R.Body, maxPublishBodyBytes)
	if err := c.R.ParseMultipartForm(maxPublishImageBytes); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Formato de solicitud inválido o imagen demasiado grande."})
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
		n, err := strconv.Atoi(s)
		if err != nil {
			return 0
		}
		return n
	}

	p := &store.PublishedProduct{
		Slug:             strings.ToLower(str("slug")),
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
	price, err := strconv.ParseFloat(str("price"), 64)
	if err != nil || price < 0 {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Precio inválido."})
		return
	}
	p.Price = price
	if len(p.Slug) > 120 || !publishSlugPattern.MatchString(p.Slug) {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "El slug debe usar minúsculas, números y guiones (máx. 120)."})
		return
	}
	if p.Name == "" || p.Category == "" {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Faltan name o category."})
		return
	}
	if len(p.Name) > 200 || len(p.Category) > 120 {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Nombre o categoría demasiado largos."})
		return
	}
	if p.Summary == "" {
		p.Summary = p.Name
	}

	// Foto (campo "image"): se guarda de forma persistente en assets/uploads.
	// La extensión se deduce del contenido real, nunca del nombre enviado.
	imagePath := ""
	file, _, errFile := c.R.FormFile("image")
	switch {
	case errFile == nil:
		defer file.Close()
		head := make([]byte, 512)
		n, readErr := io.ReadFull(file, head)
		if readErr != nil && !errors.Is(readErr, io.ErrUnexpectedEOF) && !errors.Is(readErr, io.EOF) {
			a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Imagen inválida."})
			return
		}
		ext, allowed := publishImageTypes[http.DetectContentType(head[:n])]
		if !allowed {
			a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "La foto debe ser JPG, PNG, WEBP o GIF."})
			return
		}
		if _, err := file.Seek(0, io.SeekStart); err != nil {
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo leer la imagen."})
			return
		}
		uploadDir := filepath.Join(a.CFG.StaticDir, "assets", "uploads")
		if mkErr := os.MkdirAll(uploadDir, 0o755); mkErr != nil {
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo crear carpeta de subidas."})
			return
		}
		// El slug ya está restringido a [a-z0-9-]; Base evita cualquier sorpresa restante.
		name := filepath.Base(p.Slug + ext)
		imagePath = "assets/uploads/" + name
		dst, err := os.Create(filepath.Join(uploadDir, name))
		if err != nil {
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo guardar la imagen."})
			return
		}
		written, copyErr := io.Copy(dst, io.LimitReader(file, maxPublishImageBytes+1))
		closeErr := dst.Close()
		if copyErr == nil {
			copyErr = closeErr
		}
		if copyErr != nil {
			os.Remove(filepath.Join(uploadDir, name))
			a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo guardar la imagen."})
			return
		}
		if written > maxPublishImageBytes {
			os.Remove(filepath.Join(uploadDir, name))
			a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "La foto supera los 8 MB."})
			return
		}
		// Al cambiar de formato no dejamos huérfana la foto anterior del mismo slug.
		for _, other := range publishImageTypes {
			if other != ext {
				os.Remove(filepath.Join(uploadDir, p.Slug+other))
			}
		}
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
	if !a.publishAuthorized(c) {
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
