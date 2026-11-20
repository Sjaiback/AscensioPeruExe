package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"strings"
	"time"
)

type soaGarmentConsumptionAck struct {
	CommandID string  `json:"command_id"`
	Grams     float64 `json:"grams_consumed"`
	Status    string  `json:"status"`
}

func (c *soaServiceClient) consumeGarment(ctx context.Context, command map[string]any) (soaGarmentConsumptionAck, error) {
	var ack soaGarmentConsumptionAck
	body, err := json.Marshal(command)
	if err != nil {
		return ack, err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.base+soaGarmentConsumptionPath, bytes.NewReader(body))
	if err != nil {
		return ack, err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json")
	req.Header.Set("X-SOA-Token", c.token)
	req.Header.Set("X-SOA-Caller", c.service)
	if id, _ := ctx.Value(soaRequestIDKey{}).(string); id != "" {
		req.Header.Set("X-Request-ID", id)
	}
	resp, err := c.http.Do(req)
	if err != nil {
		return ack, &soaDependencyError{soaGarmentConsumptionPath, 503}
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return ack, &soaDependencyError{soaGarmentConsumptionPath, resp.StatusCode}
	}
	dec := json.NewDecoder(io.LimitReader(resp.Body, 1<<20))
	dec.UseNumber()
	if err = dec.Decode(&ack); err != nil {
		return ack, &soaDependencyError{soaGarmentConsumptionPath, 502}
	}
	return ack, nil
}

// Consumers know a versioned contract and the ESB, never another service's DSN.
// No SQL fallback is allowed when a configured dependency is unavailable.
type soaServiceClient struct {
	base, service, token string
	http                 *http.Client
}

func newSOAServiceClient(service, base, token string) (*soaServiceClient, error) {
	if base == "" {
		base = "http://127.0.0.1:5000"
	}
	u, err := url.Parse(base)
	if err != nil || u.Scheme != "http" || u.User != nil || u.RawQuery != "" || u.Fragment != "" || (u.Path != "" && u.Path != "/") {
		return nil, errors.New("SOA_ESB_URL debe ser HTTP sin credenciales ni ruta")
	}
	host := strings.ToLower(u.Hostname())
	loopback := host == "127.0.0.1" || host == "localhost" || host == "::1"
	privateBus := host == "esb" && u.Port() == "5000" && os.Getenv("SOA_ALLOW_PRIVATE_BIND") == "true"
	if !loopback && !privateBus {
		return nil, errors.New("SOA_ESB_URL debe apuntar a loopback o al ESB privado autorizado")
	}
	if !validSOAService(service) || len(token) < 32 {
		return nil, errors.New("identidad SOA inválida")
	}
	return &soaServiceClient{base: strings.TrimRight(base, "/"), service: service, token: token, http: &http.Client{
		Timeout: 6 * time.Second, Transport: &http.Transport{Proxy: nil, MaxIdleConns: 32, IdleConnTimeout: time.Minute},
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}}, nil
}

type soaDependencyError struct {
	Resource string
	Status   int
}

func (e *soaDependencyError) Error() string {
	return fmt.Sprintf("servicio de referencia no disponible: %s (%d)", e.Resource, e.Status)
}

func (c *soaServiceClient) page(ctx context.Context, resource string, query url.Values) ([]map[string]any, error) {
	if _, ok := soaReferenceContracts[resource]; !ok {
		return nil, errors.New("contrato de referencia desconocido")
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.base+"/api/soa/v1/"+resource+"?"+query.Encode(), nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Accept", "application/json")
	req.Header.Set("X-SOA-Token", c.token)
	req.Header.Set("X-SOA-Caller", c.service)
	if id, _ := ctx.Value(soaRequestIDKey{}).(string); id != "" {
		req.Header.Set("X-Request-ID", id)
	}
	resp, err := c.http.Do(req)
	if err != nil {
		return nil, &soaDependencyError{resource, 503}
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 {
		return nil, &soaDependencyError{resource, resp.StatusCode}
	}
	var payload struct {
		Data   []map[string]any `json:"data"`
		Limit  int              `json:"limit"`
		Offset int              `json:"offset"`
	}
	decoder := json.NewDecoder(io.LimitReader(resp.Body, 2<<20))
	decoder.UseNumber()
	if err = decoder.Decode(&payload); err != nil || payload.Data == nil || len(payload.Data) > 200 || payload.Limit != 200 || payload.Offset != atoiDef(query.Get("offset"), -1) {
		return nil, &soaDependencyError{resource, 502}
	}
	var extra any
	if err = decoder.Decode(&extra); err != io.EOF {
		return nil, &soaDependencyError{resource, 502}
	}
	return payload.Data, nil
}

// Walk every page: never silently truncate a selector at the first 200 items.
func (c *soaServiceClient) read(ctx context.Context, resource string, filter url.Values) ([]map[string]any, error) {
	ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
	defer cancel()
	q := url.Values{}
	for k, v := range filter {
		q[k] = append([]string(nil), v...)
	}
	q.Set("limit", "200")
	result := make([]map[string]any, 0)
	for offset := 0; offset < 100000; offset += 200 {
		q.Set("offset", itoa(offset))
		rows, err := c.page(ctx, resource, q)
		if err != nil {
			return nil, err
		}
		result = append(result, rows...)
		if len(rows) < 200 {
			return result, nil
		}
	}
	return nil, errors.New("referencias exceden el límite de seguridad; refine la consulta")
}

type soaRequestIDKey struct{}

func (a *App) referenceRows(r *http.Request, resource string, filter url.Values) ([]map[string]any, error) {
	if a.soa != nil {
		return a.soa.read(r.Context(), resource, filter)
	}
	// Explicit monolith compatibility, not a fallback after an HTTP failure.
	query, args, err := soaReferenceQuery(resource, filter)
	if err != nil {
		return nil, err
	}
	return qAll(a.db, query, args...)
}

func (a *App) referenceOptions(r *http.Request, resource string) ([]Opt, error) {
	rows, err := a.referenceRows(r, resource, nil)
	if err != nil {
		return nil, err
	}
	result := make([]Opt, 0, len(rows))
	for _, row := range rows {
		result = append(result, Opt{Value: strVal(row["codigo"]), Label: strVal(row["nombre"])})
	}
	return result, nil
}

func soaDependencyUnavailable(w http.ResponseWriter, r *http.Request, err error) {
	// No database details, credentials or upstream error body in the browser.
	w.Header().Set("Retry-After", "5")
	http.Error(w, "No se pudo consultar un servicio necesario. No se guardaron cambios. Intenta nuevamente.", http.StatusServiceUnavailable)
}
