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
	for _, category := range [][2]string{
		{"RUA", "Ruanas"}, {"PON", "Ponchos"}, {"CAF", "Caftanes"}, {"CHA", "Chales"},
		{"PAS", "Pashminas"}, {"BUF", "Bufandas"}, {"EST", "Estolas"}, {"3EN", "3 en 1"},
		{"ALF", "Alfombras"}, {"COJ", "Cojines"}, {"MAN", "Mantos"}, {"ACC", "Accesorios"},
	} {
		if _, err = tx.Exec("INSERT INTO familias_producto(codigo,nombre) SELECT ?,? WHERE NOT EXISTS(SELECT 1 FROM familias_producto WHERE lower(nombre)=lower(?)) ON CONFLICT DO NOTHING", category[0], category[1], category[1]); err != nil {
			return err
		}
	}
	if _, err = tx.Exec(`CREATE TABLE IF NOT EXISTS producto_subcategorias (
		codigo_subcategoria TEXT PRIMARY KEY,
		categoria_codigo TEXT NOT NULL REFERENCES familias_producto(codigo),
		nombre TEXT NOT NULL,
		UNIQUE(categoria_codigo,nombre)
	)`); err != nil {
		return err
	}
	for _, subcategory := range [][3]string{
		{"RUA", "RUA-MIMI", "Mimi"}, {"RUA", "RUA-WHENCYS", "Whencys"}, {"RUA", "RUA-IICHU", "Iichu"}, {"RUA", "RUA-SAMMY", "Sammy"}, {"RUA", "RUA-PALLACSHA", "Pallacsha"}, {"RUA", "RUA-PLUMAS", "Plumas"}, {"RUA", "RUA-DORIS", "Doris"},
		{"PON", "PON-FIORELA", "Fiorela"}, {"PON", "PON-VALENTIN", "Valentin"}, {"PON", "PON-CHUYAC", "Chuyac"}, {"PON", "PON-AROMA", "Aroma"}, {"PON", "PON-DORIS", "Doris"}, {"PON", "PON-PATAMARCA", "Patamarca"},
		{"CHA", "CHA-MALU", "Malu"}, {"CHA", "CHA-CHINA", "China"}, {"CHA", "CHA-2-CARAS", "2 caras"}, {"CHA", "CHA-GABI", "Gabi"}, {"CHA", "CHA-EMMA", "Emma"},
		{"PAS", "PAS-LULU", "Lulu"}, {"PAS", "PAS-MARICELA", "Maricela"}, {"PAS", "PAS-JENIFER", "Jenifer"}, {"PAS", "PAS-EMY", "Emy"}, {"PAS", "PAS-FLORENCIA", "Florencia"},
		{"BUF", "BUF-ROSARIO", "Rosario"}, {"BUF", "BUF-AUGUSTO", "Augusto"}, {"BUF", "BUF-ROSA", "Rosa"}, {"BUF", "BUF-PILOMENO", "Pilomeno"}, {"BUF", "BUF-VALENTIN", "Valentin"}, {"BUF", "BUF-CIRCULAR", "Circular"},
		{"EST", "EST-CUNA", "Cuna"}, {"EST", "EST-INCA", "Inca"},
		{"3EN", "3EN-MIMI", "Mimi"}, {"3EN", "3EN-EL-PAPA", "El papa"}, {"3EN", "3EN-LIVI", "Livi"}, {"3EN", "3EN-EBIANCA", "Ebianca"}, {"3EN", "3EN-CAMILA", "Camila"}, {"3EN", "3EN-IVI", "Ivi"},
		{"ALF", "ALF-PEDRO", "Pedro"}, {"ALF", "ALF-CASACOR", "Casacor"}, {"ALF", "ALF-PALLACSHA", "Pallacsha"},
		{"COJ", "COJ-DECO", "Deco"}, {"COJ", "COJ-GALA", "Gala"}, {"COJ", "COJ-AMARO", "Amaro"}, {"COJ", "COJ-MACHAY", "Machay"},
		{"MAN", "MAN-CANDICES", "Candices"}, {"MAN", "MAN-DENICE", "Denice"}, {"MAN", "MAN-ARMONIA", "Armonia"},
		{"ACC", "ACC-GORROS", "Gorros"}, {"ACC", "ACC-MITONES", "Mitones"}, {"ACC", "ACC-PANUELOS", "Pañuelos"},
	} {
		if _, err = tx.Exec("INSERT INTO producto_subcategorias(codigo_subcategoria,categoria_codigo,nombre) VALUES (?,?,?) ON CONFLICT DO NOTHING", subcategory[1], subcategory[0], subcategory[2]); err != nil {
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
	// Normaliza los productos demo/legado hacia las 12 categorías actuales.
	for _, mapping := range [][2]string{
		{"pashmina", "PAS"}, {"ruana", "RUA"}, {"poncho", "PON"}, {"caftan", "CAF"},
		{"chal", "CHA"}, {"bufanda", "BUF"}, {"estola", "EST"}, {"3 en 1", "3EN"},
		{"alfombra", "ALF"}, {"cojín", "COJ"}, {"cojin", "COJ"}, {"manto", "MAN"},
		{"manta", "MAN"}, {"gorro", "ACC"}, {"mitón", "ACC"}, {"miton", "ACC"}, {"pañuelo", "ACC"}, {"panuelo", "ACC"},
	} {
		if _, err = tx.Exec("UPDATE productos SET familia_codigo=? WHERE lower(nombre_comercial) LIKE ?", mapping[1], "%"+mapping[0]+"%"); err != nil {
			return err
		}
	}
	if _, err = tx.Exec(productCollectionsDDL); err != nil {
		return err
	}
	if _, err = tx.Exec("UPDATE productos SET sku_interno=codigo_producto WHERE NULLIF(trim(sku_interno),'') IS NULL"); err != nil {
		return err
	}
	return tx.Commit()
}
