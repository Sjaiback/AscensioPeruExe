package handlers

import (
	"context"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"regexp"
	"strings"
	"time"

	"ascencio/backend/internal/providers"
)

var nonDigits = regexp.MustCompile(`\D`)

func isDocNumber(v string) bool {
	v = nonDigits.ReplaceAllString(v, "")
	return len(v) == 8 || len(v) == 11
}

func (a *App) writeJSON(c *Ctx, status int, v any) {
	c.SES.Save(c.W)
	c.W.Header().Set("Content-Type", "application/json; charset=utf-8")
	c.W.WriteHeader(status)
	_ = json.NewEncoder(c.W).Encode(v)
}

// ---- lookup de documentos (RENIEC / SUNAT) ------------------------------------------------

func (a *App) HandleDocumentLookup(c *Ctx) {
	if !c.SES.VerifyCSRF(c.R.URL.Query().Get("csrf")) {
		a.writeJSON(c, http.StatusForbidden, map[string]any{"ok": false, "error": "csrf"})
		return
	}
	number := nonDigits.ReplaceAllString(c.R.URL.Query().Get("number"), "")
	if len(number) != 8 && len(number) != 11 {
		a.writeJSON(c, http.StatusBadRequest, map[string]any{"ok": false, "error": "invalid"})
		return
	}
	ctx, cancel := context.WithTimeout(c.R.Context(), 12*time.Second)
	defer cancel()
	res, err := providers.LookupDocument(ctx, a.CFG, number)
	if err != nil {
		if errors.Is(err, providers.ErrNotConfigured) {
			a.writeJSON(c, http.StatusServiceUnavailable, map[string]any{"ok": false, "error": "no_configurado"})
		} else {
			msg := ""
			var unav *providers.UnavailableError
			if errors.As(err, &unav) {
				msg = unav.Msg
			}
			a.writeJSON(c, http.StatusBadGateway, map[string]any{"ok": false, "error": "no_disponible", "message": msg})
		}
		return
	}
	out := map[string]any{"ok": true, "type": res.Kind, "number": res.Number, "name": res.Name, "address": res.Address, "email": "", "phone": ""}
	// A document lookup must not disclose another customer's private contact data.
	if c.Customer != nil && c.Customer.DocumentNumber == number {
		out["email"] = c.Customer.Email
		out["phone"] = c.Customer.Phone
	}
	a.writeJSON(c, http.StatusOK, out)
}

// ---- búsqueda de direcciones (OpenStreetMap Nominatim) --	----------------------------------------

func (a *App) HandleAddressSearch(c *Ctx) {
	if !c.SES.VerifyCSRF(c.R.URL.Query().Get("csrf")) {
		a.writeJSON(c, http.StatusForbidden, map[string]any{"ok": false, "error": "csrf"})
		return
	}
	q := strings.TrimSpace(c.R.URL.Query().Get("q"))
	if len(q) < 4 {
		a.writeJSON(c, http.StatusBadRequest, map[string]any{"ok": false, "error": "short"})
		return
	}
	ctx, cancel := context.WithTimeout(c.R.Context(), 12*time.Second)
	defer cancel()
	hits, err := providers.SearchAddress(ctx, a.CFG, q)
	if err != nil {
		a.writeJSON(c, http.StatusBadGateway, map[string]any{"ok": false, "error": "no_disponible"})
		return
	}
	items := make([]map[string]any, 0, len(hits))
	for _, h := range hits {
		items = append(items, map[string]any{
			"label":    h.Label,
			"region":   h.Region,
			"city":     h.City,
			"address":  h.Address,
			"postcode": h.Postcode,
			"lat":      h.Lat,
			"lon":      h.Lon,
		})
	}
	a.writeJSON(c, http.StatusOK, map[string]any{"ok": true, "hits": items})
}

// ---- acceso con Google (OAuth 2.0) -------------------------------------------------------------------

const googleCallbackPath = "cliente-acceso/google/callback"

func (a *App) HandleGoogleStart(c *Ctx) {
	if !a.CFG.GoogleEnabled() {
		http.NotFound(c.W, c.R)
		return
	}
	if c.Customer != nil {
		a.redirect(c, a.frontendURL("es"))
		return
	}
	state, err := providers.RandomToken(18)
	if err != nil {
		http.Error(c.W, "Error interno del servidor", http.StatusInternalServerError)
		return
	}
	c.SES.SetOAuthState(state)
	a.redirect(c, providers.GoogleAuthURL(a.CFG, state, a.frontendURL("backend-pages/"+googleCallbackPath)))
}

func (a *App) HandleGoogleCallback(c *Ctx) {
	if !a.CFG.GoogleEnabled() {
		http.NotFound(c.W, c.R)
		return
	}
	if oor := c.R.URL.Query().Get("error"); oor != "" {
		a.redirect(c, a.frontendURL("es?social_error=1"))
		return
	}
	state := c.R.URL.Query().Get("state")
	code := c.R.URL.Query().Get("code")
	if state == "" || code == "" || state != c.SES.OAuthState() {
		http.Error(c.W, "Estado de verificación inválido.", http.StatusBadRequest)
		return
	}
	c.SES.SetOAuthState("")

	ctx, cancel := context.WithTimeout(c.R.Context(), 15*time.Second)
	defer cancel()
	access, err := providers.GoogleExchange(ctx, a.CFG, code, a.frontendURL("backend-pages/"+googleCallbackPath))
	if err != nil {
		log.Printf("[social-auth] provider=google stage=token_exchange error_type=%T", err)
		a.redirect(c, a.frontendURL("es?social_error=1"))
		return
	}
	user, err := providers.GoogleUserInfo(ctx, a.CFG, access)
	if err != nil || user == nil || user.ID == "" {
		log.Printf("[social-auth] provider=google stage=user_info error_type=%T", err)
		a.redirect(c, a.frontendURL("es?social_error=1"))
		return
	}
	a.finishSocialLogin(c, "google", user.ID, user.Email, user.Name, user.FirstName, user.LastName, user.Verified)
}

func (a *App) socialStart(c *Ctx, provider string) {
	var enabled bool
	switch provider {
	case "github":
		enabled = a.CFG.GithubEnabled()
	case "facebook":
		enabled = a.CFG.FacebookEnabled()
	}
	if !enabled {
		http.NotFound(c.W, c.R)
		return
	}
	if c.Customer != nil {
		a.redirect(c, a.frontendURL("es"))
		return
	}
	state, err := providers.RandomToken(18)
	if err != nil {
		http.Error(c.W, "Error interno del servidor", 500)
		return
	}
	c.SES.SetOAuthState(provider + ":" + state)
	callback := a.frontendURL("backend-pages/cliente-acceso/" + provider + "/callback")
	if provider == "github" {
		a.redirect(c, providers.GithubAuthURL(a.CFG, provider+":"+state, callback))
	} else {
		a.redirect(c, providers.FacebookAuthURL(a.CFG, provider+":"+state, callback))
	}
}
func (a *App) socialCallback(c *Ctx, provider string) {
	var enabled bool
	switch provider {
	case "github":
		enabled = a.CFG.GithubEnabled()
	case "facebook":
		enabled = a.CFG.FacebookEnabled()
	}
	if !enabled {
		http.NotFound(c.W, c.R)
		return
	}
	if oor := c.R.URL.Query().Get("error"); oor != "" {
		log.Printf("[%s] oauth error: %s %s", provider, oor, c.R.URL.Query().Get("error_description"))
		a.redirect(c, a.frontendURL("es?social_error=1"))
		return
	}
	state, code := c.R.URL.Query().Get("state"), c.R.URL.Query().Get("code")
	if state == "" || code == "" || state != c.SES.OAuthState() {
		http.Error(c.W, "Estado de verificación inválido.", 400)
		return
	}
	c.SES.SetOAuthState("")
	ctx, cancel := context.WithTimeout(c.R.Context(), 15*time.Second)
	defer cancel()
	var access string
	var err error
	callback := a.frontendURL("backend-pages/cliente-acceso/" + provider + "/callback")
	if provider == "github" {
		access, err = providers.GithubExchange(ctx, a.CFG, code, callback)
	} else {
		access, err = providers.FacebookExchange(ctx, a.CFG, code, callback)
	}
	if err != nil {
		a.redirect(c, a.frontendURL("es?social_error=1"))
		return
	}
	var user *providers.SocialUser
	if provider == "github" {
		user, err = providers.GithubUserInfo(ctx, access)
	} else {
		user, err = providers.FacebookUserInfo(ctx, access)
	}
	if err != nil || user == nil || user.ID == "" {
		a.redirect(c, a.frontendURL("es?social_error=1"))
		return
	}
	a.finishSocialLogin(c, provider, user.ID, user.Email, user.Name, user.FirstName, user.LastName, user.EmailVerified)
}
func (a *App) HandleGithubStart(c *Ctx)      { a.socialStart(c, "github") }
func (a *App) HandleGithubCallback(c *Ctx)   { a.socialCallback(c, "github") }
func (a *App) HandleFacebookStart(c *Ctx)    { a.socialStart(c, "facebook") }
func (a *App) HandleFacebookCallback(c *Ctx) { a.socialCallback(c, "facebook") }
