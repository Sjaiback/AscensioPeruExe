package main

import (
	"database/sql"
	"fmt"
	"net/url"
	"strconv"
	"strings"
)

// New catalogue entries and their role assignments share the role transaction.
func addRoleCatalogEntries(tx *RebindTx, f url.Values) error {
	for _, key := range []string{"nuevas_responsabilidades", "nuevos_genera", "nuevos_valida"} {
		if len(f[key]) > 50 {
			return fmt.Errorf("Puedes añadir hasta 50 elementos por sección")
		}
		for _, value := range f[key] {
			if len([]rune(strings.TrimSpace(value))) > 500 {
				return fmt.Errorf("Cada elemento puede tener hasta 500 caracteres")
			}
		}
	}
	// Serialize catalogue creation to avoid duplicate names and automatic codes.
	if _, err := tx.Exec("LOCK TABLE responsabilidades, tipos_documento_operativo IN SHARE ROW EXCLUSIVE MODE"); err != nil {
		return err
	}
	for _, value := range f["nuevas_responsabilidades"] {
		name := strings.TrimSpace(value)
		if name == "" {
			continue
		}
		var id int
		err := tx.QueryRow("SELECT id_responsabilidad FROM responsabilidades WHERE lower(descripcion)=lower(?) LIMIT 1", name).Scan(&id)
		if err == sql.ErrNoRows {
			err = tx.QueryRow("INSERT INTO responsabilidades(descripcion) VALUES(?) RETURNING id_responsabilidad", name).Scan(&id)
		}
		if err != nil {
			return err
		}
		f.Add("responsabilidades", strconv.Itoa(id))
	}
	for _, section := range []struct{ source, target string }{{"nuevos_genera", "genera"}, {"nuevos_valida", "valida"}} {
		for _, value := range f[section.source] {
			name := strings.TrimSpace(value)
			if name == "" {
				continue
			}
			var code string
			err := tx.QueryRow("SELECT codigo_tipo_documento FROM tipos_documento_operativo WHERE lower(nombre)=lower(?) LIMIT 1", name).Scan(&code)
			if err == sql.ErrNoRows {
				code, err = workerNextCode(tx, "tipos_documento_operativo", "codigo_tipo_documento", "DOC-")
				if err == nil {
					_, err = tx.Exec("INSERT INTO tipos_documento_operativo(codigo_tipo_documento,nombre) VALUES(?,?)", code, name)
				}
			}
			if err != nil {
				return err
			}
			f.Add(section.target, code)
			if section.target == "valida" {
				f.Del("sin_documento")
			}
		}
	}
	return nil
}
