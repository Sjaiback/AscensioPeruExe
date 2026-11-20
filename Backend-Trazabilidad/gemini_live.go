package main

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"os"
	"strings"
	"time"
)

// hGeminiLiveToken entrega un token efímero para el navegador sin exponer la
// clave permanente del backend. Solo permite una sesión de audio Live.
func (a *App) hGeminiLiveToken(w http.ResponseWriter, r *http.Request) {
	key := strings.TrimSpace(os.Getenv("GEMINI_API_KEY"))
	if key == "" {
		http.Error(w, "Gemini no está configurado", http.StatusServiceUnavailable)
		return
	}
	model := strings.TrimSpace(os.Getenv("GEMINI_LIVE_MODEL"))
	if model == "" {
		model = "gemini-3.8-live"
	}
	now := time.Now().UTC()
	body := map[string]any{
		"uses": 1, "expireTime": now.Add(30 * time.Minute).Format(time.RFC3339),
		"newSessionExpireTime": now.Add(time.Minute).Format(time.RFC3339),
	}
	encoded, _ := json.Marshal(body)
	ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
	defer cancel()
	// La provisión de tokens efímeros se mantiene en v1alpha aunque la sesión
	// WebSocket posterior use el endpoint v1beta.
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, "https://generativelanguage.googleapis.com/v1alpha/auth_tokens", bytes.NewReader(encoded))
	if err != nil {
		http.Error(w, "No se pudo preparar Gemini Live", http.StatusInternalServerError)
		return
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("x-goog-api-key", key)
	res, err := http.DefaultClient.Do(req)
	if err != nil {
		http.Error(w, "Gemini Live no está disponible", http.StatusBadGateway)
		return
	}
	defer res.Body.Close()
	if res.StatusCode < 200 || res.StatusCode >= 300 {
		http.Error(w, "Gemini Live rechazó la sesión", http.StatusBadGateway)
		return
	}
	var token struct {
		Name string `json:"name"`
	}
	if err := json.NewDecoder(res.Body).Decode(&token); err != nil || token.Name == "" {
		http.Error(w, "Gemini Live no devolvió un token", http.StatusBadGateway)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]string{"token": token.Name, "model": model})
}
