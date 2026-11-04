package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

// hERPVoice genera audio local con Piper. Si no hay modelo configurado, el
// navegador conserva su fallback SpeechSynthesis.
func (a *App) hERPVoice(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		w.WriteHeader(http.StatusMethodNotAllowed)
		return
	}
	var payload struct {
		Text string `json:"text"`
	}
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192)).Decode(&payload); err != nil || strings.TrimSpace(payload.Text) == "" {
		http.Error(w, "texto inválido", http.StatusBadRequest)
		return
	}
	text := strings.TrimSpace(payload.Text)
	if len(text) > 1200 {
		text = text[:1200]
	}
	edgeBin := strings.TrimSpace(os.Getenv("EDGE_TTS_BIN"))
	voice := strings.TrimSpace(os.Getenv("EDGE_TTS_VOICE"))
	bin := strings.TrimSpace(os.Getenv("PIPER_BIN"))
	model := strings.TrimSpace(os.Getenv("PIPER_MODEL"))
	if edgeBin == "" && (bin == "" || model == "") {
		http.Error(w, "Piper no está configurado", http.StatusServiceUnavailable)
		return
	}
	if edgeBin == "" {
		if _, err := os.Stat(model); err != nil {
			http.Error(w, "modelo de voz no disponible", http.StatusServiceUnavailable)
			return
		}
	}
	tmp, err := os.CreateTemp("", "ascencio-piper-*.wav")
	if err != nil {
		http.Error(w, "no se pudo preparar el audio", http.StatusInternalServerError)
		return
	}
	path := tmp.Name()
	tmp.Close()
	defer os.Remove(path)
	ctx, cancel := context.WithTimeout(r.Context(), 30*time.Second)
	defer cancel()
	contentType := "audio/wav"
	var cmd *exec.Cmd
	if edgeBin != "" {
		if voice == "" {
			voice = "es-MX-JorgeNeural"
		}
		contentType = "audio/mpeg"
		cmd = exec.CommandContext(ctx, edgeBin, "--voice", voice, "--text", text, "--write-media", path)
	} else {
		cmd = exec.CommandContext(ctx, bin, "--model", model, "--output_file", path)
	}
	cmd.Stdin = strings.NewReader(text)
	if output, runErr := cmd.CombinedOutput(); runErr != nil {
		http.Error(w, fmt.Sprintf("Piper no pudo generar la voz: %s", strings.TrimSpace(string(output))), http.StatusBadGateway)
		return
	}
	audio, err := os.ReadFile(filepath.Clean(path))
	if err != nil {
		http.Error(w, "no se pudo leer el audio generado", http.StatusInternalServerError)
		return
	}
	w.Header().Set("Content-Type", contentType)
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(http.StatusOK)
	_, _ = w.Write(audio)
}
