package providers

import (
	"context"
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"ascencio/backend/internal/config"
)

var (
	ErrNotConfigured = errors.New("proveedor no configurado")
	ErrUnavailable   = errors.New("el servicio externo no está disponible")
	ErrInvalidNumber = errors.New("documento inválido")
)

type UnavailableError struct{ Msg string }

func (e *UnavailableError) Error() string {
	if e.Msg != "" {
		return e.Msg
	}
	return ErrUnavailable.Error()
}

func (e *UnavailableError) Unwrap() error { return ErrUnavailable }

var httpClient = &http.Client{Timeout: 12 * time.Second}

// ---- documentos: DNI (RENIEC) y RUC (SUNAT) vía APISPERU -----------------------------------------------------

type DocResult struct {
	Kind    string // DNI | RUC
	Number  string
	Name    string // DNI: nombre + apellidos · RUC: razón social
	Address string // solo RUC
}

func LookupDocument(ctx context.Context, cfg *config.Config, number string) (*DocResult, error) {
	if !cfg.DocsEnabled() {
		return nil, ErrNotConfigured
	}
	kind := ""
	switch len(number) {
	case 8:
		kind = "dni"
	case 11:
		kind = "ruc"
	default:
		return nil, ErrInvalidNumber
	}
	u := fmt.Sprintf("%s/%s/%s?token=%s", strings.TrimRight(cfg.DniRucBase, "/"), kind, url.QueryEscape(number), url.QueryEscape(cfg.DniRucToken))
	raw, err := httpGet(ctx, u)
	if err != nil {
		return nil, err
	}
	var body map[string]any
	if err := json.Unmarshal(raw, &body); err != nil {
		return nil, ErrUnavailable
	}
	if msg := firstNonEmpty(body, "message", "error", "msg"); msg != "" {
		return nil, &UnavailableError{Msg: msg}
	}
	res := &DocResult{Number: number, Kind: strings.ToUpper(kind)}
	switch kind {
	case "dni":
		name := joinNonEmpty(" ", firstNonEmpty(body, "nombres", "nombre", "names"),
			firstNonEmpty(body, "apellido_paterno", "apellidoPaterno", "apellidoPaterno"),
			firstNonEmpty(body, "apellido_materno", "apellidoMaterno", "apellidoMaterno"))
		if name == "" {
			return nil, ErrUnavailable
		}
		res.Name = name
		// Algunas respuestas de RENIEC incluyen domicilio; úsalo si está disponible.
		res.Address = firstNonEmpty(body, "direccion", "direccion_completa", "domicilio")
	case "ruc":
		res.Name = firstNonEmpty(body, "razonSocial", "razon_social", "nombreComercial", "nombre_comercial")
		res.Address = firstNonEmpty(body, "direccion", "direccion_completa")
		if res.Name == "" {
			return nil, ErrUnavailable
		}
	}
	return res, nil
}

func firstNonEmpty(m map[string]any, keys ...string) string {
	for _, k := range keys {
		if v, ok := m[k]; ok {
			if s, ok := v.(string); ok && strings.TrimSpace(s) != "" {
				return strings.TrimSpace(s)
			}
		}
	}
	return ""
}

func joinNonEmpty(sep string, parts ...string) string {
	out := make([]string, 0, len(parts))
	for _, p := range parts {
		if p != "" {
			out = append(out, p)
		}
	}
	return strings.Join(out, sep)
}

// ---- direcciones: OpenStreetMap Nominatim (sin clave) ----------------------------------------------------------

type AddressHit struct {
	Label    string
	Region   string
	City     string
	Address  string
	Postcode string
	Lat      float64
	Lon      float64
}

func SearchAddress(ctx context.Context, cfg *config.Config, q string) ([]AddressHit, error) {
	if len(strings.TrimSpace(q)) < 4 {
		return nil, errors.New("consulta muy corta")
	}
	u := fmt.Sprintf("%s/search?format=jsonv2&accept-language=es&addressdetails=1&limit=6&q=%s",
		strings.TrimRight(cfg.NominatimBase, "/"), url.QueryEscape(strings.TrimSpace(q)))
	if cfg.NominatimEmail != "" {
		u += "&email=" + url.QueryEscape(cfg.NominatimEmail)
	}
	raw, err := httpGet(ctx, u)
	if err != nil {
		return nil, err
	}
	var items []struct {
		DisplayName string `json:"display_name"`
		Lat         string `json:"lat"`
		Lon         string `json:"lon"`
		Address     struct {
			Road         string `json:"road"`
			HouseNumber  string `json:"house_number"`
			Postcode     string `json:"postcode"`
			State        string `json:"state"`
			Region       string `json:"region"`
			Province     string `json:"province"`
			City         string `json:"city"`
			District     string `json:"district"`
			Town         string `json:"town"`
			Municipality string `json:"municipality"`
			County       string `json:"county"`
		} `json:"address"`
	}
	if err := json.Unmarshal(raw, &items); err != nil {
		return nil, ErrUnavailable
	}
	out := make([]AddressHit, 0, len(items))
	for _, it := range items {
		h := AddressHit{
			Label:    it.DisplayName,
			Region:   firstStr(it.Address.State, it.Address.Region),
			City:     firstStr(it.Address.District, it.Address.Town, it.Address.City, it.Address.Municipality, it.Address.Province, it.Address.County),
			Address:  joinNonEmpty(" ", it.Address.Road, it.Address.HouseNumber),
			Postcode: it.Address.Postcode,
		}
		h.Lat, _ = strconv.ParseFloat(it.Lat, 64)
		h.Lon, _ = strconv.ParseFloat(it.Lon, 64)
		out = append(out, h)
	}
	return out, nil
}

func firstStr(vals ...string) string {
	for _, v := range vals {
		if strings.TrimSpace(v) != "" {
			return strings.TrimSpace(v)
		}
	}
	return ""
}

// ---- autenticación Google (OAuth 2.0 hand-rolled) -----------------------------------------------------------------

const (
	googleAuthURL  = "https://accounts.google.com/o/oauth2/v2/auth"
	googleTokenURL = "https://oauth2.googleapis.com/token"
	googleUserInfo = "https://www.googleapis.com/oauth2/v2/userinfo"
)

func GoogleAuthURL(cfg *config.Config, state, redirectURI string) string {
	v := url.Values{}
	v.Set("client_id", cfg.GoogleClientID)
	v.Set("redirect_uri", redirectURI)
	v.Set("response_type", "code")
	v.Set("scope", "openid email profile")
	v.Set("state", state)
	v.Set("prompt", "select_account")
	return googleAuthURL + "?" + v.Encode()
}

func GoogleExchange(ctx context.Context, cfg *config.Config, code, redirectURI string) (string, error) {
	form := url.Values{}
	form.Set("code", code)
	form.Set("client_id", cfg.GoogleClientID)
	form.Set("client_secret", cfg.GoogleClientSecret)
	form.Set("redirect_uri", redirectURI)
	form.Set("grant_type", "authorization_code")
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, googleTokenURL, strings.NewReader(form.Encode()))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	resp, err := httpClient.Do(req)
	if err != nil {
		return "", ErrUnavailable
	}
	defer resp.Body.Close()
	var token struct {
		AccessToken string `json:"access_token"`
		Error       string `json:"error"`
	}
	if err := json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&token); err != nil {
		return "", ErrUnavailable
	}
	if token.Error != "" || token.AccessToken == "" {
		return "", ErrUnavailable
	}
	return token.AccessToken, nil
}

type GoogleUser struct {
	ID string `json:"id"`
	FirstName string `json:"given_name"`
	LastName string `json:"family_name"`
	Email    string `json:"email"`
	Name     string `json:"name"`
	Picture  string `json:"picture"`
	Verified bool   `json:"verified_email"`
}

func GoogleUserInfo(ctx context.Context, _ *config.Config, accessToken string) (*GoogleUser, error) {
	u := googleUserInfo + "?access_token=" + url.QueryEscape(accessToken)
	raw, err := httpGet(ctx, u)
	if err != nil {
		return nil, err
	}
	var user GoogleUser
	if err := json.Unmarshal(raw, &user); err != nil || user.Email == "" {
		return nil, ErrUnavailable
	}
	return &user, nil
}

// Generic OAuth helpers for GitHub and Facebook. They intentionally use the
// provider APIs directly so no SDK or browser extension is required.
type SocialUser struct{ ID, Name, Email, FirstName, LastName string; EmailVerified bool }

func GithubAuthURL(cfg *config.Config, state, redirectURI string) string {
	v := url.Values{}
	v.Set("client_id", cfg.GithubClientID)
	v.Set("redirect_uri", redirectURI)
	v.Set("scope", "read:user user:email")
	v.Set("state", state)
	return "https://github.com/login/oauth/authorize?" + v.Encode()
}
func GithubExchange(ctx context.Context, cfg *config.Config, code, redirectURI string) (string, error) {
	form := url.Values{}
	form.Set("client_id", cfg.GithubClientID)
	form.Set("client_secret", cfg.GithubClientSecret)
	form.Set("code", code)
	form.Set("redirect_uri", redirectURI)
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, "https://github.com/login/oauth/access_token", strings.NewReader(form.Encode()))
	if err != nil {
		return "", err
	}
	req.Header.Set("Accept", "application/json")
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode >= 300 {
		return "", fmt.Errorf("github token status %s", resp.Status)
	}
	var payload struct {
		AccessToken string `json:"access_token"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&payload); err != nil {
		return "", err
	}
	if payload.AccessToken == "" {
		return "", errors.New("github token missing")
	}
	return payload.AccessToken, nil
}
func GithubUserInfo(ctx context.Context, accessToken string) (*SocialUser, error) {
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://api.github.com/user", nil)
	req.Header.Set("Authorization", "Bearer "+accessToken)
	req.Header.Set("Accept", "application/vnd.github+json")
	req.Header.Set("User-Agent", "ascencio-backend")
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode >= 300 {
		return nil, fmt.Errorf("github user status %s", resp.Status)
	}
	var u struct {
		ID    int64  `json:"id"`
		Name  string `json:"name"`
		Login string `json:"login"`
		Email string `json:"email"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&u); err != nil {
		return nil, err
	}
	// Always use /user/emails: the public email does not include verification.
	u.Email = ""
	{
		req, _ = http.NewRequestWithContext(ctx, http.MethodGet, "https://api.github.com/user/emails", nil)
		req.Header.Set("Authorization", "Bearer "+accessToken)
		req.Header.Set("Accept", "application/vnd.github+json")
		req.Header.Set("User-Agent", "ascencio-backend")
		r2, e := http.DefaultClient.Do(req)
		if e == nil && r2.StatusCode==http.StatusOK {
			defer r2.Body.Close()
			var emails []struct {
				Email    string `json:"email"`
				Primary  bool   `json:"primary"`
				Verified bool   `json:"verified"`
			}
			if json.NewDecoder(r2.Body).Decode(&emails) == nil {
				for _, e := range emails {
					if e.Verified && (e.Primary || u.Email == "") {
						u.Email = e.Email
						if e.Primary {
							break
						}
					}
				}
			}
		}
		if e==nil && r2.StatusCode!=http.StatusOK { r2.Body.Close() }
	}
	name := strings.TrimSpace(u.Name)
	if name == "" {
		name = u.Login
	}
	return &SocialUser{ID: strconv.FormatInt(u.ID, 10), Name: name, Email: u.Email,EmailVerified:u.Email!=""}, nil
}

func FacebookAuthURL(cfg *config.Config, state, redirectURI string) string {
	v := url.Values{}
	v.Set("client_id", cfg.FacebookClientID)
	v.Set("redirect_uri", redirectURI)
	v.Set("state", state)
	v.Set("scope", "email,public_profile")
	return "https://www.facebook.com/v19.0/dialog/oauth?" + v.Encode()
}
func FacebookExchange(ctx context.Context, cfg *config.Config, code, redirectURI string) (string, error) {
	v := url.Values{}
	v.Set("client_id", cfg.FacebookClientID)
	v.Set("client_secret", cfg.FacebookClientSecret)
	v.Set("redirect_uri", redirectURI)
	v.Set("code", code)
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, "https://graph.facebook.com/v19.0/oauth/access_token?"+v.Encode(), nil)
	if err != nil {
		return "", err
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode >= 300 {
		return "", fmt.Errorf("facebook token status %s", resp.Status)
	}
	var p struct {
		AccessToken string `json:"access_token"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&p); err != nil {
		return "", err
	}
	if p.AccessToken == "" {
		return "", errors.New("facebook token missing")
	}
	return p.AccessToken, nil
}
func FacebookUserInfo(ctx context.Context, accessToken string) (*SocialUser, error) {
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://graph.facebook.com/me?fields=id,name,first_name,last_name,email", nil)
	req.Header.Set("Authorization","Bearer "+accessToken)
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode >= 300 {
		return nil, fmt.Errorf("facebook user status %s", resp.Status)
	}
	var u struct {
		ID    string `json:"id"`
		Name  string `json:"name"`
		Email string `json:"email"`
		FirstName string `json:"first_name"`
		LastName string `json:"last_name"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&u); err != nil {
		return nil, err
	}
	return &SocialUser{ID: u.ID, Name: u.Name, Email: u.Email,FirstName:u.FirstName,LastName:u.LastName}, nil
}

// ---- utilidades -------------------------------------------------------------------------------------------------

func httpGet(ctx context.Context, u string) ([]byte, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("User-Agent", "AscencioPeru/1.0 (contacto@ascencioperu.com)")
	req.Header.Set("Accept", "application/json")
	resp, err := httpClient.Do(req)
	if err != nil {
		return nil, ErrUnavailable
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		io.Copy(io.Discard, resp.Body)
		return nil, ErrUnavailable
	}
	return io.ReadAll(io.LimitReader(resp.Body, 2<<20))
}

func RandomToken(n int) (string, error) {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	return base64.RawURLEncoding.EncodeToString(b), nil
}
