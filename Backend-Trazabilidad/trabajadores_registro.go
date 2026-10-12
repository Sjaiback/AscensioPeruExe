package main

import (
	"database/sql"
	"fmt"
	"net/http"
	"net/mail"
	"net/url"
	"regexp"
	"strings"
	"time"
)

const workerSalaryDDL = `ALTER TABLE trabajadores
 ADD COLUMN IF NOT EXISTS sueldo_mensual NUMERIC(12,2) CHECK (sueldo_mensual >= 0),
 ADD COLUMN IF NOT EXISTS moneda_sueldo TEXT NOT NULL DEFAULT 'PEN' CHECK (moneda_sueldo IN ('PEN','USD'));`

func validateWorkerForm(f url.Values) error {
	for _, key := range []string{"nombres", "apellidos", "nuevo_cargo", "sueldo_mensual", "correo_canal_interno"} {
		f.Set(key, strings.TrimSpace(f.Get(key)))
	}
	if f.Get("nombres") == "" || f.Get("apellidos") == "" {
		return fmt.Errorf("Completa los nombres y apellidos")
	}
	if f.Get("estado_actual") != "TRABAJA" && f.Get("estado_actual") != "NO_TRABAJA" {
		return fmt.Errorf("Selecciona un estado válido")
	}
	switch f.Get("tipo_vinculo") {
	case "PLANILLA", "TERCEROS", "PRACTICANTE":
	default:
		return fmt.Errorf("Selecciona un tipo de vínculo válido")
	}
	if f.Get("fecha_ingreso") != "" {
		if _, err := time.Parse("2006-01-02", f.Get("fecha_ingreso")); err != nil {
			return fmt.Errorf("La fecha de ingreso no es válida")
		}
	}
	if email := f.Get("correo_canal_interno"); email != "" {
		addr, err := mail.ParseAddress(email)
		if err != nil || addr.Address != email {
			return fmt.Errorf("El correo interno no es válido")
		}
	}
	amount := strings.ReplaceAll(f.Get("sueldo_mensual"), ",", ".")
	if amount != "" && !regexp.MustCompile(`^[0-9]{1,10}(\.[0-9]{1,2})?$`).MatchString(amount) {
		return fmt.Errorf("El sueldo debe ser un monto no negativo, con máximo dos decimales")
	}
	f.Set("sueldo_mensual", amount)
	if f.Get("moneda_sueldo") == "" {
		f.Set("moneda_sueldo", "PEN")
	}
	if f.Get("moneda_sueldo") != "PEN" && f.Get("moneda_sueldo") != "USD" {
		return fmt.Errorf("Selecciona soles o dólares para el sueldo")
	}
	if f.Get("cargo") == "__nuevo__" && (f.Get("nuevo_cargo") == "" || f.Get("area") == "") {
		return fmt.Errorf("Escribe el nombre del nuevo cargo y selecciona su área")
	}
	if len([]rune(f.Get("nuevo_cargo"))) > 150 {
		return fmt.Errorf("El nombre del cargo debe tener máximo 150 caracteres")
	}
	return nil
}

// Numeric MAX avoids reusing codes once the sequence passes 999. Saves call this
// under a table lock, so simultaneous registrations cannot receive the same code.
func workerNextCode(q interface{ QueryRow(string, ...any) *sql.Row }, table, column, prefix string) (string, error) {
	allowed := map[string]string{"trabajadores": "codigo_trabajador", "cargos": "codigo_cargo", "roles": "codigo_rol", "tipos_documento_operativo": "codigo_tipo_documento", "compras": "codigo_compra"}
	if allowed[table] != column {
		return "", fmt.Errorf("Catálogo de códigos no válido")
	}
	var n int64
	query := fmt.Sprintf("SELECT COALESCE(MAX(substring(%s from $1)::bigint),0)+1 FROM %s", column, table)
	if err := q.QueryRow(query, "^"+regexp.QuoteMeta(prefix)+"([0-9]+)$").Scan(&n); err != nil {
		return "", err
	}
	return fmt.Sprintf("%s%03d", prefix, n), nil
}

func workerFromForm(f url.Values, code string) trabajador {
	return trabajador{Codigo: code, Nombres: f.Get("nombres"), Apellidos: f.Get("apellidos"), TipoVinculo: f.Get("tipo_vinculo"), FechaIngreso: f.Get("fecha_ingreso"), EstadoActual: f.Get("estado_actual"), CorreoCanalInterno: f.Get("correo_canal_interno"), Cargo: f.Get("cargo"), Rol: f.Get("rol"), Area: f.Get("area"), NuevoCargo: f.Get("nuevo_cargo"), SueldoMensual: f.Get("sueldo_mensual"), MonedaSueldo: f.Get("moneda_sueldo")}
}

func (a *App) renderWorkerForm(w http.ResponseWriter, r *http.Request, t trabajador, mode, message string) {
	cargos, err := opts(a.db, "SELECT codigo_cargo,nombre FROM cargos ORDER BY nombre")
	if err != nil {
		http.Error(w, "No se pudieron cargar los cargos", 500)
		return
	}
	areas, err := opts(a.db, "SELECT codigo_area,nombre FROM areas ORDER BY nombre")
	if err != nil {
		http.Error(w, "No se pudieron cargar las áreas", 500)
		return
	}
	if t.Area == "" && t.Rol != "" {
		if err := a.db.QueryRow("SELECT codigo_area FROM roles WHERE codigo_rol=?", t.Rol).Scan(&t.Area); err != nil && err != sql.ErrNoRows {
			http.Error(w, "No se pudo cargar el área de trabajo", 500)
			return
		}
	}
	a.render(w, r, "trabajador_form", map[string]any{"Active": "/trabajadores", "Nav": nav("/trabajadores"), "T": t, "Mode": mode, "Cargos": cargos, "Areas": areas, "FormError": message})
}

func workerAssignRole(tx *RebindTx, code string, f url.Values, isNew bool) error {
	cargo, rol, area := f.Get("cargo"), f.Get("rol"), f.Get("area")
	if cargo == "__nuevo__" {
		var exists bool
		if err := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM areas WHERE codigo_area=?)", area).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return fmt.Errorf("Selecciona un área registrada")
		}
		err := tx.QueryRow("SELECT codigo_cargo FROM cargos WHERE lower(nombre)=lower(?) ORDER BY codigo_cargo LIMIT 1", f.Get("nuevo_cargo")).Scan(&cargo)
		if err == sql.ErrNoRows {
			cargo, err = workerNextCode(tx, "cargos", "codigo_cargo", "CAR-")
			if err != nil {
				return err
			}
			if _, err = tx.Exec("INSERT INTO cargos(codigo_cargo,nombre) VALUES(?,?)", cargo, f.Get("nuevo_cargo")); err != nil {
				return err
			}
		} else if err != nil {
			return err
		}
		rol = ""
	}
	if cargo == "" && rol != "" {
		return fmt.Errorf("Selecciona el cargo del rol")
	}
	if cargo != "" {
		var exists bool
		if err := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM cargos WHERE codigo_cargo=?)", cargo).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return fmt.Errorf("Selecciona un cargo registrado")
		}
		if rol != "" {
			if err := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM roles WHERE codigo_rol=? AND codigo_cargo=?)", rol, cargo).Scan(&exists); err != nil {
				return err
			}
			if !exists {
				return fmt.Errorf("El rol seleccionado no corresponde al cargo")
			}
		} else {
			err := tx.QueryRow(`SELECT codigo_rol FROM roles WHERE codigo_cargo=? AND (?='' OR codigo_area=?)
 ORDER BY CASE WHEN codigo_rol=(SELECT codigo_rol FROM trabajador_roles WHERE codigo_trabajador=? AND es_principal=1 AND fecha_hasta IS NULL) THEN 0 ELSE 1 END,codigo_rol LIMIT 1`, cargo, area, area, code).Scan(&rol)
			if err == sql.ErrNoRows {
				if area == "" {
					return fmt.Errorf("Selecciona el área para asignar este cargo")
				}
				if err = tx.QueryRow("SELECT EXISTS(SELECT 1 FROM areas WHERE codigo_area=?)", area).Scan(&exists); err != nil {
					return err
				}
				if !exists {
					return fmt.Errorf("Selecciona un área registrada")
				}
				rol, err = workerNextCode(tx, "roles", "codigo_rol", "ROL-")
				if err != nil {
					return err
				}
				if _, err = tx.Exec("INSERT INTO roles(codigo_rol,codigo_cargo,codigo_area,nivel,descripcion) VALUES(?,?,?,3,?)", rol, cargo, area, "Asignación creada desde trabajadores"); err != nil {
					return err
				}
			} else if err != nil {
				return err
			}
		}
	}
	var current string
	err := tx.QueryRow("SELECT codigo_rol FROM trabajador_roles WHERE codigo_trabajador=? AND es_principal=1 AND fecha_hasta IS NULL", code).Scan(&current)
	if err != nil && err != sql.ErrNoRows {
		return err
	}
	if current == rol {
		return nil
	}
	// Preserve old assignments and close them instead of marking all historical
	// records for a role as principal again.
	if _, err = tx.Exec("UPDATE trabajador_roles SET es_principal=0,fecha_hasta=GREATEST(fecha_desde,CURRENT_DATE) WHERE codigo_trabajador=? AND es_principal=1 AND fecha_hasta IS NULL", code); err != nil {
		return err
	}
	if rol == "" {
		return nil
	}
	date := time.Now().Format("2006-01-02")
	if isNew && f.Get("fecha_ingreso") != "" {
		date = f.Get("fecha_ingreso")
	}
	_, err = tx.Exec(`INSERT INTO trabajador_roles(codigo_trabajador,codigo_rol,fecha_desde,es_principal) VALUES(?,?,?,1)
 ON CONFLICT(codigo_trabajador,codigo_rol,fecha_desde) DO UPDATE SET fecha_hasta=NULL,es_principal=1`, code, rol, date)
	return err
}

func (a *App) saveWorker(w http.ResponseWriter, r *http.Request, isNew bool) {
	if err := r.ParseForm(); err != nil {
		http.Error(w, "Formulario no válido", 400)
		return
	}
	f := r.PostForm
	code := r.PathValue("id")
	mode := "editar"
	if isNew {
		mode = "nuevo"
		var err error
		code, err = workerNextCode(a.db, "trabajadores", "codigo_trabajador", "TR-")
		if err != nil {
			http.Error(w, "No se pudo generar el código", 500)
			return
		}
	}
	var activeTx *RebindTx
	fail := func(err error) {
		if activeTx != nil {
			activeTx.Rollback()
		}
		a.renderWorkerForm(w, r, workerFromForm(f, code), mode, err.Error())
	}
	if err := validateWorkerForm(f); err != nil {
		fail(err)
		return
	}
	tx, err := a.db.Begin()
	if err != nil {
		fail(fmt.Errorf("No se pudo iniciar el registro"))
		return
	}
	defer tx.Rollback()
	activeTx = tx
	if _, err = tx.Exec("LOCK TABLE trabajadores,cargos,roles IN SHARE ROW EXCLUSIVE MODE"); err != nil {
		fail(fmt.Errorf("No se pudo preparar el registro"))
		return
	}
	if isNew {
		code, err = workerNextCode(tx, "trabajadores", "codigo_trabajador", "TR-")
		if err != nil {
			fail(err)
			return
		}
	}
	var fecha, sueldo any
	if f.Get("fecha_ingreso") != "" {
		fecha = f.Get("fecha_ingreso")
	}
	if f.Get("sueldo_mensual") != "" {
		sueldo = f.Get("sueldo_mensual")
	}
	if isNew {
		_, err = tx.Exec(`INSERT INTO trabajadores(codigo_trabajador,nombres,apellidos,tipo_vinculo,fecha_ingreso,estado_actual,correo_canal_interno,sueldo_mensual,moneda_sueldo) VALUES(?,?,?,?,?,?,?,?,?)`, code, f.Get("nombres"), f.Get("apellidos"), f.Get("tipo_vinculo"), fecha, f.Get("estado_actual"), f.Get("correo_canal_interno"), sueldo, f.Get("moneda_sueldo"))
	} else {
		var result sql.Result
		result, err = tx.Exec(`UPDATE trabajadores SET nombres=?,apellidos=?,tipo_vinculo=?,fecha_ingreso=?,estado_actual=?,correo_canal_interno=?,sueldo_mensual=?,moneda_sueldo=? WHERE codigo_trabajador=?`, f.Get("nombres"), f.Get("apellidos"), f.Get("tipo_vinculo"), fecha, f.Get("estado_actual"), f.Get("correo_canal_interno"), sueldo, f.Get("moneda_sueldo"), code)
		if err == nil {
			n, e := result.RowsAffected()
			if e != nil {
				err = e
			} else if n == 0 {
				err = fmt.Errorf("El trabajador ya no existe")
			}
		}
	}
	if err == nil {
		err = workerAssignRole(tx, code, f, isNew)
	}
	if err != nil {
		tx.Rollback()
		fail(err)
		return
	}
	if err = tx.Commit(); err != nil {
		fail(fmt.Errorf("No se guardaron los cambios. Intenta nuevamente"))
		return
	}
	redirectMsg(w, r, "/trabajadores/"+code, "Trabajador guardado correctamente", "success")
}
