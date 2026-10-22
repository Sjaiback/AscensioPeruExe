package main

import "strings"

// NavItem es un elemento del menú lateral.
type NavItem struct {
	URL          string
	Icon         string
	Label        string
	Section      string
	SectionStart bool
	SectionIndex int
	SectionOpen  bool
}

// nav retorna el menú con el ítem activo marcado.
func nav(active string) []NavItem {
	items := []NavItem{{URL: "/", Icon: "bi-grid", Label: "Todas las áreas", Section: "Inicio"}}
	for _, area := range dashboardAreas() {
		items = append(items, NavItem{URL: area.URL(), Icon: area.Icon, Label: "Abrir área", Section: area.Label})
		for _, link := range area.Links {
			// Shortcuts may cross areas; keep each operational module in its own menu.
			owner, ok := dashboardAreaForPath(link.URL)
			webOrders := area.Key == "web" && link.URL == "/pedidos?canal=WEB"
			if webOrders || (ok && owner.Key == area.Key && !strings.Contains(strings.TrimPrefix(link.URL, "/"), "/")) {
				items = append(items, NavItem{URL: link.URL, Icon: link.Icon, Label: link.Label, Section: area.Label})
			}
		}
	}
	if active == "" {
		active = "/"
	}
	lastSection := ""
	sectionIndex := -1
	for i := range items {
		if items[i].Section != lastSection {
			sectionIndex++
		}
		items[i].SectionStart = items[i].Section != lastSection
		items[i].SectionIndex = sectionIndex
		items[i].SectionOpen = items[i].Section == sectionForActive(items, active)
		lastSection = items[i].Section
	}
	return items
}

func sectionForActive(items []NavItem, active string) string {
	for _, item := range items {
		if item.URL == active {
			return item.Section
		}
	}
	return "Inicio"
}

// ctxBase estructura base para todas las vistas.
type ctxBase struct {
	Nav    []NavItem
	Active string
}

func baseCtx(active string) ctxBase {
	return ctxBase{Nav: nav(active), Active: active}
}
