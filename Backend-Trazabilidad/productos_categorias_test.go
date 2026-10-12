package main

import (
	"database/sql"
	"fmt"
	"net/url"
	"os"
	"testing"
	"time"
)

func TestProductCategoriesMigration(t *testing.T) {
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
	schema := fmt.Sprintf("erp_categories_test_%d", time.Now().UnixNano())
	if _, err = db.Exec("CREATE SCHEMA " + schema); err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DROP SCHEMA " + schema + " CASCADE")
	if _, err = db.Exec("SET search_path TO " + schema); err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec(`CREATE TABLE familias_producto(codigo TEXT PRIMARY KEY,nombre TEXT UNIQUE);
 CREATE TABLE productos(codigo_producto TEXT PRIMARY KEY,nombre_comercial TEXT,familia_codigo TEXT REFERENCES familias_producto,coleccion_temporada TEXT,sku_interno TEXT);
 INSERT INTO familias_producto VALUES('EXISTING','Ruanas'),('SPECIAL','Edición especial');
 INSERT INTO productos(codigo_producto,nombre_comercial,familia_codigo) VALUES('R','Ruana Mimi',NULL),('P','Poncho Gabi',NULL),('S','Ruana especial','SPECIAL'),('SMALL','Ponchitos talla xl',NULL);`)
	if err != nil {
		t.Fatal(err)
	}
	a := &App{db: &RebindDB{db}}
	for i := 0; i < 2; i++ {
		if err = a.migrateProductCategories(); err != nil {
			t.Fatal(err)
		}
	}
	var count int
	db.QueryRow("SELECT count(*) FROM familias_producto").Scan(&count)
	if count != 10 {
		t.Fatalf("duplicate categories: %d", count)
	}
	for _, pair := range [][2]string{{"R", "EXISTING"}, {"P", "PON"}, {"S", "SPECIAL"}, {"SMALL", "PON"}} {
		var category string
		if err = db.QueryRow("SELECT familia_codigo FROM productos WHERE codigo_producto=$1", pair[0]).Scan(&category); err != nil {
			t.Fatal(err)
		}
		if category != pair[1] {
			t.Fatalf("%s: got %s expected %s", pair[0], category, pair[1])
		}
	}
	var sku string
	db.QueryRow("SELECT sku_interno FROM productos WHERE codigo_producto='R'").Scan(&sku)
	if sku != "R" {
		t.Fatal("Missing SKU did not inherit product code")
	}
	tx, err := a.db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	f := url.Values{"nueva_categoria": {"Guantes"}, "nueva_coleccion": {"Andes 2027"}, "sku_interno": {"FORGED"}}
	if err = resolveProductOptions(tx, f, "PRD-001", true); err != nil {
		tx.Rollback()
		t.Fatal(err)
	}
	if f.Get("familia_codigo") != "CAT-001" || f.Get("coleccion_temporada") != "Andes 2027" || f.Get("sku_interno") != "PRD-001" {
		tx.Rollback()
		t.Fatal("New product options were not applied")
	}
	if err = tx.Commit(); err != nil {
		t.Fatal(err)
	}
	// Case-insensitive additions reuse the existing option.
	tx, _ = a.db.Begin()
	f.Set("nueva_categoria", "guantes")
	f.Set("nueva_coleccion", "andes 2027")
	if err = resolveProductOptions(tx, f, "PRD-002", true); err != nil {
		tx.Rollback()
		t.Fatal(err)
	}
	if f.Get("familia_codigo") != "CAT-001" || f.Get("coleccion_temporada") != "Andes 2027" {
		tx.Rollback()
		t.Fatal("Duplicate options were created")
	}
	tx.Commit()
	db.Exec("UPDATE productos SET sku_interno='SKU-LEGADO' WHERE codigo_producto='R'")
	tx, _ = a.db.Begin()
	f = url.Values{"coleccion_temporada": {""}}
	if err = resolveProductOptions(tx, f, "R", false); err != nil {
		tx.Rollback()
		t.Fatal(err)
	}
	if f.Get("sku_interno") != "SKU-LEGADO" || f.Get("coleccion_temporada") != "" {
		tx.Rollback()
		t.Fatal("Legacy SKU or undefined collection changed")
	}
	tx.Rollback()
	tx, _ = a.db.Begin()
	f = url.Values{"nueva_categoria": {"Temporal no guardar"}, "coleccion_temporada": {"INEXISTENTE"}}
	if err = resolveProductOptions(tx, f, "PRD-003", true); err == nil {
		tx.Rollback()
		t.Fatal("Unregistered collection accepted")
	}
	tx.Rollback()
	db.QueryRow("SELECT count(*) FROM familias_producto WHERE nombre='Temporal no guardar'").Scan(&count)
	if count != 0 {
		t.Fatal("Failed product left a new category behind")
	}
}
