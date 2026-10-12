package main

import (
	"net/http/httptest"
	"strings"
	"testing"
)

func TestSupplierDependenceFields(t *testing.T) {
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{tpl: tpl}
	for _, view := range []string{"proveedor_form", "proveedor_detail", "proveedores_list"} {
		for _, mode := range []string{"nuevo", "editar"} {
			w := httptest.NewRecorder()
			app.render(w, httptest.NewRequest("GET", "/proveedores", nil), view, map[string]any{"Mode": mode, "P": map[string]any{"nivel_criticidad": "ALTO"}, "R": map[string]any{}})
			body := w.Body.String()
			if w.Code != 200 || !strings.Contains(body, "Nivel de Dependencia") {
				t.Fatalf("%s/%s failed: %s", view, mode, body)
			}
			for _, removed := range []string{"Criticidad", "plazo_entrega_dias", "condiciones_compra", "Plazo Entrega", "Condiciones de Compra"} {
				if strings.Contains(body, removed) {
					t.Errorf("%s contains %s", view, removed)
				}
			}
			if view == "proveedor_form" && (!strings.Contains(body, `name="nivel_dependencia"`) || !strings.Contains(body, `value="ALTO" selected`)) {
				t.Fatal("dependence selection missing")
			}
		}
	}
}
