package main

import (
	"errors"
	"net/http"
	"net/url"
	"sort"
	"strings"
)

type pedidoReferences map[string][]map[string]any

func (a *App) pedidoReferences(r *http.Request, detail bool) (pedidoReferences, error) {
	resources := []string{"clientes", "trabajadores", "productos", "monedas", "unidades"}
	if detail {
		resources = append(resources, "paises")
	}
	type answer struct {
		key  string
		rows []map[string]any
		err  error
	}
	results := make(chan answer, len(resources))
	for _, name := range resources {
		go func(name string) {
			owner := "catalogo"
			if name == "clientes" {
				owner = "crm"
			}
			if name == "trabajadores" {
				owner = "personal"
			}
			rows, err := a.referenceRows(r, owner+"/referencias/"+name, nil)
			results <- answer{name, rows, err}
		}(name)
	}
	refs := pedidoReferences{}
	var firstError error
	for range resources {
		result := <-results
		if result.err != nil && firstError == nil {
			firstError = result.err
		}
		refs[result.key] = result.rows
	}
	return refs, firstError
}

func (refs pedidoReferences) name(resource, code string) string {
	if code == "" {
		return ""
	}
	for _, row := range refs[resource] {
		if strVal(row["codigo"]) == code {
			return strVal(row["nombre"])
		}
	}
	return code // Historical reference can remain after its owner archives it.
}

func (refs pedidoReferences) options(resource string) []Opt {
	options := make([]Opt, 0, len(refs[resource]))
	for _, row := range refs[resource] {
		if resource == "trabajadores" && strVal(row["estado_actual"]) != "TRABAJA" {
			continue
		}
		options = append(options, Opt{Value: strVal(row["codigo"]), Label: strVal(row["nombre"])})
	}
	sort.Slice(options, func(i, j int) bool { return strings.ToLower(options[i].Label) < strings.ToLower(options[j].Label) })
	return options
}

func (a *App) validatePedidoReferences(r *http.Request, f url.Values) error {
	// Validate remote identities before starting a local database transaction.
	checks := map[string][]string{
		"crm/referencias/clientes":       {f.Get("codigo_cliente")},
		"catalogo/referencias/monedas":   {f.Get("moneda_codigo")},
		"catalogo/referencias/productos": f["productos"],
		"catalogo/referencias/unidades":  f["unidad"],
	}
	if f.Get("codigo_cliente") == "" {
		return errors.New("Selecciona un cliente válido")
	}
	if f.Get("vendedor_responsable") != "" {
		checks["personal/referencias/trabajadores"] = []string{f.Get("vendedor_responsable")}
	}
	for resource, codes := range checks {
		seen := map[string]bool{}
		for _, code := range codes {
			if code == "" || seen[code] {
				continue
			}
			seen[code] = true
			rows, err := a.referenceRows(r, resource, url.Values{"codigo": {code}})
			if err != nil {
				return err
			}
			if len(rows) != 1 || strVal(rows[0]["codigo"]) != code {
				return errors.New("La referencia seleccionada ya no existe: " + code)
			}
			if strings.HasPrefix(resource, "personal/") && strVal(rows[0]["estado_actual"]) != "TRABAJA" {
				return errors.New("El vendedor seleccionado no está activo")
			}
		}
	}
	return nil
}

func pedidoReferenceValidationError(w http.ResponseWriter, r *http.Request, err error) {
	var dependency *soaDependencyError
	if errors.As(err, &dependency) {
		soaDependencyUnavailable(w, r, err)
		return
	}
	http.Error(w, "No se pudo validar el pedido: "+err.Error(), http.StatusUnprocessableEntity)
}

func pedidoLocalLines(db *RebindDB, id string) ([]map[string]any, error) {
	return qAll(db, `SELECT d.*,ROUND(d.cantidad*d.precio_unitario,2) AS subtotal FROM pedido_detalle d WHERE codigo_pedido=? ORDER BY item`, id)
}
