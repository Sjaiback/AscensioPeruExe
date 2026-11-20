package main

import (
	_ "embed"
	"encoding/json"
	"fmt"
)

//go:embed data/yarn-catalog-20261007.json
var yarnCatalogJSON []byte

type yarnImport struct {
	Supplier    string `json:"supplier"`
	Name        string `json:"name"`
	Original    string `json:"original"`
	Composition string `json:"composition"`
	Fibers      []struct {
		Name    string  `json:"name"`
		Percent float64 `json:"percent"`
	} `json:"fibers"`
	Measures []struct {
		Original   string `json:"original"`
		Normalized string `json:"normalized"`
	} `json:"measures"`
}

type incaCatalogPrice struct {
	Code     string
	Min, Max float64
	URL      string
}

var incaCatalogPrices = []incaCatalogPrice{
	{"HIL-INCA-04-01", 46, 53.5, "https://stockserviceessentials.com/es-pe/products/alpaloop-5"},
	{"HIL-INCA-10-01", 45, 50, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-15-01", 23.5, 28.5, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-16-01", 48, 48, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=1"},
	{"HIL-INCA-16-02", 49, 49, "https://stockserviceessentials.com/es-pe/products/andes-tweed-woolen-spun-1-9"},
	{"HIL-INCA-02-01", 45.5, 50.5, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-11-01", 117, 117, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=1"},
	{"HIL-INCA-07-01", 58, 63, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-05-01", 50.5, 55.5, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-01-02", 50, 55.5, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-01-01", 51, 56.5, "https://stockserviceessentials.com/es-pe/products/muhu-2-28"},
	{"HIL-INCA-01-03", 50, 55, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-14-01", 52, 57, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-03-01", 54.5, 59.5, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-09-01", 47, 52, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=3"},
	{"HIL-INCA-12-01", 62, 67, "https://stockserviceessentials.com/es-pe/products/suri-air-1"},
	{"HIL-INCA-06-01", 59, 64, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=2"},
	{"HIL-INCA-13-01", 94, 99, "https://stockserviceessentials.com/es-pe/collections/industrial-yarns?page=3"},
}

func syncIncaCatalogPrices(tx *RebindTx) error {
	var loaded bool
	if err := tx.QueryRow(`SELECT EXISTS(SELECT 1 FROM erp_datos_cargados WHERE version='precios-inca-essentials-20261104')`).Scan(&loaded); err != nil {
		return err
	}
	if loaded {
		return nil
	}
	for _, p := range incaCatalogPrices {
		if _, err := tx.Exec(`UPDATE hilos_catalogo SET precio_catalogo_min_kg=?,precio_catalogo_max_kg=?,precio_catalogo_moneda='USD',precio_catalogo_actualizado='2026-11-04',precio_catalogo_fuente=? WHERE codigo_hilo=? AND codigo_proveedor=(SELECT codigo_proveedor FROM proveedores WHERE ruc_documento='20100199743')`, p.Min, p.Max, p.URL, p.Code); err != nil {
			return err
		}
	}
	_, err := tx.Exec(`INSERT INTO erp_datos_cargados(version) VALUES ('precios-inca-essentials-20261104')`)
	return err
}

func (a *App) migrateYarnInventory() error {
	tx, err := a.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	statements := []string{
		`SELECT pg_advisory_xact_lock(7102026)`,
		`CREATE TABLE IF NOT EXISTS erp_datos_cargados (version TEXT PRIMARY KEY, fecha TIMESTAMP NOT NULL DEFAULT now())`,
		`CREATE TABLE IF NOT EXISTS proveedor_datos_fiscales (
            codigo_proveedor TEXT PRIMARY KEY REFERENCES proveedores(codigo_proveedor),
            nombre_comercial TEXT NOT NULL, tipo_contribuyente TEXT, estado_contribuyente TEXT,
            condicion_contribuyente TEXT, fecha_inscripcion DATE, inicio_actividades DATE,
            actividad_principal TEXT, comercio_exterior TEXT, fuente TEXT NOT NULL,
            principal_materia_prima BOOLEAN NOT NULL DEFAULT false)`,
		`CREATE TABLE IF NOT EXISTS hilos_catalogo (
            codigo_hilo TEXT PRIMARY KEY REFERENCES materias_primas(codigo_materia),
            codigo_proveedor TEXT NOT NULL REFERENCES proveedores(codigo_proveedor),
            nombre TEXT NOT NULL, composicion_original TEXT NOT NULL, composicion TEXT NOT NULL,
            fibras JSONB NOT NULL, medida_original TEXT NOT NULL, medida TEXT NOT NULL,
            fuente TEXT NOT NULL, precio_catalogo_min_kg NUMERIC(14,4), precio_catalogo_max_kg NUMERIC(14,4),
            precio_catalogo_moneda TEXT REFERENCES monedas(codigo), precio_catalogo_actualizado DATE,
            precio_catalogo_fuente TEXT, UNIQUE(codigo_proveedor,nombre,medida))`,
		`ALTER TABLE hilos_catalogo ADD COLUMN IF NOT EXISTS precio_catalogo_min_kg NUMERIC(14,4)`,
		`ALTER TABLE hilos_catalogo ADD COLUMN IF NOT EXISTS precio_catalogo_max_kg NUMERIC(14,4)`,
		`ALTER TABLE hilos_catalogo ADD COLUMN IF NOT EXISTS precio_catalogo_moneda TEXT REFERENCES monedas(codigo)`,
		`ALTER TABLE hilos_catalogo ADD COLUMN IF NOT EXISTS precio_catalogo_actualizado DATE`,
		`ALTER TABLE hilos_catalogo ADD COLUMN IF NOT EXISTS precio_catalogo_fuente TEXT`,
		`CREATE TABLE IF NOT EXISTS compra_materias_detalle (
            id BIGSERIAL PRIMARY KEY, codigo_compra TEXT NOT NULL REFERENCES compras(codigo_compra) ON DELETE CASCADE,
            codigo_hilo TEXT NOT NULL REFERENCES hilos_catalogo(codigo_hilo),
            cantidad_kg NUMERIC(14,3) NOT NULL CHECK(cantidad_kg>0),
            precio_kg NUMERIC(14,4) CHECK(precio_kg>=0),
            recibido_kg NUMERIC(14,3) NOT NULL DEFAULT 0 CHECK(recibido_kg>=0 AND recibido_kg<=cantidad_kg))`,
		`CREATE TABLE IF NOT EXISTS hilo_lote_detalle (
            codigo_lote TEXT PRIMARY KEY REFERENCES lotes(codigo_lote),
            color TEXT, lote_proveedor TEXT, compra_item BIGINT REFERENCES compra_materias_detalle(id),
            precio_kg NUMERIC(14,4), moneda TEXT REFERENCES monedas(codigo))`,
		`CREATE INDEX IF NOT EXISTS ix_compra_materias_compra ON compra_materias_detalle(codigo_compra)`,
		`CREATE INDEX IF NOT EXISTS ix_hilos_proveedor ON hilos_catalogo(codigo_proveedor)`,
	}
	for _, s := range statements {
		if _, err = tx.Exec(s); err != nil {
			return err
		}
	}
	var loaded bool
	if err = tx.QueryRow(`SELECT EXISTS(SELECT 1 FROM erp_datos_cargados WHERE version='hilos-20261007')`).Scan(&loaded); err != nil {
		return err
	}
	if loaded {
		if err = syncIncaCatalogPrices(tx); err != nil {
			return err
		}
		return tx.Commit()
	}
	for _, p := range [][2]string{{"PEN", "Sol peruano"}, {"USD", "Dólar estadounidense"}, {"EUR", "Euro"}} {
		if _, err = tx.Exec(`INSERT INTO monedas(codigo,nombre) VALUES (?,?) ON CONFLICT DO NOTHING`, p[0], p[1]); err != nil {
			return err
		}
	}
	for _, p := range [][2]string{{"KG", "Kilogramo"}, {"G", "Gramo"}, {"M", "Metro"}, {"UNIDAD", "Unidad"}, {"PIEZA", "Pieza"}} {
		if _, err = tx.Exec(`INSERT INTO unidades_medida(codigo,nombre) VALUES (?,?) ON CONFLICT DO NOTHING`, p[0], p[1]); err != nil {
			return err
		}
	}
	for _, p := range [][2]string{{"PE", "Perú"}, {"US", "Estados Unidos"}, {"CA", "Canadá"}, {"MX", "México"}, {"AR", "Argentina"}, {"CL", "Chile"}, {"CO", "Colombia"}, {"BO", "Bolivia"}, {"EC", "Ecuador"}, {"BR", "Brasil"}, {"UY", "Uruguay"}, {"PY", "Paraguay"}, {"VE", "Venezuela"}, {"CR", "Costa Rica"}, {"PA", "Panamá"}, {"ES", "España"}, {"IT", "Italia"}, {"FR", "Francia"}, {"PL", "Polonia"}, {"DE", "Alemania"}, {"GB", "Reino Unido"}, {"AU", "Australia"}, {"JP", "Japón"}} {
		if _, err = tx.Exec(`INSERT INTO paises(codigo_iso2,nombre) VALUES (?,?) ON CONFLICT DO NOTHING`, p[0], p[1]); err != nil {
			return err
		}
	}
	for _, p := range [][2]string{{"ADM", "Administración"}, {"OPR", "Producción"}, {"CAL", "Control de calidad"}, {"COM", "Comercial y ventas"}, {"LOG", "Logística y almacén"}} {
		if _, err = tx.Exec(`INSERT INTO areas(codigo_area,nombre) VALUES (?,?) ON CONFLICT DO NOTHING`, p[0], p[1]); err != nil {
			return err
		}
	}
	// Provisional positions, without inventing employees or permissions.
	for _, p := range [][2]string{{"ADM", "Encargado de administración"}, {"TEJ", "Tejedor"}, {"CAL", "Encargado de calidad"}, {"VEN", "Asesor de ventas"}, {"ALM", "Encargado de almacén"}} {
		if _, err = tx.Exec(`INSERT INTO cargos(codigo_cargo,nombre) VALUES (?,?) ON CONFLICT DO NOTHING`, p[0], p[1]); err != nil {
			return err
		}
	}
	if _, err = tx.Exec(`INSERT INTO ubicaciones_inventario(codigo_ubicacion,nombre,descripcion) VALUES ('MP-PRINCIPAL','Almacén de materia prima','Ubicación inicial; las existencias se registran al recibir compras') ON CONFLICT DO NOTHING`); err != nil {
		return err
	}
	supplierCodes := map[string]string{}
	suppliers := []struct{ Key, Code, RUC, Name, Commercial, Address, Started, Activity, Trade string }{
		{"INCA", "PRV-INCA", "20100199743", "INCA TOPS S.A.", "INCA TOPS", "AV. MIGUEL FORGA NRO. 348 Z.I. PARQUE INDUSTRIAL, AREQUIPA", "1968-11-01", "1311 - PREPARACIÓN E HILATURA DE FIBRAS TEXTILES", "EXPORTADOR"},
		{"MICHELL", "PRV-MICHELL", "20100192650", "MICHELL Y CIA S.A.", "MICHELL Y CIA S.A.", "AV. JUAN DE LA TORRE NRO. 101 (SAN LÁZARO), AREQUIPA", "1983-05-24", "1399 - FABRICACIÓN DE OTROS PRODUCTOS TEXTILES N.C.P.", "IMPORTADOR/EXPORTADOR"},
	}
	for _, p := range suppliers {
		if _, err = tx.Exec(`INSERT INTO proveedores(codigo_proveedor,razon_social_nombres,ruc_documento,tipo_proveedor,estado,fecha_registro,moneda_codigo) VALUES (?,?,?,'MATERIA_PRIMA','ACTIVO',current_date,'USD') ON CONFLICT(ruc_documento) DO NOTHING`, p.Code, p.Name, p.RUC); err != nil {
			return err
		}
		var code string
		if err = tx.QueryRow(`SELECT codigo_proveedor FROM proveedores WHERE ruc_documento=?`, p.RUC).Scan(&code); err != nil {
			return err
		}
		supplierCodes[p.Key] = code
		if _, err = tx.Exec(`INSERT INTO proveedor_datos_fiscales(codigo_proveedor,nombre_comercial,tipo_contribuyente,estado_contribuyente,condicion_contribuyente,fecha_inscripcion,inicio_actividades,actividad_principal,comercio_exterior,fuente,principal_materia_prima) VALUES (?,?,'SOCIEDAD ANONIMA','ACTIVO','HABIDO','1993-01-18',?,?,?,'Datos proporcionados por el usuario el 07/10/2026; no verificados automáticamente en SUNAT',true) ON CONFLICT DO NOTHING`, code, p.Commercial, p.Started, p.Activity, p.Trade); err != nil {
			return err
		}
		if _, err = tx.Exec(`INSERT INTO proveedor_direcciones(codigo_proveedor,direccion,ciudad,pais_codigo,es_principal) SELECT ?,?,'Arequipa','PE',1 WHERE NOT EXISTS(SELECT 1 FROM proveedor_direcciones WHERE codigo_proveedor=? AND es_principal=1)`, code, p.Address, code); err != nil {
			return err
		}
	}
	// Preserve the legacy composition categories used by finished-product forms.
	for _, p := range [][2]string{{"ALPACA", "Alpaca"}, {"BABY_ALPACA", "Baby Alpaca"}, {"MEZCLA", "Mezcla"}, {"OTRO", "Otro"}} {
		if _, err = tx.Exec(`INSERT INTO materias_primas(codigo_materia,nombre,unidad_base) VALUES (?,?,'KG') ON CONFLICT DO NOTHING`, p[0], p[1]); err != nil {
			return err
		}
	}
	var yarns []yarnImport
	if err = json.Unmarshal(yarnCatalogJSON, &yarns); err != nil {
		return err
	}
	for i, y := range yarns {
		fibers, _ := json.Marshal(y.Fibers)
		for j, m := range y.Measures {
			code := fmt.Sprintf("HIL-%s-%02d-%02d", y.Supplier, i+1, j+1)
			name := fmt.Sprintf("%s · %s · %s", y.Supplier, y.Name, m.Original)
			if _, err = tx.Exec(`INSERT INTO materias_primas(codigo_materia,nombre,unidad_base) VALUES (?,?,'KG') ON CONFLICT DO NOTHING`, code, name); err != nil {
				return err
			}
			if _, err = tx.Exec(`INSERT INTO hilos_catalogo(codigo_hilo,codigo_proveedor,nombre,composicion_original,composicion,fibras,medida_original,medida,fuente) VALUES (?,?,?,?,?,?::jsonb,?,?,?) ON CONFLICT DO NOTHING`, code, supplierCodes[y.Supplier], y.Name, y.Original, y.Composition, string(fibers), m.Original, m.Normalized, "catalogo_consolidado_inca_tops_michell_normalizado.xlsx · Productos y Medidas; Inca Tops contrastado con catalogo_inca_tops_composiciones_medidas.xlsx"); err != nil {
				return err
			}
		}
	}
	if err = syncIncaCatalogPrices(tx); err != nil {
		return err
	}
	if _, err = tx.Exec(`INSERT INTO erp_datos_cargados(version) VALUES ('hilos-20261007')`); err != nil {
		return err
	}
	return tx.Commit()
}
