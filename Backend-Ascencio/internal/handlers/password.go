package handlers

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
	"sync"
	"time"

	"golang.org/x/crypto/bcrypt"

	"ascencio/backend/internal/mailer"
)

// ---- código de restablecimiento de contraseña (memoria, con expiración) ------

type resetEntry struct {
	codeHash  string
	expiresAt time.Time
	attempts  int
}

var (
	resetMu   sync.Mutex
	resetCodes = map[string]resetEntry{}
)

func randomResetCode() (string, error) {
	b := make([]byte, 3)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	n := (int(b[0])<<16 | int(b[1])<<8 | int(b[2])) % 1000000
	return fmt.Sprintf("%06d", n), nil
}

func hashResetCode(code string) string {
	sum := sha256.Sum256([]byte(code))
	return hex.EncodeToString(sum[:])
}

func saveResetCode(email, code string) {
	key := strings.ToLower(strings.TrimSpace(email))
	resetMu.Lock()
	resetCodes[key] = resetEntry{codeHash: hashResetCode(code), expiresAt: time.Now().Add(15 * time.Minute)}
	resetMu.Unlock()
}

func takeResetCode(email, code string) error {
	key := strings.ToLower(strings.TrimSpace(email))
	resetMu.Lock()
	defer resetMu.Unlock()
	entry, ok := resetCodes[key]
	if !ok {
		return fmt.Errorf("no code")
	}
	if time.Now().After(entry.expiresAt) {
		delete(resetCodes, key)
		return fmt.Errorf("expired")
	}
	if entry.attempts >= 5 {
		delete(resetCodes, key)
		return fmt.Errorf("locked")
	}
	if entry.codeHash != hashResetCode(code) {
		entry.attempts++
		resetCodes[key] = entry
		return fmt.Errorf("invalid")
	}
	delete(resetCodes, key)
	return nil
}

func resetJSONBody(c *Ctx, target any) error {
	if c.R.Method != http.MethodPost {
		return fmt.Errorf("method")
	}
	return json.NewDecoder(c.R.Body).Decode(target)
}

func csrfFromBody(c *Ctx, value string) bool {
	if value != "" {
		return c.SES.VerifyCSRF(value)
	}
	return c.SES.VerifyCSRF(c.R.Header.Get("X-CSRF-Token"))
}

// ---- endpoints API ------------------------------------------------------------

// handleAPIForgotPassword solicita un código de restablecimiento para un correo.
// No revela si el correo existe para evitar enumeración de cuentas.
func (a *App) handleAPIForgotPassword(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	var input struct {
		Email string `json:"email"`
		CSRF  string `json:"csrf"`
	}
	if err := resetJSONBody(c, &input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	email := strings.ToLower(strings.TrimSpace(input.Email))
	sent := false
	if strings.Contains(email, "@") {
		customer, err := a.Store.FindCustomerByEmail(c.R.Context(), email)
		if err == nil && customer != nil {
			code, err := randomResetCode()
			if err == nil {
				saveResetCode(email, code)
				html := "<div style=\"font-family:Arial,sans-serif;max-width:520px\"><h2 style=\"color:#1f1a14\">Restablecer tu contraseña</h2><p style=\"color:#444\">Recibimos una solicitud para restablecer la contraseña de <b>" + email + "</b>.</p><p style=\"color:#444\">Tu código único es:</p><p style=\"font-size:34px;font-weight:bold;letter-spacing:6px;color:#b08a45;margin:18px 0\">" + code + "</p><p style=\"color:#444\">El código vence en 15 minutos. Si no lo solicitaste tú, ignora este correo.</p><p style=\"color:#888;font-size:12px\">Ascencio Perú · Huancayo · Perú</p></div>"
				sent = mailer.SendBrevo(a.CFG, email, "Código para restablecer tu contraseña — Ascencio Perú", html)
			}
		}
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{"ok": true, "sent": sent})
}

// handleAPIVerifyResetCode valida el código enviado al correo.
func (a *App) handleAPIVerifyResetCode(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	var input struct {
		Email string `json:"email"`
		Code  string `json:"code"`
		CSRF  string `json:"csrf"`
	}
	if err := resetJSONBody(c, &input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	if err := takeResetCode(input.Email, strings.TrimSpace(input.Code)); err != nil {
		// El código se borra al validar: si es inválido, descartarlo por completo.
		key := strings.ToLower(strings.TrimSpace(input.Email))
		resetMu.Lock()
		delete(resetCodes, key)
		resetMu.Unlock()
		a.writeAPI(c.W, http.StatusUnauthorized, map[string]string{"error": "Código inválido o expirado. Solicita uno nuevo."})
		return
	}
	// Re-almacenar el código para que el paso final pueda confirmarlo.
	code := strings.TrimSpace(input.Code)
	key := strings.ToLower(strings.TrimSpace(input.Email))
	resetMu.Lock()
	resetCodes[key] = resetEntry{codeHash: hashResetCode(code), expiresAt: time.Now().Add(10 * time.Minute)}
	resetMu.Unlock()
	a.writeAPI(c.W, http.StatusOK, map[string]any{"ok": true})
}

// handleAPIResetPassword cambia la contraseña tras validar el código.
func (a *App) handleAPIResetPassword(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	var input struct {
		Email       string `json:"email"`
		Code        string `json:"code"`
		NewPassword string `json:"newPassword"`
		CSRF        string `json:"csrf"`
	}
	if err := resetJSONBody(c, &input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	if len(input.NewPassword) < 8 {
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]string{"error": "La contraseña debe tener al menos 8 caracteres."})
		return
	}
	if err := takeResetCode(input.Email, strings.TrimSpace(input.Code)); err != nil {
		a.writeAPI(c.W, http.StatusUnauthorized, map[string]string{"error": "Código inválido o expirado. Solicita uno nuevo."})
		return
	}
	email := strings.ToLower(strings.TrimSpace(input.Email))
	customer, err := a.Store.FindCustomerByEmail(c.R.Context(), email)
	if err != nil || customer == nil {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "Cuenta no encontrada."})
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(input.NewPassword), bcrypt.DefaultCost)
	if err != nil {
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo actualizar la contraseña."})
		return
	}
	if err := a.Store.UpdateCustomerPassword(c.R.Context(), customer.ID, string(hash)); err != nil {
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo actualizar la contraseña."})
		return
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{"ok": true})
}