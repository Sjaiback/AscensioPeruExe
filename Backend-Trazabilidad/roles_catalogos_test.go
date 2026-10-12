package main

import (
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
)

// Invoked inside the isolated database schema used by worker integration tests.
func testRoleCatalogSave(t *testing.T, app *App) {
	t.Helper()
	f := url.Values{"codigo": {"ROL-TEST"}, "codigo_cargo": {"TEJ"}, "codigo_area": {"OPR"}, "nivel": {"3"},
		"nuevas_responsabilidades": {" Planificar campañas ", "planificar campañas"},
		"nuevos_genera":            {"Reporte comercial"}, "nuevos_valida": {"reporte comercial"}, "sin_documento": {"1"}}
	post := func(edit bool) *httptest.ResponseRecorder {
		req := httptest.NewRequest("POST", "/roles/nuevo", strings.NewReader(f.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		req.SetPathValue("id", "ROL-TEST")
		w := httptest.NewRecorder()
		if edit {
			app.hRolEditSave(w, req)
		} else {
			app.hRolNuevoSave(w, req)
		}
		return w
	}
	checkCount := func(query string, expected int) {
		t.Helper()
		var actual int
		if err := app.db.QueryRow(query).Scan(&actual); err != nil || actual != expected {
			t.Fatalf("%s: count=%d expected=%d err=%v", query, actual, expected, err)
		}
	}
	w := post(false)
	if w.Code != 303 || w.Header().Get("Location") != "/roles/ROL-TEST" {
		t.Fatalf("role create failed: %s %s", w.Header().Get("Location"), w.Body.String())
	}
	checkCount("SELECT count(*) FROM responsabilidades", 1)
	checkCount("SELECT count(*) FROM tipos_documento_operativo", 1)
	checkCount("SELECT count(*) FROM rol_responsabilidades WHERE codigo_rol='ROL-TEST'", 1)
	checkCount("SELECT count(*) FROM rol_documentos WHERE codigo_rol='ROL-TEST'", 2)
	f.Set("nuevas_responsabilidades", "Coordinar ventas")
	f.Set("nuevos_genera", "Presupuesto")
	f.Del("nuevos_valida")
	f.Del("sin_documento")
	f.Add("genera", "DOC-001")
	f.Add("valida", "DOC-001")
	w = post(true)
	if w.Code != 303 || w.Header().Get("Location") != "/roles/ROL-TEST" {
		t.Fatalf("role edit failed: %s", w.Header().Get("Location"))
	}
	checkCount("SELECT count(*) FROM responsabilidades", 2)
	checkCount("SELECT count(*) FROM tipos_documento_operativo", 2)
	checkCount("SELECT count(*) FROM rol_documentos WHERE codigo_rol='ROL-TEST'", 3)
	f.Set("nuevos_genera", strings.Repeat("x", 501))
	f.Set("descripcion", "Must roll back")
	w = post(true)
	if w.Code != 303 || w.Header().Get("Location") != "/roles/ROL-TEST/editar" {
		t.Fatal("overlong name was accepted")
	}
	checkCount("SELECT count(*) FROM roles WHERE codigo_rol='ROL-TEST' AND descripcion='Must roll back'", 0)
	checkCount("SELECT count(*) FROM tipos_documento_operativo", 2)
	checkCount("SELECT count(*) FROM rol_documentos WHERE codigo_rol='ROL-TEST'", 3)
	req := httptest.NewRequest("GET", "/roles/ROL-TEST/editar", nil)
	req.SetPathValue("id", "ROL-TEST")
	w = httptest.NewRecorder()
	app.hRolEditForm(w, req)
	if w.Code != 200 {
		t.Fatalf("role form failed: %s", w.Body.String())
	}
	for _, content := range []string{"Añadir responsabilidad", "Añadir documento que genera", "Añadir documento que valida", "Coordinar ventas", "Presupuesto", `value="DOC-001"`} {
		if !strings.Contains(w.Body.String(), content) {
			t.Errorf("role form missing %s", content)
		}
	}
}
