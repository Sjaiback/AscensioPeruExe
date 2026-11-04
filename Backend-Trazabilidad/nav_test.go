package main

import "testing"

func TestNavHidesAdminSectionsForOtherRoles(t *testing.T) {
	for _, role := range []string{"operador", "consulta"} {
		items := filterNav(nav("/"), role, "/")
		if len(items) == 0 {
			t.Fatalf("%s se quedó sin menú", role)
		}
		for _, item := range items {
			if !navAllowed(role, item.URL) {
				t.Errorf("%s no debería ver %s", role, item.URL)
			}
		}
	}
	admin := filterNav(nav("/"), "admin", "/")
	hasUsers := false
	for _, item := range admin {
		if item.URL == "/usuarios" {
			hasUsers = true
		}
	}
	if !hasUsers {
		t.Fatal("el administrador debe ver Usuarios y accesos")
	}
}

// Al quitar un ítem, las secciones restantes deben seguir bien numeradas: si no,
// el menú repite cabeceras o deja de marcar la sección activa.
func TestNavSectionsStayConsistentAfterFiltering(t *testing.T) {
	items := filterNav(nav("/"), "operador", "/")
	seen := map[string]bool{}
	lastIndex := -1
	for _, item := range items {
		if item.SectionStart {
			if seen[item.Section] {
				t.Fatalf("la sección %q aparece partida", item.Section)
			}
			seen[item.Section] = true
		}
		if item.SectionIndex < lastIndex || item.SectionIndex > lastIndex+1 {
			t.Fatalf("índice de sección fuera de orden en %s: %d", item.URL, item.SectionIndex)
		}
		lastIndex = item.SectionIndex
	}
}
