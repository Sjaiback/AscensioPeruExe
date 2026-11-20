package main

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"net/url"
	"os"
	"regexp"
	"strings"
	"time"
)

var documentDigits = regexp.MustCompile(`\D`)

func (a *App) hProveedorDocumentLookup(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	respond := func(status int, body map[string]any) {
		w.WriteHeader(status)
		_ = json.NewEncoder(w).Encode(body)
	}
	if err := r.ParseForm(); err != nil {
		respond(http.StatusBadRequest, map[string]any{"ok": false, "error": "Documento inválido."})
		return
	}
	number := documentDigits.ReplaceAllString(strings.TrimSpace(r.FormValue("number")), "")
	if len(number) != 8 && len(number) != 11 {
		respond(http.StatusBadRequest, map[string]any{"ok": false, "error": "La consulta automática acepta DNI de 8 dígitos o RUC de 11."})
		return
	}
	token := strings.TrimSpace(os.Getenv("DNIRUC_TOKEN"))
	if token == "" {
		respond(http.StatusServiceUnavailable, map[string]any{"ok": false, "error": "La consulta de documentos no está configurada."})
		return
	}
	base := strings.TrimRight(strings.TrimSpace(os.Getenv("DNIRUC_BASE")), "/")
	if base == "" {
		base = "https://dniruc.apisperu.com/api/v1"
	}
	parsed, err := url.Parse(base)
	if err != nil || parsed.Scheme != "https" || parsed.Hostname() != "dniruc.apisperu.com" || parsed.User != nil || parsed.RawQuery != "" || parsed.Fragment != "" {
		respond(http.StatusServiceUnavailable, map[string]any{"ok": false, "error": "La consulta de documentos no está configurada correctamente."})
		return
	}
	kind := "ruc"
	if len(number) == 8 {
		kind = "dni"
	}
	query := parsed.Query()
	query.Set("token", token)
	parsed.Path = strings.TrimRight(parsed.Path, "/") + "/" + kind + "/" + url.PathEscape(number)
	parsed.RawQuery = query.Encode()
	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, parsed.String(), nil)
	if err != nil {
		respond(http.StatusBadGateway, map[string]any{"ok": false, "error": "No se pudo consultar el documento."})
		return
	}
	req.Header.Set("Accept", "application/json")
	client := &http.Client{Timeout: 10 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	resp, err := client.Do(req)
	if err != nil {
		respond(http.StatusBadGateway, map[string]any{"ok": false, "error": "No se pudo conectar con el servicio de consulta."})
		return
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		respond(http.StatusBadGateway, map[string]any{"ok": false, "error": "No se encontraron datos para ese documento."})
		return
	}
	var payload map[string]any
	if err = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&payload); err != nil {
		respond(http.StatusBadGateway, map[string]any{"ok": false, "error": "La respuesta del servicio no se pudo leer."})
		return
	}
	if nested, ok := payload["data"].(map[string]any); ok {
		payload = nested
	}
	if documentAPIError(payload) {
		respond(http.StatusBadGateway, map[string]any{"ok": false, "error": "No se encontraron datos para ese documento."})
		return
	}
	name := documentAPIText(payload, "razonSocial", "razon_social", "nombreComercial", "nombre_comercial", "nombre", "nombres")
	if len(number) == 8 {
		name = strings.TrimSpace(strings.Join([]string{
			documentAPIText(payload, "nombres", "nombre", "names"),
			documentAPIText(payload, "apellido_paterno", "apellidoPaterno"),
			documentAPIText(payload, "apellido_materno", "apellidoMaterno"),
		}, " "))
		name = strings.Join(strings.Fields(name), " ")
	}
	if name == "" {
		respond(http.StatusBadGateway, map[string]any{"ok": false, "error": "El servicio no devolvió un nombre para ese documento."})
		return
	}
	address := documentAPIText(payload, "direccion", "direccion_completa", "domicilio", "domicilio_fiscal", "domicilioFiscal")
	respond(http.StatusOK, map[string]any{"ok": true, "document": number, "kind": strings.ToUpper(kind), "name": name, "address": address})
}

func documentAPIText(data map[string]any, keys ...string) string {
	for _, key := range keys {
		if value, ok := data[key].(string); ok && strings.TrimSpace(value) != "" {
			return strings.TrimSpace(value)
		}
	}
	return ""
}

func documentAPIError(data map[string]any) bool {
	for _, key := range []string{"error", "message", "msg"} {
		if value, exists := data[key]; exists && value != nil {
			if text, ok := value.(string); ok && strings.TrimSpace(text) != "" {
				return true
			}
			if flag, ok := value.(bool); ok && flag {
				return true
			}
		}
	}
	return false
}
