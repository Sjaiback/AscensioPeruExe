package main

import (
	"database/sql"
	"fmt"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"
)

func workerTestForm() url.Values {
	return url.Values{"codigo": {"MANUAL-NO-USAR"}, "nombres": {"Ana"}, "apellidos": {"Prueba"}, "estado_actual": {"TRABAJA"}, "tipo_vinculo": {"PLANILLA"}, "moneda_sueldo": {"PEN"}, "sueldo_mensual": {"1800.50"}}
}

func TestWorkerFormWithoutManualRole(t *testing.T) {
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{tpl: tpl}
	for _, mode := range []string{"nuevo", "editar"} {
		response := httptest.NewRecorder()
		app.render(response, httptest.NewRequest("GET", "/trabajadores/nuevo", nil), "trabajador_form", map[string]any{"T": trabajador{}, "Mode": mode})
		text := response.Body.String()
		if response.Code != 200 {
			t.Fatalf("Render failed: %s", text)
		}
		for _, removed := range []string{`name="rol"`, `id="rol"`, "Rol (para la asignación principal)", "Monto mensual base", "Si el cargo no existe", "Obligatoria para un cargo nuevo", "Puedes dejarlo automático", "Asignación de rol principal"} {
			if strings.Contains(text, removed) {
				t.Errorf("%s form still includes %q", mode, removed)
			}
		}
		for _, retained := range []string{`name="cargo"`, `name="area"`, `name="sueldo_mensual"`, `id="nuevo-cargo"`} {
			if !strings.Contains(text, retained) {
				t.Errorf("%s form is missing %s", mode, retained)
			}
		}
	}
}

func TestWorkerValidation(t *testing.T) {
	cases := []struct {
		key, value string
		valid      bool
	}{
		{"sueldo_mensual", "", true}, {"sueldo_mensual", "1800,25", true}, {"sueldo_mensual", "0", true},
		{"sueldo_mensual", "-1", false}, {"sueldo_mensual", "NaN", false}, {"sueldo_mensual", "1.234", false},
		{"sueldo_mensual", "10000000000", false}, {"moneda_sueldo", "INVALID", false},
		{"nombres", " ", false}, {"fecha_ingreso", "2026-02-30", false}, {"estado_actual", "INVALID", false},
		{"correo_canal_interno", "invalido", false}, {"cargo", "__nuevo__", false},
	}
	for _, tc := range cases {
		t.Run(tc.key+"="+tc.value, func(t *testing.T) {
			f := workerTestForm()
			f.Set(tc.key, tc.value)
			if err := validateWorkerForm(f); (err == nil) != tc.valid {
				t.Fatalf("valid=%v err=%v", tc.valid, err)
			}
		})
	}
}

// Only temporary tables in a unique schema. No workers or salaries are added
// to the principal ERP database by these tests.
func TestWorkerRegistrationDatabase(t *testing.T) {
	dsn := os.Getenv("ERP_TEST_DSN")
	if dsn == "" {
		t.Skip("ERP_TEST_DSN not configured")
	}
	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	db.SetMaxOpenConns(1)
	schema := fmt.Sprintf("erp_workers_test_%d", time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DROP SCHEMA " + schema + " CASCADE")
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec(`CREATE TABLE areas(codigo_area TEXT PRIMARY KEY,nombre TEXT UNIQUE NOT NULL);
 CREATE TABLE cargos(codigo_cargo TEXT PRIMARY KEY,nombre TEXT UNIQUE NOT NULL);
 CREATE TABLE roles(codigo_rol TEXT PRIMARY KEY,codigo_cargo TEXT REFERENCES cargos,codigo_area TEXT REFERENCES areas,reporta_a_rol TEXT REFERENCES roles,nivel INTEGER,descripcion TEXT);
 CREATE TABLE responsabilidades(id_responsabilidad SERIAL PRIMARY KEY,descripcion TEXT UNIQUE NOT NULL);
 CREATE TABLE tipos_documento_operativo(codigo_tipo_documento TEXT PRIMARY KEY,nombre TEXT UNIQUE NOT NULL);
 CREATE TABLE rol_responsabilidades(codigo_rol TEXT REFERENCES roles,id_responsabilidad INTEGER REFERENCES responsabilidades,PRIMARY KEY(codigo_rol,id_responsabilidad));
 CREATE TABLE rol_documentos(codigo_rol TEXT REFERENCES roles,codigo_tipo_documento TEXT REFERENCES tipos_documento_operativo,accion TEXT CHECK(accion IN ('GENERA','VALIDA')),PRIMARY KEY(codigo_rol,codigo_tipo_documento,accion));
 CREATE TABLE trabajadores(codigo_trabajador TEXT PRIMARY KEY,nombres TEXT NOT NULL,apellidos TEXT NOT NULL,tipo_vinculo TEXT,fecha_ingreso DATE,estado_actual TEXT,correo_canal_interno TEXT);
 CREATE TABLE trabajador_roles(codigo_trabajador TEXT REFERENCES trabajadores,codigo_rol TEXT REFERENCES roles,fecha_desde DATE,fecha_hasta DATE,es_principal INTEGER,PRIMARY KEY(codigo_trabajador,codigo_rol,fecha_desde));
 CREATE TABLE permisos_laborales(id_permiso SERIAL PRIMARY KEY,codigo_trabajador TEXT REFERENCES trabajadores,tipo_permiso TEXT NOT NULL,fecha_inicio TIMESTAMP NOT NULL,fecha_fin TIMESTAMP NOT NULL,motivo TEXT,estado TEXT NOT NULL);
 CREATE UNIQUE INDEX worker_principal ON trabajador_roles(codigo_trabajador) WHERE es_principal=1 AND fecha_hasta IS NULL;
 INSERT INTO areas VALUES('OPR','Producción'),('ADM','Administración');
 INSERT INTO cargos VALUES('TEJ','Tejedor');`)
	if err != nil {
		t.Fatal(err)
	}
	tpl, err := parseTemplates()
	if err != nil {
		t.Fatal(err)
	}
	app := &App{db: &RebindDB{db}, tpl: tpl}
	for i := 0; i < 2; i++ {
		if _, err = app.db.Exec(workerSalaryDDL); err != nil {
			t.Fatal(err)
		}
	}
	post := func(f url.Values, code string, isNew bool) *httptest.ResponseRecorder {
		req := httptest.NewRequest("POST", "/trabajadores/nuevo", strings.NewReader(f.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		req.SetPathValue("id", code)
		res := httptest.NewRecorder()
		app.saveWorker(res, req, isNew)
		return res
	}
	form := httptest.NewRecorder()
	app.hTrabajadorNuevoForm(form, httptest.NewRequest("GET", "/trabajadores/nuevo", nil))
	if form.Code != 200 || !strings.Contains(form.Body.String(), `value="TR-001"`) {
		t.Fatalf("Code preview: %d %s", form.Code, form.Body.String())
	}
	f := workerTestForm()
	f.Set("cargo", "__nuevo__")
	f.Set("nuevo_cargo", "Diseñador textil")
	f.Set("area", "OPR")
	res := post(f, "", true)
	if res.Code != 303 || !strings.HasSuffix(res.Header().Get("Location"), "/TR-001") {
		t.Fatalf("Save: %d %s", res.Code, res.Body.String())
	}
	var amount, currency, cargo string
	err = db.QueryRow("SELECT sueldo_mensual::text,moneda_sueldo FROM trabajadores WHERE codigo_trabajador='TR-001'").Scan(&amount, &currency)
	if err != nil || amount != "1800.50" || currency != "PEN" {
		t.Fatalf("salary=%s %s err=%v", amount, currency, err)
	}
	db.QueryRow("SELECT codigo_cargo FROM cargos WHERE nombre='Diseñador textil'").Scan(&cargo)
	if cargo != "CAR-001" {
		t.Fatalf("auto cargo code=%s", cargo)
	}
	// Select an existing cargo without roles: create its assignment in the selected area.
	f = workerTestForm()
	f.Set("cargo", "TEJ")
	f.Set("area", "OPR")
	f.Set("sueldo_mensual", "2000")
	res = post(f, "TR-001", false)
	if res.Code != 303 {
		t.Fatal(res.Body.String())
	}
	var active, closed int
	db.QueryRow("SELECT count(*) FROM trabajador_roles WHERE codigo_trabajador='TR-001' AND es_principal=1 AND fecha_hasta IS NULL").Scan(&active)
	db.QueryRow("SELECT count(*) FROM trabajador_roles WHERE codigo_trabajador='TR-001' AND es_principal=0 AND fecha_hasta IS NOT NULL").Scan(&closed)
	if active != 1 || closed != 1 {
		t.Fatalf("history active=%d closed=%d", active, closed)
	}
	// Failed assignments must roll back the salary change, preserving entered values.
	f.Set("cargo", "INEXISTENTE")
	f.Set("sueldo_mensual", "9999")
	res = post(f, "TR-001", false)
	if res.Code != 200 || !strings.Contains(res.Body.String(), "Selecciona un cargo registrado") {
		t.Fatalf("validation: %d %s", res.Code, res.Body.String())
	}
	db.QueryRow("SELECT sueldo_mensual::text FROM trabajadores WHERE codigo_trabajador='TR-001'").Scan(&amount)
	if amount != "2000.00" {
		t.Fatal("failed assignment changed salary")
	}
	f = workerTestForm()
	f.Set("sueldo_mensual", "")
	res = post(f, "", true)
	if res.Code != 303 {
		t.Fatal(res.Body.String())
	}
	var absent bool
	db.QueryRow("SELECT sueldo_mensual IS NULL FROM trabajadores WHERE codigo_trabajador='TR-002'").Scan(&absent)
	if !absent {
		t.Fatal("unknown salary stored as zero")
	}
	detail := httptest.NewRecorder()
	req := httptest.NewRequest("GET", "/trabajadores/TR-001", nil)
	req.SetPathValue("id", "TR-001")
	app.hTrabajadorDetail(detail, req)
	if detail.Code != 200 || !strings.Contains(detail.Body.String(), "2000.00") || !strings.Contains(detail.Body.String(), "Sueldo mensual acordado") {
		t.Fatalf("detail=%d %s", detail.Code, detail.Body.String())
	}
	if strings.Contains(detail.Body.String(), "El sueldo es el monto base acordado") || !strings.Contains(detail.Body.String(), "Añadir permiso") {
		t.Fatal("worker detail still includes salary explanation or lacks permission action")
	}
	permission := url.Values{"tipo_permiso": {"PERSONAL"}, "fecha_inicio": {"2026-10-08T09:00"}, "fecha_fin": {"2026-10-08T11:00"}, "estado": {"SOLICITADO"}, "motivo": {"Trámite personal"}}
	permissionPost := func(code string) *httptest.ResponseRecorder {
		r := httptest.NewRequest("POST", "/trabajadores/"+code+"/permisos/nuevo", strings.NewReader(permission.Encode()))
		r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		r.SetPathValue("id", code)
		w := httptest.NewRecorder()
		app.hWorkerPermissionSave(w, r)
		return w
	}
	res = permissionPost("TR-001")
	if res.Code != 303 {
		t.Fatalf("permission save: %d %s", res.Code, res.Body.String())
	}
	var permissionWorker, permissionState, permissionReason string
	if err := db.QueryRow("SELECT codigo_trabajador,estado,motivo FROM permisos_laborales").Scan(&permissionWorker, &permissionState, &permissionReason); err != nil || permissionWorker != "TR-001" || permissionState != "SOLICITADO" || permissionReason != "Trámite personal" {
		t.Fatalf("permission persistence: %s %s %s %v", permissionWorker, permissionState, permissionReason, err)
	}
	permission.Set("fecha_fin", "2026-10-08T08:00")
	res = permissionPost("TR-001")
	if res.Code != 200 || !strings.Contains(res.Body.String(), "posterior al inicio") || !strings.Contains(res.Body.String(), "Trámite personal") {
		t.Fatalf("permission validation: %d %s", res.Code, res.Body.String())
	}
	permission.Set("fecha_fin", "2026-10-08T11:00")
	res = permissionPost("INEXISTENTE")
	if res.Code != 404 {
		t.Fatalf("missing worker permission: %d", res.Code)
	}
	var permissionCount int
	if err := db.QueryRow("SELECT count(*) FROM permisos_laborales").Scan(&permissionCount); err != nil || permissionCount != 1 {
		t.Fatalf("invalid requests added permissions: %d %v", permissionCount, err)
	}
	testRoleCatalogSave(t, app)
	// Numeric codes remain monotonic across the 999 boundary.
	db.Exec("INSERT INTO trabajadores(codigo_trabajador,nombres,apellidos) VALUES('TR-999','A','B'),('TR-1000','A','B')")
	next, err := workerNextCode(app.db, "trabajadores", "codigo_trabajador", "TR-")
	if err != nil || next != "TR-1001" {
		t.Fatalf("numeric sequence=%s %v", next, err)
	}
}
