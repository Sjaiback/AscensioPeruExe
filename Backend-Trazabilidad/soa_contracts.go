package main

import (
	"encoding/json"
	"net/http"
	"strings"
)

// Extend the original contract from the same fixed registry used by the
// handlers. No advertised resource is generated from caller input.
func soaContractDocument() ([]byte, error) {
	var spec map[string]any
	if err := json.Unmarshal(soaOpenAPI, &spec); err != nil {
		return nil, err
	}
	paths := spec["paths"].(map[string]any)
	delete(paths, "/api/soa/v1/{service}/referencias/{resource}")
	for resource, c := range soaReferenceContracts {
		filter := c.Filter
		if filter == "" {
			filter = "codigo"
		}
		parameters := []any{
			map[string]any{"name": "X-SOA-Caller", "in": "header", "required": true, "schema": map[string]any{"type": "string", "enum": referenceConsumers(resource)}},
			map[string]any{"name": filter, "in": "query", "required": c.Filter != "", "schema": map[string]any{"type": "string", "minLength": 1, "maxLength": 128}},
			map[string]any{"name": "limit", "in": "query", "schema": map[string]any{"type": "integer", "minimum": 1, "maximum": 200, "default": 200}},
			map[string]any{"name": "offset", "in": "query", "schema": map[string]any{"type": "integer", "minimum": 0, "maximum": 99999, "default": 0}},
		}
		paths["/api/soa/v1/"+resource] = map[string]any{"get": map[string]any{
			"operationId": "reference_" + strings.ReplaceAll(resource, "/", "_"), "summary": "Referencia privada consumida mediante ESB",
			"description": "Campos y relaciones en docs/DESACOPLAMIENTO-SOA.md. Sin consultas SQL arbitrarias. Consumer y token M2M obligatorios.",
			"security":    []any{map[string]any{"InternalToken": []string{}}}, "parameters": parameters,
			"responses": map[string]any{"200": map[string]any{"$ref": "#/components/responses/Page"}, "400": map[string]any{"description": "Filtro o paginación inválidos"}, "401": map[string]any{"description": "Credencial inválida"}, "403": map[string]any{"description": "Consumidor no autorizado"}, "503": map[string]any{"$ref": "#/components/responses/Unavailable"}},
		}}
	}
	fields := map[string]any{}
	for _, name := range []string{"command_id", "codigo_compra", "codigo_hilo", "codigo_proveedor", "cantidad_kg", "codigo_ubicacion", "color", "lote_proveedor"} {
		fields[name] = map[string]any{"type": "string"}
	}
	fields["command_id"] = map[string]any{"type": "string", "pattern": "^[0-9a-f]{32}$"}
	fields["cantidad_kg"] = map[string]any{"type": "string", "pattern": `^[0-9]+\.[0-9]{3}$`, "description": "Cantidad positiva en kg; tres decimales"}
	fields["compra_item"] = map[string]any{"type": "integer", "minimum": 1}
	fields["precio_kg"] = map[string]any{"type": []string{"string", "null"}, "description": "USD/kg, hasta cuatro decimales; null si no se acordó"}
	paths[soaReceiptPath] = map[string]any{"post": map[string]any{
		"operationId": "receivePurchaseYarn", "summary": "Recepción idempotente de Compras en Inventario",
		"description": "Mismo command_id y contenido: mismo lote sin duplicar stock. Mismo ID con distinto contenido: 409. Compras persiste el comando antes de enviarlo; Inventario guarda inbox y stock en su transacción local.",
		"security":    []any{map[string]any{"InternalToken": []string{}}},
		"parameters":  []any{map[string]any{"name": "X-SOA-Caller", "in": "header", "required": true, "schema": map[string]any{"const": "compras"}}},
		"requestBody": map[string]any{"required": true, "content": map[string]any{"application/json": map[string]any{"schema": map[string]any{"type": "object", "additionalProperties": false, "properties": fields, "required": []string{"command_id", "codigo_compra", "compra_item", "codigo_hilo", "codigo_proveedor", "cantidad_kg", "codigo_ubicacion"}}}}},
		"responses":   map[string]any{"200": map[string]any{"description": "Inventario confirmó la transacción o una repetición idéntica", "content": map[string]any{"application/json": map[string]any{"schema": map[string]any{"type": "object", "required": []string{"command_id", "codigo_lote"}, "properties": map[string]any{"command_id": map[string]any{"type": "string"}, "codigo_lote": map[string]any{"type": "string"}}}}}}, "400": map[string]any{"description": "JSON inválido"}, "401": map[string]any{"description": "Credencial inválida"}, "403": map[string]any{"description": "Consumidor distinto de Compras"}, "409": map[string]any{"description": "Identificador reutilizado con contenido distinto"}, "422": map[string]any{"description": "Recepción o ubicación inválida"}, "503": map[string]any{"description": "No confirmado; reintentar con el mismo command_id"}},
	}}
	spec["info"].(map[string]any)["version"] = "1.1.0"
	return json.MarshalIndent(spec, "", "  ")
}

func referenceConsumers(resource string) []string {
	result := []string{}
	for _, service := range []string{"crm", "catalogo", "inventario", "compras", "pedidos", "pagos", "personal", "portal"} {
		if soaReferenceAllowed(resource, service) {
			result = append(result, service)
		}
	}
	return result
}

func serveSOAContract(w http.ResponseWriter) {
	body, err := soaContractDocument()
	if err != nil {
		soaJSON(w, 500, map[string]string{"error": "invalid_contract"})
		return
	}
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Write(body)
}
