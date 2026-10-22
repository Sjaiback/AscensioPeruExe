package main

import (
	"errors"
	"fmt"
	"net/http"
	"net/url"
)

func (a *App) crmReferences(r *http.Request) (pedidoReferences, error) {
	resources := map[string]string{"monedas": "catalogo/referencias/monedas", "paises": "catalogo/referencias/paises", "trabajadores": "personal/referencias/trabajadores"}
	type answer struct {
		key  string
		rows []map[string]any
		err  error
	}
	results := make(chan answer, len(resources))
	for key, resource := range resources {
		go func(key, resource string) {
			rows, err := a.referenceRows(r, resource, nil)
			results <- answer{key, rows, err}
		}(key, resource)
	}
	refs := pedidoReferences{}
	var first error
	for range resources {
		v := <-results
		refs[v.key] = v.rows
		if first == nil && v.err != nil {
			first = v.err
		}
	}
	return refs, first
}

func (a *App) enrichClient(r *http.Request, row map[string]any) error {
	refs, err := a.crmReferences(r)
	if err != nil {
		return err
	}
	row["mercado_nombre"] = refs.name("paises", strVal(row["mercado_pais_destino"]))
	row["moneda_nombre"] = refs.name("monedas", strVal(row["moneda_habitual"]))
	row["responsable_nombre"] = refs.name("trabajadores", strVal(row["responsable_comercial_interno"]))
	return nil
}

func (a *App) validateClientReferences(r *http.Request, f url.Values) error {
	checks := map[string]string{"catalogo/referencias/paises": f.Get("mercado_pais_destino"), "catalogo/referencias/monedas": f.Get("moneda_habitual"), "personal/referencias/trabajadores": f.Get("responsable_comercial_interno")}
	for resource, code := range checks {
		if code == "" {
			continue
		}
		rows, err := a.referenceRows(r, resource, url.Values{"codigo": {code}})
		if err != nil {
			return err
		}
		if len(rows) != 1 || strVal(rows[0]["codigo"]) != code {
			return fmt.Errorf("La referencia seleccionada ya no existe: %s", code)
		}
		if resource == "personal/referencias/trabajadores" && strVal(rows[0]["estado_actual"]) != "TRABAJA" {
			return errors.New("El responsable comercial seleccionado no está activo")
		}
	}
	return nil
}
