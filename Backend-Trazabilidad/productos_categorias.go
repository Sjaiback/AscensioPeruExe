package main

// Retain the existing relational keys for compatibility with purchases,
// production and ecommerce. The user-facing concept is now Categoría.
func (a *App) migrateProductCategories() error {
	tx, err := a.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	if _, err = tx.Exec("SELECT pg_advisory_xact_lock(7102027)"); err != nil {
		return err
	}
	for _, category := range [][2]string{{"RUA", "Ruanas"}, {"PON", "Ponchos"}, {"CHA", "Chales"}, {"MIT", "Mitones"}, {"CHALINA", "Chalinas"}, {"PAN", "Pañuelos"}, {"EST", "Estolas"}, {"GOR", "Gorros"}, {"MAN", "Mantas"}} {
		if _, err = tx.Exec("INSERT INTO familias_producto(codigo,nombre) SELECT ?,? WHERE NOT EXISTS(SELECT 1 FROM familias_producto WHERE lower(nombre)=lower(?)) ON CONFLICT DO NOTHING", category[0], category[1], category[1]); err != nil {
			return err
		}
	}
	_, err = tx.Exec(`UPDATE productos p SET familia_codigo=(
 SELECT f.codigo FROM familias_producto f WHERE lower(f.nombre)=CASE
 WHEN lower(p.nombre_comercial) LIKE 'ruana %' THEN 'ruanas'
 WHEN lower(p.nombre_comercial) LIKE 'ponch%' THEN 'ponchos' END LIMIT 1)
 WHERE (p.familia_codigo IS NULL OR p.familia_codigo='') AND
 (lower(p.nombre_comercial) LIKE 'ruana %' OR lower(p.nombre_comercial) LIKE 'ponch%')`)
	if err != nil {
		return err
	}
	if _, err = tx.Exec(productCollectionsDDL); err != nil {
		return err
	}
	if _, err = tx.Exec("UPDATE productos SET sku_interno=codigo_producto WHERE NULLIF(trim(sku_interno),'') IS NULL"); err != nil {
		return err
	}
	return tx.Commit()
}
