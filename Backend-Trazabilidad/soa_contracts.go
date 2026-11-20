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
	jsonItems := map[string]any{"type": "array", "minItems": 1, "maxItems": 30, "items": map[string]any{"type": "object", "additionalProperties": false, "properties": map[string]any{"codigo_producto": map[string]any{"type": "string", "minLength": 1, "maxLength": 128}, "cantidad": map[string]any{"type": "integer", "minimum": 1, "maximum": 10000}}, "required": []string{"codigo_producto", "cantidad"}}}
	paths["/orquestacion/pedidos/validar"] = map[string]any{"post": map[string]any{
		"operationId": "orchestrateSaleAvailability", "summary": "Orquesta validación de venta entre CRM, Catálogo e Inventario",
		"description": "Consulta al cliente en CRM, verifica productos en Catálogo y unidades disponibles en Inventario. Solo lectura; no crea el pedido ni reserva existencias.",
		"requestBody": map[string]any{"required": true, "content": map[string]any{"application/json": map[string]any{"schema": map[string]any{"type": "object", "additionalProperties": false, "properties": map[string]any{"codigo_cliente": map[string]any{"type": "string", "minLength": 1, "maxLength": 128}, "items": jsonItems}, "required": []string{"codigo_cliente", "items"}}}}},
		"responses":   map[string]any{"200": map[string]any{"description": "Resultado de las comprobaciones de CRM, catálogo e inventario"}, "400": map[string]any{"description": "JSON inválido"}, "422": map[string]any{"description": "Datos de solicitud inválidos"}, "503": map[string]any{"$ref": "#/components/responses/Unavailable"}},
	}}
	paths["/orquestacion/produccion/verificar"] = map[string]any{"post": map[string]any{
		"operationId": "orchestrateProductionReadiness", "summary": "Orquesta preparación de producción entre Pedidos, Catálogo e Inventario",
		"description": "Consulta el pedido y sus líneas, calcula hilo útil más merma desde la receta del catálogo y comprueba gramos disponibles en Inventario. Solo lectura; no cambia el estado ni descuenta materiales.",
		"requestBody": map[string]any{"required": true, "content": map[string]any{"application/json": map[string]any{"schema": map[string]any{"type": "object", "additionalProperties": false, "properties": map[string]any{"codigo_pedido": map[string]any{"type": "string", "minLength": 1, "maxLength": 128}}, "required": []string{"codigo_pedido"}}}}},
		"responses":   map[string]any{"200": map[string]any{"description": "Resultado de las comprobaciones de pedido, receta y materiales"}, "400": map[string]any{"description": "JSON inválido"}, "404": map[string]any{"description": "Pedido inexistente"}, "422": map[string]any{"description": "Datos de solicitud inválidos"}, "503": map[string]any{"$ref": "#/components/responses/Unavailable"}},
	}}
	paths["/soa/services/{name}"] = map[string]any{"get": map[string]any{"operationId": "discoverService", "summary": "Descubre un servicio registrado y comprueba su salud", "parameters": []any{map[string]any{"name": "name", "in": "path", "required": true, "schema": map[string]any{"type": "string"}}}, "responses": map[string]any{"200": map[string]any{"description": "Endpoint, protocolo, rutas y estado"}, "404": map[string]any{"description": "Servicio no registrado"}}}}
	paths["/soa/services"] = map[string]any{"get": map[string]any{"operationId": "discoverServices", "summary": "Lista los servicios registrados y comprueba sus endpoints", "responses": map[string]any{"200": map[string]any{"description": "Registro de endpoints y estado de salud"}}}}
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
	for _, service := range []string{"crm", "catalogo", "inventario", "compras", "pedidos", "pagos", "personal", "portal", "orquestador"} {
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
