package main

import (
    "database/sql"
    "net/url"
    "os"
    "testing"
)

func TestClientProfilesValidation(t *testing.T) {
    cases := []struct { name, profile string; fields map[string]string; valid bool }{
        {"particular", "B2C", map[string]string{"nombres":"Ana", "apellidos":"Ascencio"}, true},
        {"sin apellidos", "B2C", map[string]string{"nombres":"Ana"}, false},
        {"DNI incompleto", "B2C", map[string]string{"nombres":"Ana", "apellidos":"Ascencio", "tipo_documento":"DNI", "documento_numero":"123"}, false},
        {"empresa peruana", "B2B", map[string]string{"razon_social":"Empresa SAC", "ruc_tax_id":"20123456789", "contacto_nombre":"Ana", "tipo_cliente":"EMPRESA", "mercado_pais_destino":"PE"}, true},
        {"empresa sin pais", "B2B", map[string]string{"razon_social":"Empresa", "ruc_tax_id":"123", "contacto_nombre":"Ana", "tipo_cliente":"EMPRESA"}, false},
        {"RUC incompleto", "B2B", map[string]string{"razon_social":"Empresa", "ruc_tax_id":"123", "contacto_nombre":"Ana", "tipo_cliente":"EMPRESA", "mercado_pais_destino":"PE"}, false},
        {"perfil desconocido", "OTRO", nil, false},
    }
    for _, tc := range cases { t.Run(tc.name, func(t *testing.T) {
        f := url.Values{"perfil_cliente":{tc.profile}, "estado":{"ACTIVO"}, "correo":{"ana@example.com"}}
        for k,v := range tc.fields { f.Set(k,v) }
        if err := validateClientForm(f); (err == nil) != tc.valid { t.Fatalf("valid=%v error=%v",tc.valid,err) }
    }) }
    f := url.Values{"perfil_cliente":{"B2C"}, "estado":{"ACTIVO"}, "correo":{"ana@example.com"}, "nombres":{"Ana"}, "apellidos":{"Ascencio"}, "razon_social":{"NO GUARDAR"}, "ruc_tax_id":{"20123456789"}}
    if err := validateClientForm(f); err != nil { t.Fatal(err) }
    if f.Get("razon_social") != "" || f.Get("ruc_tax_id") != "" || f.Get("tipo_cliente") != "CONSUMIDOR" { t.Fatal("Campos empresariales mezclados con particular") }
    f.Set("correo","invalido")
    if validateClientForm(f) == nil { t.Fatal("Correo inválido aceptado") }
}

func TestB2CDoesNotKeepInternalOwner(t *testing.T) {
    f := url.Values{"perfil_cliente":{"B2C"}, "estado":{"ACTIVO"}, "correo":{"ana@example.invalid"}, "nombres":{"Ana"}, "apellidos":{"Ascencio"}, "responsable_comercial_interno":{"TRAB-001"}}
    if err := validateClientForm(f); err != nil { t.Fatal(err) }
    if f.Get("responsable_comercial_interno") != "" { t.Fatal("B2C retained an internal owner") }
    f = url.Values{"perfil_cliente":{"B2B"}, "estado":{"ACTIVO"}, "correo":{"ana@example.invalid"}, "razon_social":{"Empresa"}, "ruc_tax_id":{"TEST-123"}, "contacto_nombre":{"Ana"}, "tipo_cliente":{"EMPRESA"}, "mercado_pais_destino":{"US"}, "responsable_comercial_interno":{"TRAB-001"}}
    if err := validateClientForm(f); err != nil { t.Fatal(err) }
    if f.Get("responsable_comercial_interno") != "TRAB-001" { t.Fatal("B2B lost its internal owner") }
}

// Uses a dedicated, temporary schema, never alters real customer records.
func TestClientProfilesMigration(t *testing.T) {
    dsn := os.Getenv("ERP_TEST_DSN")
    if dsn == "" { t.Skip("ERP_TEST_DSN not configured") }
    db,err := sql.Open("pgx",dsn)
    if err != nil { t.Fatal(err) }
    defer db.Close()
    db.SetMaxOpenConns(1)
    schema := "erp_profiles_test_20261006"
    if _,err=db.Exec("CREATE SCHEMA "+schema);err!=nil { t.Fatal(err) }
    defer db.Exec("DROP SCHEMA "+schema+" CASCADE")
    if _,err=db.Exec("SET search_path TO "+schema);err!=nil { t.Fatal(err) }
    _,err=db.Exec(`CREATE TABLE clientes(codigo_cliente TEXT PRIMARY KEY, razon_social TEXT NOT NULL, ruc_tax_id TEXT, tipo_cliente TEXT NOT NULL);
        INSERT INTO clientes VALUES('C1','Ana Ascencio','12345678','CONSUMIDOR'),('C2','Empresa SAC','20123456789','EMPRESA')`)
    if err!=nil { t.Fatal(err) }
    app:=&App{db:&RebindDB{db}}
    if err=app.migrateClientProfiles();err!=nil { t.Fatal(err) }
    if err=app.migrateClientProfiles();err!=nil { t.Fatalf("not idempotent: %v",err) }
    var profile,name string
    if err=db.QueryRow("SELECT perfil_cliente,nombre_cliente FROM vw_clientes_identidad WHERE codigo_cliente='C1'").Scan(&profile,&name);err!=nil { t.Fatal(err) }
    if profile!="B2C" || name!="Ana Ascencio" { t.Fatal("Legacy identity lost") }
    var count int
    db.QueryRow("SELECT COUNT(*) FROM clientes_respaldo_perfiles_20261006").Scan(&count)
    if count!=2 { t.Fatal("Backup incomplete") }
    if _,err=db.Exec("UPDATE clientes SET razon_social='Empresa' WHERE codigo_cliente='C1'");err==nil { t.Fatal("Mixed identities accepted") }
}
