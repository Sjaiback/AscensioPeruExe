package main

import (
	"encoding/json"
	"errors"
	"io"
	"math"
	"net/http"
	"net/url"
	"strconv"
	"strings"
)

// These compositions coordinate read-only business checks through the ESB.
// Domain data stays behind each owning service contract; the orchestrator has
// no database connection and does not make a distributed transaction claim.
type soaOrchestrator struct{ services *soaServiceClient }

type soaSaleCheckRequest struct {
	Customer string             `json:"codigo_cliente"`
	Items    []soaSaleCheckItem `json:"items"`
}

type soaSaleCheckItem struct {
	Product  string  `json:"codigo_producto"`
	Quantity float64 `json:"cantidad"`
}

type soaProductionCheckRequest struct {
	Order string `json:"codigo_pedido"`
}

func decodeOrchestrationJSON(w http.ResponseWriter, r *http.Request, target any) bool {
	r.Body = http.MaxBytesReader(w, r.Body, 32<<10)
	decoder := json.NewDecoder(r.Body)
	decoder.DisallowUnknownFields()
	if decoder.Decode(target) != nil {
		soaJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid_request"})
		return false
	}
	var extra any
	if decoder.Decode(&extra) != io.EOF {
		soaJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid_request"})
		return false
	}
	return true
}

func (o *soaOrchestrator) reference(ctxRequest *http.Request, resource, key, value string) ([]map[string]any, error) {
	if value == "" || len(value) > 128 {
		return nil, errors.New("invalid reference")
	}
	return o.services.read(ctxRequest.Context(), resource, url.Values{key: {value}})
}

func (o *soaOrchestrator) validateSale(w http.ResponseWriter, r *http.Request) {
	var input soaSaleCheckRequest
	if !decodeOrchestrationJSON(w, r, &input) {
		return
	}
	input.Customer = strings.TrimSpace(input.Customer)
	if input.Customer == "" || len(input.Items) == 0 || len(input.Items) > 30 {
		soaJSON(w, http.StatusUnprocessableEntity, map[string]string{"error": "customer_and_1_to_30_items_required"})
		return
	}
	for _, item := range input.Items {
		if strings.TrimSpace(item.Product) == "" || len(item.Product) > 128 || math.IsNaN(item.Quantity) || math.IsInf(item.Quantity, 0) || item.Quantity <= 0 || item.Quantity > 10000 || math.Abs(item.Quantity-math.Round(item.Quantity)) > .00001 {
			soaJSON(w, http.StatusUnprocessableEntity, map[string]string{"error": "invalid_order_item"})
			return
		}
	}

	customer, err := o.reference(r, "crm/referencias/clientes", "codigo", input.Customer)
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	if len(customer) != 1 {
		soaJSON(w, http.StatusOK, map[string]any{"process": "validar_venta", "status": "OBSERVADO", "checks": map[string]bool{"crm": false}, "motivo": "cliente_no_encontrado"})
		return
	}
	results := make([]map[string]any, 0, len(input.Items))
	ready := true
	for _, item := range input.Items {
		productCode := strings.TrimSpace(item.Product)
		products, e := o.reference(r, "catalogo/referencias/productos", "codigo", productCode)
		if e != nil {
			soaDependencyUnavailable(w, r, e)
			return
		}
		if len(products) != 1 || strings.EqualFold(strVal(products[0]["estado"]), "DESCONTINUADO") {
			ready = false
			results = append(results, map[string]any{"codigo_producto": productCode, "cantidad": item.Quantity, "disponible": false, "motivo": "producto_no_disponible"})
			continue
		}
		stock, e := o.reference(r, "inventario/referencias/stock-productos", "codigo", productCode)
		if e != nil {
			soaDependencyUnavailable(w, r, e)
			return
		}
		available := 0.0
		if len(stock) == 1 {
			available, _ = strconvFloat(strVal(stock[0]["unidades_disponibles"]))
		}
		lineReady := available >= item.Quantity
		if !lineReady {
			ready = false
		}
		results = append(results, map[string]any{"codigo_producto": productCode, "producto": strVal(products[0]["nombre"]), "cantidad": item.Quantity, "unidades_disponibles": available, "disponible": lineReady})
	}
	status := "LISTO"
	if !ready {
		status = "OBSERVADO"
	}
	soaJSON(w, http.StatusOK, map[string]any{"process": "validar_venta", "status": status, "checks": map[string]bool{"crm": true, "catalogo": true, "inventario": true}, "cliente": map[string]any{"codigo": input.Customer, "nombre": strVal(customer[0]["nombre"])}, "items": results, "request_id": r.Header.Get("X-Request-ID")})
}

func (o *soaOrchestrator) verifyProduction(w http.ResponseWriter, r *http.Request) {
	var input soaProductionCheckRequest
	if !decodeOrchestrationJSON(w, r, &input) {
		return
	}
	input.Order = strings.TrimSpace(input.Order)
	if input.Order == "" || len(input.Order) > 128 {
		soaJSON(w, http.StatusUnprocessableEntity, map[string]string{"error": "codigo_pedido_required"})
		return
	}
	details, err := o.reference(r, "pedidos/referencias/pedido-detalle", "pedido", input.Order)
	if err != nil {
		soaDependencyUnavailable(w, r, err)
		return
	}
	if len(details) == 0 {
		soaJSON(w, http.StatusNotFound, map[string]string{"error": "order_not_found"})
		return
	}
	state := strVal(details[0]["estado"])
	if state != "CONFIRMADO" && state != "EN_PRODUCCION" {
		soaJSON(w, http.StatusOK, map[string]any{"process": "verificar_produccion", "status": "OBSERVADO", "codigo_pedido": input.Order, "estado_pedido": state, "motivo": "pedido_debe_estar_confirmado"})
		return
	}
	type materialNeed struct {
		code, name string
		grams      float64
	}
	needs := map[string]*materialNeed{}
	productsChecked := make([]map[string]any, 0, len(details))
	ready := true
	for _, detail := range details {
		productCode := strVal(detail["codigo_producto"])
		quantity, ok := strconvFloat(strVal(detail["cantidad"]))
		if !ok || quantity <= 0 {
			soaJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "order_detail_unavailable"})
			return
		}
		recipe, e := o.reference(r, "catalogo/referencias/composicion", "codigo", productCode)
		if e != nil {
			soaDependencyUnavailable(w, r, e)
			return
		}
		if len(recipe) == 0 {
			ready = false
			productsChecked = append(productsChecked, map[string]any{"codigo_producto": productCode, "cantidad": quantity, "receta": false})
			continue
		}
		productsChecked = append(productsChecked, map[string]any{"codigo_producto": productCode, "cantidad": quantity, "receta": true})
		for _, ingredient := range recipe {
			code := strVal(ingredient["codigo_materia"])
			grams, gramsOK := strconvFloat(strVal(ingredient["gramos_por_prenda"]))
			waste, wasteOK := strconvFloat(strVal(ingredient["merma_gramos"]))
			if code == "" || !gramsOK || !wasteOK || grams < 0 || waste < 0 || grams+waste <= 0 {
				ready = false
				continue
			}
			need := needs[code]
			if need == nil {
				need = &materialNeed{code: code, name: strVal(ingredient["materia_nombre"])}
				needs[code] = need
			}
			need.grams += (grams + waste) * quantity
		}
	}
	materialResults := make([]map[string]any, 0, len(needs))
	for _, need := range needs {
		rows, e := o.reference(r, "inventario/referencias/stock-hilos", "codigo", need.code)
		if e != nil {
			soaDependencyUnavailable(w, r, e)
			return
		}
		available := 0.0
		if len(rows) == 1 {
			available, _ = strconvFloat(strVal(rows[0]["gramos_disponibles"]))
		}
		lineReady := available+0.0001 >= need.grams
		if !lineReady {
			ready = false
		}
		materialResults = append(materialResults, map[string]any{"codigo_hilo": need.code, "hilo": need.name, "gramos_requeridos": math.Round(need.grams*1000) / 1000, "gramos_disponibles": math.Round(available*1000) / 1000, "suficiente": lineReady})
	}
	status := "LISTO"
	if !ready {
		status = "OBSERVADO"
	}
	soaJSON(w, http.StatusOK, map[string]any{"process": "verificar_produccion", "status": status, "codigo_pedido": input.Order, "estado_pedido": state, "checks": map[string]bool{"pedidos": true, "catalogo": true, "inventario": true}, "productos": productsChecked, "materiales": materialResults, "request_id": r.Header.Get("X-Request-ID")})
}

func registerSOAOrchestrationEndpoints(mux *http.ServeMux, services *soaServiceClient) {
	orchestrator := &soaOrchestrator{services: services}
	mux.HandleFunc("POST /orquestacion/pedidos/validar", orchestrator.validateSale)
	mux.HandleFunc("POST /orquestacion/produccion/verificar", orchestrator.verifyProduction)
}

func newSOAOrchestratorHandler(token string, services *soaServiceClient) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /internal/health", func(w http.ResponseWriter, r *http.Request) {
		soaJSON(w, http.StatusOK, map[string]string{"status": "ok", "service": "orquestador"})
	})
	registerSOAOrchestrationEndpoints(mux, services)
	return soaServiceHandler("orquestador", token, mux)
}

func strconvFloat(value string) (float64, bool) {
	if value == "" {
		return 0, false
	}
	n, err := strconv.ParseFloat(value, 64)
	return n, err == nil && !math.IsNaN(n) && !math.IsInf(n, 0)
}
