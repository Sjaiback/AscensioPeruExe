package main

import (
	"database/sql"
	"fmt"
	"net/url"
	"strings"
)

const productCollectionsDDL = `CREATE TABLE IF NOT EXISTS producto_colecciones(nombre TEXT PRIMARY KEY);
 INSERT INTO producto_colecciones(nombre) VALUES ('Permanente'),('Primavera / Verano'),('Otoño / Invierno'),('Edición limitada') ON CONFLICT DO NOTHING;
 INSERT INTO producto_colecciones(nombre) SELECT DISTINCT trim(coleccion_temporada) FROM productos WHERE NULLIF(trim(coleccion_temporada),'') IS NOT NULL ON CONFLICT DO NOTHING;`

func nextProductCode(db interface{ QueryRow(string, ...any) *sql.Row }, category ...string) (string, error) {
	prefix := "PRD"
	if len(category) > 0 && strings.TrimSpace(category[0]) != "" {
		prefix = strings.ToUpper(strings.TrimSpace(category[0]))
	}
	var n int64
	err := db.QueryRow("SELECT COALESCE(MAX(substring(codigo_producto from '^" + prefix + "-([0-9]+)$')::bigint),0)+1 FROM productos").Scan(&n)
	return fmt.Sprintf("%s-%03d", prefix, n), err
}

// Save new options in the same transaction as the product. Nothing is added
// if the product or its composition fails validation.
func resolveProductOptions(tx *RebindTx, f url.Values, code string, isNew bool) error {
	if _, err := tx.Exec("SELECT pg_advisory_xact_lock(7102028)"); err != nil {
		return err
	}
	for _, key := range []string{"nueva_categoria", "nueva_coleccion", "coleccion_temporada"} {
		f.Set(key, strings.TrimSpace(f.Get(key)))
	}
	for _, key := range []string{"nueva_categoria", "nueva_coleccion"} {
		if len([]rune(f.Get(key))) > 100 {
			return fmt.Errorf("Los nombres de categorías y colecciones deben tener máximo 100 caracteres")
		}
	}
	if name := f.Get("nueva_categoria"); name != "" {
		var category string
		err := tx.QueryRow("SELECT codigo FROM familias_producto WHERE lower(nombre)=lower(?) ORDER BY codigo LIMIT 1", name).Scan(&category)
		if err == sql.ErrNoRows {
			var n int64
			if err = tx.QueryRow("SELECT COALESCE(MAX(substring(codigo from '^CAT-([0-9]+)$')::bigint),0)+1 FROM familias_producto").Scan(&n); err != nil {
				return err
			}
			category = fmt.Sprintf("CAT-%03d", n)
			if _, err = tx.Exec("INSERT INTO familias_producto(codigo,nombre) VALUES(?,?)", category, name); err != nil {
				return err
			}
		} else if err != nil {
			return err
		}
		f.Set("familia_codigo", category)
	}
	if category := f.Get("familia_codigo"); category != "" {
		var exists bool
		if err := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM familias_producto WHERE codigo=?)", category).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return fmt.Errorf("Selecciona una categoría registrada")
		}
	}
	if name := f.Get("nueva_coleccion"); name != "" {
		var canonical string
		err := tx.QueryRow("SELECT nombre FROM producto_colecciones WHERE lower(nombre)=lower(?) ORDER BY nombre LIMIT 1", name).Scan(&canonical)
		if err == sql.ErrNoRows {
			canonical = name
			if _, err = tx.Exec("INSERT INTO producto_colecciones(nombre) VALUES(?)", name); err != nil {
				return err
			}
		} else if err != nil {
			return err
		}
		f.Set("coleccion_temporada", canonical)
	}
	if name := f.Get("coleccion_temporada"); name != "" {
		var exists bool
		if err := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM producto_colecciones WHERE nombre=?)", name).Scan(&exists); err != nil {
			return err
		}
		if !exists {
			return fmt.Errorf("Selecciona una colección registrada o agrégala con +")
		}
	}
	sku := code
	if !isNew {
		var stored sql.NullString
		if err := tx.QueryRow("SELECT sku_interno FROM productos WHERE codigo_producto=?", code).Scan(&stored); err != nil {
			return err
		}
		if strings.TrimSpace(stored.String) != "" {
			sku = stored.String
		}
	}
	f.Set("sku_interno", sku)
	return nil
}
