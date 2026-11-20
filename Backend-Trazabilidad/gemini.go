package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"strings"
	"time"
)

type geminiChatRequest struct {
	Text string `json:"text"`
}

type geminiChatResponse struct {
	Candidates []struct {
		Content struct {
			Parts []struct {
				Text string `json:"text"`
			} `json:"parts"`
		} `json:"content"`
	} `json:"candidates"`
}

func (a *App) hERPChat(w http.ResponseWriter, r *http.Request) {
	var input geminiChatRequest
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192)).Decode(&input); err != nil || strings.TrimSpace(input.Text) == "" {
		http.Error(w, "mensaje inválido", http.StatusBadRequest)
		return
	}
	// Respuestas frecuentes no necesitan viajar a Gemini: son instantáneas y
	// dejan el modelo para preguntas que sí requieren razonamiento o contexto.
	if answer := a.fastERPAnswer(input.Text); answer != "" {
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]string{"answer": answer})
		return
	}
	key := strings.TrimSpace(os.Getenv("GEMINI_API_KEY"))
	if key == "" {
		http.Error(w, "Gemini no está configurado", http.StatusServiceUnavailable)
		return
	}
	model := strings.TrimSpace(os.Getenv("GEMINI_MODEL"))
	if model == "" {
		model = "gemini-3.8-flash"
	}
	system := `Eres Ascencio IA, el asistente del ERP de una empresa textil peruana. Responde únicamente lo que el usuario pregunta, en español claro y breve. No agregues ejemplos, saludos largos, estadísticas, recomendaciones ni información adicional que no haya solicitado. Solo consulta y menciona cifras cuando el usuario las pida explícitamente. Puedes usar el contexto real de la base de datos adjunto. Si el contexto no contiene el dato, dilo claramente y no lo inventes. Solo tienes acceso de lectura: no confirmes que registraste, eliminaste o modificaste información. Nunca reveles contraseñas, tokens ni datos personales innecesarios.`
	dbContext := a.erpReadOnlyContext(input.Text)
	body := map[string]any{
		"system_instruction": map[string]any{"parts": []map[string]string{{"text": system}}},
		"contents":           []map[string]any{{"role": "user", "parts": []map[string]string{{"text": strings.TrimSpace(input.Text) + "\n\nContexto actual de la base de datos (solo lectura):\n" + dbContext}}}},
		"generationConfig":   map[string]any{"temperature": 0.2, "maxOutputTokens": 250},
	}
	encoded, _ := json.Marshal(body)
	endpoint := fmt.Sprintf("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent", model)
	ctx, cancel := context.WithTimeout(r.Context(), 20*time.Second)
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(encoded))
	if err != nil {
		http.Error(w, "no se pudo preparar Gemini", http.StatusInternalServerError)
		return
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("x-goog-api-key", key)
	res, err := http.DefaultClient.Do(req)
	if err != nil {
		log.Printf("Gemini request error: %v", err)
		http.Error(w, "Gemini no está disponible en este momento", http.StatusBadGateway)
		return
	}
	defer res.Body.Close()
	if res.StatusCode < 200 || res.StatusCode >= 300 {
		body, _ := io.ReadAll(res.Body)
		log.Printf("Gemini HTTP %d: %s", res.StatusCode, strings.TrimSpace(string(body)))
		http.Error(w, "Gemini rechazó la solicitud", http.StatusBadGateway)
		return
	}
	var output geminiChatResponse
	if err := json.NewDecoder(res.Body).Decode(&output); err != nil || len(output.Candidates) == 0 || len(output.Candidates[0].Content.Parts) == 0 {
		http.Error(w, "Gemini no devolvió una respuesta", http.StatusBadGateway)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]string{"answer": strings.TrimSpace(output.Candidates[0].Content.Parts[0].Text)})
}

// erpReadOnlyContext reúne únicamente datos de consulta y los limita para no
// enviar la base completa al modelo. Todas las consultas son SELECT.
func (a *App) erpReadOnlyContext(question string) string {
	if a == nil || a.db == nil {
		return "No hay conexión disponible a la base de datos."
	}
	sections := map[string]any{}
	q := strings.ToLower(strings.TrimSpace(question))
	queries := map[string]string{
		"pedidos_pendientes": `SELECT p.codigo_pedido,p.fecha_hora_recepcion,p.estado,p.canal_ingreso,p.fecha_entrega_prevista,p.moneda_codigo,COALESCE((SELECT ROUND(SUM(d.cantidad*d.precio_unitario),2) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido),0) AS total FROM pedidos p WHERE p.estado NOT IN ('ENTREGADO','CANCELADO') ORDER BY p.fecha_hora_recepcion DESC NULLS LAST LIMIT 25`,
		"stock_prendas":      `SELECT s.codigo_producto,p.nombre_comercial,COALESCE(s.unidades_disponibles,0) AS unidades_disponibles FROM stock_productos s JOIN productos p ON p.codigo_producto=s.codigo_producto ORDER BY s.unidades_disponibles ASC LIMIT 30`,
		"stock_hilos":        `SELECT h.nombre,h.medida_original,COALESCE(SUM(e.stock_actual),0)*1000 AS gramos_disponibles FROM hilos_catalogo h LEFT JOIN lotes l ON l.codigo_materia=h.codigo_hilo LEFT JOIN vw_existencias e ON e.codigo_lote=l.codigo_lote GROUP BY h.nombre,h.medida_original ORDER BY gramos_disponibles ASC LIMIT 30`,
		"compras_pendientes": `SELECT c.codigo_compra,c.fecha_compra,c.estado,p.razon_social_nombres AS proveedor FROM compras c JOIN proveedores p ON p.codigo_proveedor=c.codigo_proveedor WHERE c.estado NOT IN ('RECIBIDA','CANCELADA') ORDER BY c.fecha_compra DESC NULLS LAST LIMIT 25`,
		"resumen":            `SELECT (SELECT COUNT(*) FROM clientes) AS clientes,(SELECT COUNT(*) FROM productos) AS productos,(SELECT COUNT(*) FROM pedidos WHERE estado NOT IN ('ENTREGADO','CANCELADO')) AS pedidos_pendientes,(SELECT COUNT(*) FROM trabajadores WHERE estado_actual='TRABAJA') AS trabajadores_activos`,
	}
	// Solo consulta el dominio relacionado con la pregunta. Evita cargar toda la
	// base y reduce el tiempo y el contexto enviado al modelo.
	wanted := map[string]bool{}
	if strings.Contains(q, "pedido") || strings.Contains(q, "venta") || strings.Contains(q, "despacho") {
		wanted["pedidos_pendientes"] = true
	}
	if strings.Contains(q, "stock") || strings.Contains(q, "prenda") || strings.Contains(q, "producto") {
		wanted["stock_prendas"] = true
	}
	if strings.Contains(q, "hilo") || strings.Contains(q, "materia") {
		wanted["stock_hilos"] = true
	}
	if strings.Contains(q, "compra") || strings.Contains(q, "proveedor") {
		wanted["compras_pendientes"] = true
	}
	if strings.Contains(q, "cliente") || strings.Contains(q, "trabajador") || strings.Contains(q, "resumen") || strings.Contains(q, "cuánt") || strings.Contains(q, "cuant") || strings.Contains(q, "total") || strings.Contains(q, "cantidad") {
		wanted["resumen"] = true
	}
	if len(wanted) == 0 {
		wanted["resumen"] = true
	}
	for name, query := range queries {
		if !wanted[name] {
			continue
		}
		if rows, err := qAll(a.db, query); err == nil {
			sections[name] = rows
		}
	}
	// No envíes el resumen global si la pregunta no solicita cifras. Esto evita
	// que el modelo introduzca conteos de pedidos/productos como información no pedida.
	if !strings.Contains(q, "cuánt") && !strings.Contains(q, "cuant") && !strings.Contains(q, "resumen") && !strings.Contains(q, "total") && !strings.Contains(q, "cantidad") {
		delete(sections, "resumen")
	}
	encoded, err := json.Marshal(sections)
	if err != nil {
		return "No se pudo preparar el contexto de consulta."
	}
	return string(encoded)
}

func (a *App) fastERPAnswer(text string) string {
	s := strings.ToLower(strings.TrimSpace(text))
	switch {
	case s == "hola" || s == "holaa" || s == "buenas" || s == "buenos días" || s == "buenos dias":
		return "Hola. Puedo orientarte sobre clientes, compras, inventario, pedidos y rentabilidad."
	case strings.Contains(s, "qué puedes hacer") || strings.Contains(s, "que puedes hacer") || strings.Contains(s, "puedes hacer") || strings.Contains(s, "ayuda"):
		return "Puedo ayudarte a encontrar módulos, explicar procesos y consultar información del ERP."
	case strings.Contains(s, "dónde está inventario") || strings.Contains(s, "donde esta inventario"):
		return "Abre Logística e inventario → Stock comercial para prendas, o Materia prima · hilos para materiales."
	case strings.Contains(s, "pedido") && (strings.Contains(s, "pendiente") || strings.Contains(s, "por atender")):
		if a != nil && a.db != nil {
			var total int
			if err := a.db.QueryRow(`SELECT COUNT(*) FROM pedidos WHERE estado NOT IN ('ENTREGADO','CANCELADO')`).Scan(&total); err == nil {
				return fmt.Sprintf("Tienes %d pedido(s) pendiente(s) de atención. Puedes abrir Pedidos para revisar su estado, cliente y entrega.", total)
			}
		}
	case strings.Contains(s, "cuánto stock") || strings.Contains(s, "cuanto stock") || strings.Contains(s, "stock de prendas"):
		if a != nil && a.db != nil {
			var total float64
			if err := a.db.QueryRow(`SELECT COALESCE(SUM(unidades_disponibles),0) FROM stock_productos`).Scan(&total); err == nil {
				return fmt.Sprintf("El stock comercial disponible suma %.0f unidad(es).", total)
			}
		}
	case (strings.Contains(s, "cuántos") || strings.Contains(s, "cuantos") || strings.Contains(s, "cantidad")) && strings.Contains(s, "cliente"):
		if a != nil && a.db != nil {
			var total int
			if err := a.db.QueryRow(`SELECT COUNT(*) FROM clientes`).Scan(&total); err == nil {
				return fmt.Sprintf("Hay %d cliente(s) registrado(s).", total)
			}
		}
	case (strings.Contains(s, "cuántos") || strings.Contains(s, "cuantos") || strings.Contains(s, "cantidad")) && strings.Contains(s, "producto"):
		if a != nil && a.db != nil {
			var total int
			if err := a.db.QueryRow(`SELECT COUNT(*) FROM productos`).Scan(&total); err == nil {
				return fmt.Sprintf("Hay %d producto(s) registrado(s).", total)
			}
		}
	case (strings.Contains(s, "cuántos") || strings.Contains(s, "cuantos") || strings.Contains(s, "cantidad")) && strings.Contains(s, "trabajador"):
		if a != nil && a.db != nil {
			var total int
			if err := a.db.QueryRow(`SELECT COUNT(*) FROM trabajadores WHERE estado_actual='TRABAJA'`).Scan(&total); err == nil {
				return fmt.Sprintf("Hay %d trabajador(es) activo(s).", total)
			}
		}
	}
	return ""
}
