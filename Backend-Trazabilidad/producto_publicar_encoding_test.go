package main

import (
	"net/http/httptest"
	"strings"
	"testing"
	"unicode/utf8"
)

func TestProductPublishSpanishEncoding(t *testing.T) {
	source, err := templatesFS.ReadFile("templates/producto_publicar.html")
	if err != nil {
		t.Fatal(err)
	}
	if !utf8.Valid(source) {
		t.Fatal("Publishing template must be UTF-8")
	}
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	a := &App{tpl: tpl}
	response := httptest.NewRecorder()
	a.render(response, httptest.NewRequest("GET", "/productos/TEST/publicar", nil), "producto_publicar", map[string]any{
		"Codigo": "TEST", "Nombre": "Prenda de prueba", "Ficha": map[string]any{},
	})
	if response.Code != 200 {
		t.Fatalf("Render failed: %s", response.Body.String())
	}
	text := response.Body.String()
	for _, bad := range []string{"Ã", "Â", "�"} {
		if strings.Contains(string(source), bad) {
			t.Fatalf("Corrupted text in publishing template: %s", bad)
		}
	}
	for _, correct := range []string{"información", "creará", "actualizará", "Categoría", "Países", "Público", "Código HS", "País de origen", "Descripción", "Composición", "técnica", "Última publicación", "aún"} {
		if !strings.Contains(text, correct) {
			t.Errorf("Missing correctly encoded text: %s", correct)
		}
	}
	if !strings.Contains(response.Header().Get("Content-Type"), "charset=utf-8") {
		t.Fatal("Missing UTF-8 response encoding")
	}
}
