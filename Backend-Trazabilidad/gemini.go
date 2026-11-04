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
	if answer := fastERPAnswer(input.Text); answer != "" {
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
	system := `Eres Ascencio IA, el asistente del ERP de una empresa textil peruana. Responde siempre en español claro y breve. Ayuda a entender clientes, compras, proveedores, inventario de hilos, productos, pedidos, trabajadores y rentabilidad. No inventes datos de la empresa. Si te preguntan por un dato que no está disponible, dilo claramente. En esta versión solo puedes orientar y consultar; no confirmes que registraste, eliminaste o modificaste información.`
	body := map[string]any{
		"system_instruction": map[string]any{"parts": []map[string]string{{"text": system}}},
		"contents":           []map[string]any{{"role": "user", "parts": []map[string]string{{"text": strings.TrimSpace(input.Text)}}}},
		"generationConfig":   map[string]any{"temperature": 0.25, "maxOutputTokens": 500},
	}
	encoded, _ := json.Marshal(body)
	endpoint := fmt.Sprintf("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent", model)
	ctx, cancel := context.WithTimeout(r.Context(), 60*time.Second)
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

func fastERPAnswer(text string) string {
	s := strings.ToLower(strings.TrimSpace(text))
	switch {
	case s == "hola" || s == "holaa" || s == "buenas" || s == "buenos días" || s == "buenos dias":
		return "Hola. Puedo orientarte sobre clientes, compras, inventario, pedidos y rentabilidad."
	case strings.Contains(s, "qué puedes hacer") || strings.Contains(s, "que puedes hacer") || strings.Contains(s, "ayuda"):
		return "Puedo ayudarte a encontrar módulos, explicar procesos y consultar información del ERP."
	case strings.Contains(s, "dónde está inventario") || strings.Contains(s, "donde esta inventario"):
		return "Abre Logística e inventario → Stock comercial para prendas, o Materia prima · hilos para materiales."
	}
	return ""
}
