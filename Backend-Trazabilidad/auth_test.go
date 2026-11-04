package main

import (
	"testing"
	"time"
)

func TestERPSessionIsSignedAndExpires(t *testing.T) {
	t.Setenv("SESSION_SECRET", "secreto-de-prueba-con-mas-de-32-caracteres")
	secret := erpSessionSecret()
	token, err := erpSignSession(secret, erpSession{User: "ana", Name: "Ana", Role: "operador", Exp: time.Now().Add(time.Hour).Unix()})
	if err != nil {
		t.Fatal(err)
	}
	session, ok := erpParseSession(secret, token)
	if !ok || session.User != "ana" || session.Role != "operador" {
		t.Fatalf("no se pudo leer una sesión válida: %+v", session)
	}
	// Alterar un solo carácter del cuerpo debe invalidar la firma.
	tampered := []byte(token)
	if tampered[len(tampered)-2] == 'A' {
		tampered[len(tampered)-2] = 'B'
	} else {
		tampered[len(tampered)-2] = 'A'
	}
	if _, ok := erpParseSession(secret, string(tampered)); ok {
		t.Fatal("se aceptó una sesión manipulada")
	}
	// Otra clave no puede validarla.
	if _, ok := erpParseSession([]byte("otro-secreto-de-prueba-con-32-caracteres"), token); ok {
		t.Fatal("se aceptó una sesión firmada con otra clave")
	}
	// Caducada.
	old, _ := erpSignSession(secret, erpSession{User: "ana", Exp: time.Now().Add(-time.Minute).Unix()})
	if _, ok := erpParseSession(secret, old); ok {
		t.Fatal("se aceptó una sesión caducada")
	}
}

func TestSafeNextStaysInsideERP(t *testing.T) {
	for _, raw := range []string{"//evil.com", "https://evil.com", "/\\evil.com", "", "clientes"} {
		if got := safeNext(raw); got != "/" {
			t.Errorf("safeNext(%q) = %q, se esperaba /", raw, got)
		}
	}
	if got := safeNext("/pedidos?canal=WEB"); got != "/pedidos?canal=WEB" {
		t.Errorf("se perdió una ruta interna válida: %q", got)
	}
}

func TestERPPublicPaths(t *testing.T) {
	public := []string{"/login", "/logout", "/assets/erp.css", "/api/soa/v1/crm/clientes", "/soa/health", "/api/v1/products"}
	for _, path := range public {
		if !erpPublicPath(path) {
			t.Errorf("%s debería ser público", path)
		}
	}
	private := []string{"/", "/clientes", "/productos/12", "/cuenta/contrasena"}
	for _, path := range private {
		if erpPublicPath(path) {
			t.Errorf("%s no debería ser público", path)
		}
	}
}

func TestERPRoleAllows(t *testing.T) {
	cases := []struct {
		role, method, path string
		want               bool
	}{
		{"admin", "POST", "/usuarios", true},
		{"admin", "POST", "/clientes/nuevo", true},
		{"operador", "POST", "/clientes/nuevo", true},
		{"operador", "GET", "/usuarios", false},
		{"consulta", "GET", "/pedidos", true},
		{"consulta", "POST", "/pedidos/nuevo", false},
		{"consulta", "POST", "/cuenta/contrasena", true},
	}
	for _, c := range cases {
		if got := erpRoleAllows(c.role, c.method, c.path); got != c.want {
			t.Errorf("%s %s %s = %v, se esperaba %v", c.role, c.method, c.path, got, c.want)
		}
	}
}

func TestERPConfigRequiresSecret(t *testing.T) {
	t.Setenv("ERP_AUTH", "on")
	t.Setenv("SESSION_SECRET", "corto")
	if err := requireERPConfig(); err == nil {
		t.Fatal("se aceptó un SESSION_SECRET corto")
	}
	t.Setenv("SESSION_SECRET", "secreto-de-prueba-con-mas-de-32-caracteres")
	if err := requireERPConfig(); err != nil {
		t.Fatal(err)
	}
	t.Setenv("ERP_AUTH", "off")
	t.Setenv("SESSION_SECRET", "")
	if err := requireERPConfig(); err != nil {
		t.Fatalf("ERP_AUTH=off debería permitir arrancar: %v", err)
	}
}

// La contraseña corta de desarrollo solo se acepta con intención explícita y
// con el servidor atado a loopback; nunca por accidente.
func TestWeakLocalAdminPasswordRequiresExplicitLocalMode(t *testing.T) {
	t.Setenv("ERP_ALLOW_WEAK_LOCAL_PASSWORD", "true")
	t.Setenv("ERP_BIND_HOST", "127.0.0.1")
	if !erpLocalAdminPassword("admin") {
		t.Fatal("se rechazó la credencial local explícita")
	}
	t.Setenv("ERP_BIND_HOST", "0.0.0.0")
	if erpLocalAdminPassword("admin") {
		t.Fatal("se aceptó una credencial débil fuera de loopback")
	}
	t.Setenv("ERP_BIND_HOST", "127.0.0.1")
	t.Setenv("ERP_ALLOW_WEAK_LOCAL_PASSWORD", "false")
	if erpLocalAdminPassword("admin") {
		t.Fatal("se aceptó una credencial débil sin habilitarla")
	}
	if erpLocalAdminPassword("clave-larga-y-segura") {
		t.Fatal("la excepción local no debe aplicar a otras contraseñas")
	}
}
