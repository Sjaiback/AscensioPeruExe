package main

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"log"
	"net"
	"net/http"
	"net/url"
	"os"
	"strings"
	"sync"
	"time"

	"golang.org/x/crypto/bcrypt"
)

// El ERP se usa en el taller y no debe quedar abierto: toda petición pasa por
// una sesión firmada. ERP_AUTH=off es una salida explícita solo para demos.
const (
	erpSessionCookie = "erp_sesion"
	erpSessionTTL    = 12 * time.Hour
	erpMaxLoginFails = 5
	erpLoginWindow   = 5 * time.Minute
)

// Hash de referencia válido para comparar aunque el usuario no exista: evita
// revelar por tiempo de respuesta qué nombres de usuario son válidos.
var erpDummyHash = []byte("$2a$10$cKXSP3JsNWBPjMk7CE4PQuZKpBJ5VExjTqBiRWh9.AM4f2CsLYSdK")

type erpSession struct {
	User string `json:"u"`
	Name string `json:"n"`
	Role string `json:"r"`
	Exp  int64  `json:"e"`
}

type erpSessionKey struct{}

func erpAuthDisabled() bool {
	return strings.EqualFold(strings.TrimSpace(os.Getenv("ERP_AUTH")), "off")
}

// erpLocalAdminPassword permite la credencial corta solicitada para el
// desarrollo local, pero únicamente cuando el proceso está explícitamente
// marcado como local. Nunca se habilita por defecto en despliegues reales.
func erpLocalAdminPassword(pass string) bool {
	return pass == "admin" && strings.EqualFold(strings.TrimSpace(os.Getenv("ERP_ALLOW_WEAK_LOCAL_PASSWORD")), "true") && strings.TrimSpace(os.Getenv("ERP_BIND_HOST")) == "127.0.0.1"
}

func erpSessionSecret() []byte { return []byte(os.Getenv("SESSION_SECRET")) }

// requireERPConfig valida la configuración de sesión solo en los procesos que
// atienden navegador: el portal (login) y el ESB (portero).
func requireERPConfig() error {
	if erpAuthDisabled() {
		log.Print("ERP_AUTH=off: el ERP no exige sesión. No lo expongas fuera de este equipo.")
		return nil
	}
	if len(erpSessionSecret()) < 32 {
		return fmt.Errorf("SESSION_SECRET requiere al menos 32 caracteres para firmar la sesión del ERP")
	}
	return nil
}

func erpSignSession(secret []byte, s erpSession) (string, error) {
	payload, err := json.Marshal(s)
	if err != nil {
		return "", err
	}
	body := base64.RawURLEncoding.EncodeToString(payload)
	mac := hmac.New(sha256.New, secret)
	mac.Write([]byte("v1." + body))
	return "v1." + body + "." + base64.RawURLEncoding.EncodeToString(mac.Sum(nil)), nil
}

func erpParseSession(secret []byte, value string) (erpSession, bool) {
	var zero erpSession
	parts := strings.Split(value, ".")
	if len(parts) != 3 || parts[0] != "v1" {
		return zero, false
	}
	mac := hmac.New(sha256.New, secret)
	mac.Write([]byte("v1." + parts[1]))
	expected := base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
	if subtle.ConstantTimeCompare([]byte(expected), []byte(parts[2])) != 1 {
		return zero, false
	}
	payload, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return zero, false
	}
	var s erpSession
	if err = json.Unmarshal(payload, &s); err != nil || s.User == "" || s.Exp < time.Now().Unix() {
		return zero, false
	}
	return s, true
}

func erpSessionFromRequest(r *http.Request) (erpSession, bool) {
	cookie, err := r.Cookie(erpSessionCookie)
	if err != nil || cookie.Value == "" {
		return erpSession{}, false
	}
	return erpParseSession(erpSessionSecret(), cookie.Value)
}

func erpSessionFromContext(ctx context.Context) (erpSession, bool) {
	s, ok := ctx.Value(erpSessionKey{}).(erpSession)
	return s, ok
}

func erpRoleLabel(role string) string {
	switch role {
	case "admin":
		return "Administrador"
	case "consulta":
		return "Solo consulta"
	default:
		return "Operador"
	}
}

// erpPublicPath lista lo que debe funcionar sin sesión: el propio login, los
// assets, el estado del bus y la tienda pública.
func erpPublicPath(path string) bool {
	switch {
	case path == "/login", path == "/logout", path == "/favicon.ico":
		return true
	case strings.HasPrefix(path, "/assets/"), strings.HasPrefix(path, "/internal/"):
		return true
	case strings.HasPrefix(path, "/api/soa/v1/"):
		return true // RPC interna: la valida el token de servicio
	case path == "/soa/health", path == "/soa/services", strings.HasPrefix(path, "/soa/services/"), path == "/soa/openapi.json":
		return true
	case soaOwner(path) == "comercio":
		return true // tienda y API pública del ecommerce
	}
	return false
}

func erpWantsHTML(r *http.Request) bool {
	return r.Method == http.MethodGet || strings.Contains(r.Header.Get("Accept"), "text/html")
}

// erpRoleAllows aplica el rol mínimo por sección.
func erpRoleAllows(role, method, path string) bool {
	if role == "admin" {
		return true
	}
	if strings.HasPrefix(path, "/usuarios") || strings.HasPrefix(path, "/auditoria") {
		return false
	}
	if role == "consulta" {
		if method == http.MethodGet || method == http.MethodHead {
			return true
		}
		return path == "/cuenta/contrasena" || path == "/logout"
	}
	return true // operador
}

// erpAuthGate es el portero del ERP. En modo SOA se aplica en el ESB; en modo
// monolito envuelve el mux completo.
func erpAuthGate(next http.Handler) http.Handler {
	if erpAuthDisabled() {
		return next
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// Nunca se confía en una cabecera de identidad enviada por el cliente.
		r.Header.Del("X-ERP-User")
		r.Header.Del("X-ERP-Role")
		if erpPublicPath(r.URL.Path) {
			next.ServeHTTP(w, r)
			return
		}
		s, ok := erpSessionFromRequest(r)
		if !ok {
			if erpWantsHTML(r) {
				status := http.StatusFound
				if r.Method != http.MethodGet {
					status = http.StatusSeeOther
				}
				target := "/login"
				if r.Method == http.MethodGet && r.URL.Path != "/" {
					target += "?next=" + url.QueryEscape(r.URL.RequestURI())
				}
				http.Redirect(w, r, target, status)
				return
			}
			w.Header().Set("Content-Type", "application/json; charset=utf-8")
			w.WriteHeader(http.StatusUnauthorized)
			_, _ = w.Write([]byte(`{"error":"unauthorized"}`))
			return
		}
		if !erpRoleAllows(s.Role, r.Method, r.URL.Path) {
			if erpWantsHTML(r) {
				http.Error(w, "Tu rol no permite esta sección.", http.StatusForbidden)
				return
			}
			w.Header().Set("Content-Type", "application/json; charset=utf-8")
			w.WriteHeader(http.StatusForbidden)
			_, _ = w.Write([]byte(`{"error":"forbidden"}`))
			return
		}
		r.Header.Set("X-ERP-User", s.User)
		r.Header.Set("X-ERP-Role", s.Role)
		next.ServeHTTP(w, r.WithContext(context.WithValue(r.Context(), erpSessionKey{}, s)))
	})
}

// ---------------------------------------------------------------- login ----

type erpLoginAttempt struct {
	count int
	until time.Time
}

var (
	erpLoginMu    sync.Mutex
	erpLoginFails = map[string]erpLoginAttempt{}
)

func erpClientIP(r *http.Request) string {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return r.RemoteAddr
	}
	return host
}

func erpLoginBlocked(ip string) bool {
	erpLoginMu.Lock()
	defer erpLoginMu.Unlock()
	attempt, ok := erpLoginFails[ip]
	if !ok {
		return false
	}
	if time.Now().After(attempt.until) {
		delete(erpLoginFails, ip)
		return false
	}
	return attempt.count >= erpMaxLoginFails
}

func erpLoginFailed(ip string) {
	erpLoginMu.Lock()
	defer erpLoginMu.Unlock()
	if len(erpLoginFails) > 1024 {
		erpLoginFails = map[string]erpLoginAttempt{}
	}
	attempt := erpLoginFails[ip]
	attempt.count++
	attempt.until = time.Now().Add(erpLoginWindow)
	erpLoginFails[ip] = attempt
}

func erpLoginSucceeded(ip string) {
	erpLoginMu.Lock()
	delete(erpLoginFails, ip)
	erpLoginMu.Unlock()
}

// safeNext impide redirecciones abiertas: solo rutas internas del ERP.
func safeNext(raw string) string {
	if raw == "" || !strings.HasPrefix(raw, "/") || strings.HasPrefix(raw, "//") || strings.HasPrefix(raw, "/\\") {
		return "/"
	}
	return raw
}

func (a *App) hLoginForm(w http.ResponseWriter, r *http.Request) {
	if erpAuthDisabled() {
		http.Redirect(w, r, "/", http.StatusFound)
		return
	}
	if _, ok := erpSessionFromRequest(r); ok {
		http.Redirect(w, r, safeNext(r.URL.Query().Get("next")), http.StatusFound)
		return
	}
	a.renderStandalone(w, "login", map[string]any{
		"Next":  safeNext(r.URL.Query().Get("next")),
		"Error": "",
	})
}

func (a *App) hLoginSubmit(w http.ResponseWriter, r *http.Request) {
	if erpAuthDisabled() {
		http.Redirect(w, r, "/", http.StatusFound)
		return
	}
	ip := erpClientIP(r)
	user := strings.ToLower(strings.TrimSpace(r.FormValue("usuario")))
	next := safeNext(r.FormValue("next"))
	render := func(status int, message string) {
		w.WriteHeader(status)
		a.renderStandalone(w, "login", map[string]any{"Next": next, "Error": message, "Usuario": user})
	}
	if erpLoginBlocked(ip) {
		render(http.StatusTooManyRequests, "Demasiados intentos. Espera unos minutos antes de volver a probar.")
		return
	}
	var name, role, hash string
	var active bool
	err := a.db.QueryRow(`SELECT nombre, rol, password_hash, activo FROM erp_usuarios WHERE lower(usuario)=?`, user).Scan(&name, &role, &hash, &active)
	if err != nil || !active {
		// Comparación de relleno: el tiempo de respuesta no revela si el usuario existe.
		_ = bcrypt.CompareHashAndPassword(erpDummyHash, []byte(r.FormValue("contrasena")))
		erpLoginFailed(ip)
		render(http.StatusUnauthorized, "Usuario o contraseña incorrectos.")
		return
	}
	if bcrypt.CompareHashAndPassword([]byte(hash), []byte(r.FormValue("contrasena"))) != nil {
		erpLoginFailed(ip)
		render(http.StatusUnauthorized, "Usuario o contraseña incorrectos.")
		return
	}
	erpLoginSucceeded(ip)
	token, err := erpSignSession(erpSessionSecret(), erpSession{
		User: user, Name: name, Role: role, Exp: time.Now().Add(erpSessionTTL).Unix(),
	})
	if err != nil {
		render(http.StatusInternalServerError, "No se pudo iniciar la sesión.")
		return
	}
	http.SetCookie(w, &http.Cookie{
		Name: erpSessionCookie, Value: token, Path: "/", MaxAge: int(erpSessionTTL.Seconds()),
		HttpOnly: true, SameSite: http.SameSiteLaxMode, Secure: r.TLS != nil,
	})
	log.Printf("erp login usuario=%s rol=%s ip=%s", user, role, ip)
	a.erpAudit(user, http.MethodPost, "/login", http.StatusSeeOther, ip)
	http.Redirect(w, r, next, http.StatusSeeOther)
}

func (a *App) hLogout(w http.ResponseWriter, r *http.Request) {
	http.SetCookie(w, &http.Cookie{
		Name: erpSessionCookie, Value: "", Path: "/", MaxAge: -1,
		HttpOnly: true, SameSite: http.SameSiteLaxMode, Secure: r.TLS != nil,
	})
	http.Redirect(w, r, "/login", http.StatusSeeOther)
}

func (a *App) hPasswordForm(w http.ResponseWriter, r *http.Request) {
	a.render(w, r, "cuenta_contrasena", map[string]any{"Nav": nav("/cuenta/contrasena"), "Active": "/cuenta/contrasena"})
}

func (a *App) hPasswordSave(w http.ResponseWriter, r *http.Request) {
	session, ok := erpSessionFromContext(r.Context())
	if !ok {
		// En modo monolito el gate ya la inyecta; como respaldo, se lee la cookie.
		session, ok = erpSessionFromRequest(r)
	}
	if !ok {
		http.Redirect(w, r, "/login", http.StatusSeeOther)
		return
	}
	current := r.FormValue("actual")
	next := r.FormValue("nueva")
	confirm := r.FormValue("confirmar")
	fail := func(message string) {
		a.render(w, r, "cuenta_contrasena", map[string]any{"Nav": nav("/cuenta/contrasena"), "Active": "/cuenta/contrasena", "Error": message})
	}
	if len(next) < 10 {
		fail("La nueva contraseña debe tener al menos 10 caracteres.")
		return
	}
	if next != confirm {
		fail("La confirmación no coincide.")
		return
	}
	var hash string
	if err := a.db.QueryRow(`SELECT password_hash FROM erp_usuarios WHERE lower(usuario)=?`, session.User).Scan(&hash); err != nil {
		fail("No se pudo leer tu cuenta.")
		return
	}
	if bcrypt.CompareHashAndPassword([]byte(hash), []byte(current)) != nil {
		fail("La contraseña actual no es correcta.")
		return
	}
	newHash, err := bcrypt.GenerateFromPassword([]byte(next), bcrypt.DefaultCost)
	if err != nil {
		fail("No se pudo actualizar la contraseña.")
		return
	}
	if _, err = a.db.Exec(`UPDATE erp_usuarios SET password_hash=?, actualizado_el=now() WHERE lower(usuario)=?`, string(newHash), session.User); err != nil {
		fail("No se pudo actualizar la contraseña.")
		return
	}
	log.Printf("erp password cambiada usuario=%s ip=%s", session.User, erpClientIP(r))
	redirectMsg(w, r, "/", "Contraseña actualizada.", "success")
}

// ------------------------------------------------------- alta de usuarios ----

const erpAuthDDL = `
CREATE TABLE IF NOT EXISTS erp_usuarios (
	usuario TEXT PRIMARY KEY,
	nombre TEXT NOT NULL,
	rol TEXT NOT NULL DEFAULT 'operador' CHECK (rol IN ('admin','operador','consulta')),
	password_hash TEXT NOT NULL,
	activo BOOLEAN NOT NULL DEFAULT true,
	creado_el TIMESTAMP NOT NULL DEFAULT now(),
	actualizado_el TIMESTAMP NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS erp_auditoria (
	id BIGSERIAL PRIMARY KEY,
	usuario TEXT NOT NULL,
	metodo TEXT NOT NULL,
	ruta TEXT NOT NULL,
	estado INTEGER NOT NULL,
	ip TEXT NOT NULL,
	creado_el TIMESTAMP NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS erp_auditoria_fecha ON erp_auditoria(creado_el DESC);
`

func (a *App) migrateERPAuth() error {
	_, err := a.db.Exec(erpAuthDDL)
	return err
}

func erpRandomPassword() (string, error) {
	raw := make([]byte, 12)
	if _, err := rand.Read(raw); err != nil {
		return "", err
	}
	return base64.RawURLEncoding.EncodeToString(raw), nil
}

// erpAdminUser es la cuenta administradora que crea el arranque local.
func erpAdminUser() string {
	if user := strings.ToLower(strings.TrimSpace(os.Getenv("ERP_ADMIN_USER"))); user != "" {
		return user
	}
	return "admin"
}

// bootstrapERPAdmin garantiza un administrador utilizable sin pisar una
// contraseña que la persona haya cambiado desde el ERP. Para recuperar el
// acceso se arranca con -ResetAdmin (ERP_RESET_ADMIN=true).
func (a *App) bootstrapERPAdmin() error {
	if erpAuthDisabled() {
		return nil
	}
	user := erpAdminUser()
	reset := strings.EqualFold(strings.TrimSpace(os.Getenv("ERP_RESET_ADMIN")), "true")
	pass := os.Getenv("ERP_ADMIN_PASSWORD")
	var count int
	if err := a.db.QueryRow(`SELECT count(*) FROM erp_usuarios`).Scan(&count); err != nil {
		return err
	}
	if pass == "" {
		if count > 0 && !reset {
			return nil
		}
		generated, err := erpRandomPassword()
		if err != nil {
			return err
		}
		pass = generated
		log.Printf("ERP: se creó %q con la contraseña temporal %q — cámbiala en /cuenta/contrasena", user, pass)
	}
	if len(pass) < 10 && !erpLocalAdminPassword(pass) {
		return fmt.Errorf("ERP_ADMIN_PASSWORD debe tener al menos 10 caracteres")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(pass), bcrypt.DefaultCost)
	if err != nil {
		return err
	}
	if reset {
		if _, err = a.db.Exec(`DELETE FROM erp_usuarios WHERE usuario=$1`, user); err != nil {
			return err
		}
		log.Printf("ERP: se restableció el administrador %q desde ERP_ADMIN_PASSWORD", user)
	}
	_, err = a.db.Exec(`INSERT INTO erp_usuarios(usuario,nombre,rol,password_hash) VALUES($1,$2,'admin',$3)
		ON CONFLICT (usuario) DO NOTHING`, user, "Administrador", string(hash))
	return err
}

// --------------------------------------------------------------- auditoría ---

type erpStatusRecorder struct {
	http.ResponseWriter
	status int
}

func (r *erpStatusRecorder) WriteHeader(code int) {
	r.status = code
	r.ResponseWriter.WriteHeader(code)
}

func (r *erpStatusRecorder) Write(b []byte) (int, error) {
	if r.status == 0 {
		r.status = http.StatusOK
	}
	return r.ResponseWriter.Write(b)
}

// erpAudit deja constancia de una acción sin bloquear la respuesta. Es seguro
// en procesos sin base de datos (el ESB no la usa).
func (a *App) erpAudit(user, method, path string, status int, ip string) {
	if a.db == nil || user == "" {
		return
	}
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		defer cancel()
		if _, err := a.db.ExecContext(ctx, `INSERT INTO erp_auditoria(usuario,metodo,ruta,estado,ip) VALUES($1,$2,$3,$4,$5)`, user, method, path, status, ip); err != nil {
			log.Printf("erp auditoría: no se pudo registrar %s %s", method, path)
		}
	}()
}

// auditMutations registra quién cambió qué. Solo actúa en procesos con base de
// datos y cuando el ESB ya identificó al usuario.
func (a *App) auditMutations(next http.Handler) http.Handler {
	if a.db == nil {
		return next
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		user := r.Header.Get("X-ERP-User")
		if r.Method == http.MethodGet || r.Method == http.MethodHead || r.Method == http.MethodOptions || user == "" {
			next.ServeHTTP(w, r)
			return
		}
		rec := &erpStatusRecorder{ResponseWriter: w}
		next.ServeHTTP(rec, r)
		status := rec.status
		if status == 0 {
			status = http.StatusOK
		}
		if status >= 400 {
			return
		}
		a.erpAudit(user, r.Method, r.URL.Path, status, erpClientIP(r))
	})
}
