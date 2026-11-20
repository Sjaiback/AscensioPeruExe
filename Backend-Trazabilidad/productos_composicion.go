package main

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"math"
	"net/http"
	"sort"
	"strconv"
	"strings"
)

//go:embed static/composition-editor.js
var compositionEditorJS []byte

type garmentFiber struct {
	Name    string  `json:"name"`
	Percent float64 `json:"percent"`
}
type garmentYarn struct {
	Code          string         `json:"code"`
	Name          string         `json:"name"`
	Provider      string         `json:"provider"`
	Measure       string         `json:"measure"`
	Fibers        []garmentFiber `json:"fibers"`
	PricePerKg    float64        `json:"pricePerKg"`
	PriceMaxPerKg float64        `json:"priceMaxPerKg"`
}

// Grams is the usable yarn weight per finished garment. Waste is tracked
// separately so production consumes grams+waste without changing the fiber mix.
type garmentShare struct {
	Code    string  `json:"code"`
	Percent float64 `json:"percent"`
	Grams   float64 `json:"grams,omitempty"`
	Waste   float64 `json:"waste,omitempty"`
}

const garmentCompositionDDL = `ALTER TABLE producto_composicion ADD COLUMN IF NOT EXISTS gramos_por_prenda NUMERIC(12,3) NOT NULL DEFAULT 0;
ALTER TABLE producto_composicion ADD COLUMN IF NOT EXISTS merma_gramos NUMERIC(12,3) NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS producto_fibras_calculadas (
    codigo_producto TEXT PRIMARY KEY REFERENCES productos(codigo_producto) ON DELETE CASCADE,
    fibras JSONB NOT NULL, actualizado TIMESTAMP NOT NULL DEFAULT now())`

func (a *App) yarnEditorData(data map[string]any, code string) error {
	rows, err := qAll(a.db, `SELECT h.codigo_hilo,h.nombre,h.medida,h.fibras::text AS fibras,p.razon_social_nombres AS proveedor,
		COALESCE((SELECT d.precio_kg FROM compra_materias_detalle d JOIN compras c ON c.codigo_compra=d.codigo_compra
			WHERE d.codigo_hilo=h.codigo_hilo AND d.precio_kg IS NOT NULL
			ORDER BY c.fecha_compra DESC,d.id DESC LIMIT 1),h.precio_catalogo_min_kg,0) AS precio_kg,
		COALESCE((SELECT d.precio_kg FROM compra_materias_detalle d JOIN compras c ON c.codigo_compra=d.codigo_compra
			WHERE d.codigo_hilo=h.codigo_hilo AND d.precio_kg IS NOT NULL
			ORDER BY c.fecha_compra DESC,d.id DESC LIMIT 1),h.precio_catalogo_max_kg,h.precio_catalogo_min_kg,0) AS precio_max_kg
		FROM hilos_catalogo h JOIN proveedores p ON p.codigo_proveedor=h.codigo_proveedor ORDER BY p.razon_social_nombres,h.nombre,h.medida`)
	if err != nil {
		return err
	}
	yarns := []garmentYarn{}
	for _, row := range rows {
		price, _ := strconv.ParseFloat(strVal(row["precio_kg"]), 64)
		priceMax, _ := strconv.ParseFloat(strVal(row["precio_max_kg"]), 64)
		y := garmentYarn{Code: strVal(row["codigo_hilo"]), Name: strVal(row["nombre"]), Measure: strVal(row["medida"]), Provider: strVal(row["proveedor"]), PricePerKg: price, PriceMaxPerKg: priceMax}
		if err = json.Unmarshal([]byte(strVal(row["fibras"])), &y.Fibers); err != nil {
			return err
		}
		yarns = append(yarns, y)
	}
	shares := []garmentShare{}
	legacy := false
	if code != "" {
		records, err := qAll(a.db, `SELECT pc.codigo_materia,pc.porcentaje,COALESCE(pc.gramos_por_prenda,0) AS gramos_por_prenda,COALESCE(pc.merma_gramos,0) AS merma_gramos,h.codigo_hilo FROM producto_composicion pc LEFT JOIN hilos_catalogo h ON h.codigo_hilo=pc.codigo_materia WHERE pc.codigo_producto=? ORDER BY pc.codigo_materia`, code)
		if err != nil {
			return err
		}
		for _, record := range records {
			if strVal(record["codigo_hilo"]) == "" {
				legacy = true
				continue
			}
			var p float64
			if _, err = fmt.Sscan(strVal(record["porcentaje"]), &p); err != nil {
				return err
			}
			grams, _ := strconv.ParseFloat(strVal(record["gramos_por_prenda"]), 64)
			waste, _ := strconv.ParseFloat(strVal(record["merma_gramos"]), 64)
			shares = append(shares, garmentShare{Code: strVal(record["codigo_materia"]), Percent: p, Grams: grams, Waste: waste})
		}
	}
	catalog, _ := json.Marshal(yarns)
	recipe, _ := json.Marshal(shares)
	data["YarnCatalogJSON"] = string(catalog)
	data["YarnRecipeJSON"] = string(recipe)
	data["LegacyComposition"] = legacy
	return nil
}

// compositionFromGrams ignores client percentages and calculates each yarn's
// share from integer milligrams. No schema migration or historical rewrite.
func compositionFromGrams(input []garmentShare) ([]garmentShare, error) {
	if len(input) == 0 || len(input) > 35 {
		return nil, fmt.Errorf("Añade al menos un hilo e indica sus gramos por prenda")
	}
	shares := append([]garmentShare(nil), input...)
	weights := make([]int64, len(shares))
	var total int64
	seen := map[string]bool{}
	for i, share := range shares {
		if share.Code == "" || seen[share.Code] {
			return nil, fmt.Errorf("Selecciona hilos válidos, sin repetir")
		}
		seen[share.Code] = true
		if math.IsNaN(share.Grams) || math.IsInf(share.Grams, 0) || share.Grams < .001 || share.Grams > 100000 || math.Abs(share.Grams*1000-math.Round(share.Grams*1000)) > .00001 {
			return nil, fmt.Errorf("Cada hilo requiere gramos positivos, hasta 100000 g y con máximo tres decimales")
		}
		weights[i] = int64(math.Round(share.Grams * 1000))
		total += weights[i]
	}
	assigned := int64(0)
	indices := make([]int, len(shares))
	for i := range shares {
		units := weights[i] * 10000 / total
		shares[i].Percent = float64(units) / 100
		shares[i].Waste = 0
		assigned += units
		indices[i] = i
	}
	sort.SliceStable(indices, func(i, j int) bool { return (weights[indices[i]]*10000)%total > (weights[indices[j]]*10000)%total })
	for i := int64(0); i < 10000-assigned; i++ {
		shares[indices[i]].Percent += .01
	}
	return shares, nil
}

// Each yarn contributes its own fiber blend. With gram weights, use the exact
// milligrams rather than the rounded display percentages for the fiber result.
// Largest-remainder rounding makes the displayed 2-decimal result sum to 100%.
func calculateGarmentFibers(shares []garmentShare, yarns map[string][]garmentFiber) ([]garmentFiber, error) {
	if len(shares) == 0 || len(shares) > 35 {
		return nil, fmt.Errorf("Selecciona los hilos y aplica una composición que sume 100%%")
	}
	gramBased := true
	for _, share := range shares {
		if !(share.Grams > 0) {
			gramBased = false
		}
	}
	if gramBased {
		var err error
		shares, err = compositionFromGrams(shares)
		if err != nil {
			return nil, err
		}
	}
	total := 0
	seen := map[string]bool{}
	weights := map[string]int64{}
	labels := map[string]string{}
	for _, share := range shares {
		units := int(math.Round(share.Percent * 100))
		if !gramBased && (math.IsNaN(share.Percent) || math.IsInf(share.Percent, 0) || share.Percent <= 0 || share.Percent > 100 || math.Abs(share.Percent*100-float64(units)) > 0.00001) {
			return nil, fmt.Errorf("Cada hilo requiere un porcentaje positivo con máximo dos decimales")
		}
		if gramBased {
			units = int(math.Round(share.Grams * 1000))
		}
		if seen[share.Code] {
			return nil, fmt.Errorf("El mismo hilo no puede aparecer dos veces")
		}
		seen[share.Code] = true
		fibers, ok := yarns[share.Code]
		if !ok || len(fibers) == 0 {
			return nil, fmt.Errorf("Selecciona un hilo válido del catálogo")
		}
		sum := 0
		for _, fiber := range fibers {
			fu := int(math.Round(fiber.Percent * 100))
			name := strings.Join(strings.Fields(fiber.Name), " ")
			key := strings.ToLower(name)
			if name == "" || math.IsNaN(fiber.Percent) || math.IsInf(fiber.Percent, 0) || fiber.Percent <= 0 || fiber.Percent > 100 || math.Abs(fiber.Percent*100-float64(fu)) > 0.00001 {
				return nil, fmt.Errorf("La composición de un hilo es inválida")
			}
			sum += fu
			weights[key] += int64(units) * int64(fu)
			if labels[key] == "" {
				labels[key] = name
			}
		}
		if sum != 10000 {
			return nil, fmt.Errorf("La composición del hilo debe sumar 100%%")
		}
		total += units
	}
	if !gramBased && total != 10000 {
		return nil, fmt.Errorf("Los hilos deben sumar exactamente 100%%; ahora suman %.2f%%", float64(total)/100)
	}
	divisor := int64(total)
	keys := []string{}
	rounded := map[string]int64{}
	assigned := int64(0)
	for key, w := range weights {
		keys = append(keys, key)
		rounded[key] = w / divisor
		assigned += rounded[key]
	}
	sort.Slice(keys, func(i, j int) bool {
		a, b := weights[keys[i]]%divisor, weights[keys[j]]%divisor
		if a == b {
			return keys[i] < keys[j]
		}
		return a > b
	})
	for i := int64(0); i < 10000-assigned; i++ {
		rounded[keys[i]]++
	}
	result := []garmentFiber{}
	for _, key := range keys {
		if rounded[key] > 0 {
			result = append(result, garmentFiber{Name: labels[key], Percent: float64(rounded[key]) / 100})
		}
	}
	sort.Slice(result, func(i, j int) bool {
		if result[i].Percent == result[j].Percent {
			return result[i].Name < result[j].Name
		}
		return result[i].Percent > result[j].Percent
	})
	return result, nil
}

func saveGarmentComposition(tx *RebindTx, code, raw string) error {
	if len(raw) > 16384 {
		return fmt.Errorf("Composición demasiado extensa")
	}
	var shares []garmentShare
	decoder := json.NewDecoder(strings.NewReader(raw))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&shares); err != nil {
		return fmt.Errorf("Selecciona los hilos e indica sus gramos por prenda")
	}
	shares, err := compositionFromGrams(shares)
	if err != nil {
		return err
	}
	yarns := map[string][]garmentFiber{}
	for _, share := range shares {
		var rawFibers string
		if err := tx.QueryRow(`SELECT fibras::text FROM hilos_catalogo WHERE codigo_hilo=? FOR SHARE`, share.Code).Scan(&rawFibers); err != nil {
			return fmt.Errorf("El hilo seleccionado no existe")
		}
		var fibers []garmentFiber
		if err := json.Unmarshal([]byte(rawFibers), &fibers); err != nil {
			return err
		}
		yarns[share.Code] = fibers
	}
	result, err := calculateGarmentFibers(shares, yarns)
	if err != nil {
		return err
	}
	if _, err = tx.Exec(`DELETE FROM producto_composicion WHERE codigo_producto=?`, code); err != nil {
		return err
	}
	largest := ""
	maxPercent := 0.0
	for _, share := range shares {
		if share.Percent > maxPercent {
			maxPercent = share.Percent
			largest = share.Code
		}
	}
	for _, share := range shares {
		principal := 0
		if share.Code == largest {
			principal = 1
		}
		if math.IsNaN(share.Grams) || math.IsInf(share.Grams, 0) || math.IsNaN(share.Waste) || math.IsInf(share.Waste, 0) || share.Grams < 0 || share.Grams > 100000 || share.Waste < 0 || share.Waste > 100000 || math.Abs(share.Grams*1000-math.Round(share.Grams*1000)) > .00001 || math.Abs(share.Waste*1000-math.Round(share.Waste*1000)) > .00001 {
			return fmt.Errorf("gramaje o merma inválidos; usa hasta tres decimales")
		}
		if _, err = tx.Exec(`INSERT INTO producto_composicion(codigo_producto,codigo_materia,porcentaje,es_principal,gramos_por_prenda,merma_gramos) VALUES (?,?,?,?,?,?)`, code, share.Code, share.Percent, principal, share.Grams, share.Waste); err != nil {
			return err
		}
	}
	payload, _ := json.Marshal(result)
	_, err = tx.Exec(`INSERT INTO producto_fibras_calculadas(codigo_producto,fibras) VALUES (?,?::jsonb) ON CONFLICT(codigo_producto) DO UPDATE SET fibras=EXCLUDED.fibras,actualizado=now()`, code, string(payload))
	return err
}

func (a *App) garmentFibers(code string) ([]garmentFiber, error) {
	var raw string
	if err := a.db.QueryRow(`SELECT fibras::text FROM producto_fibras_calculadas WHERE codigo_producto=?`, code).Scan(&raw); err != nil {
		return nil, err
	}
	var fibers []garmentFiber
	err := json.Unmarshal([]byte(raw), &fibers)
	return fibers, err
}

// garmentMaterialCost returns a cost range per garment. Actual purchase prices
// take precedence; otherwise it uses the public catalog's per-kg price range.
func (a *App) garmentMaterialCost(code string) (float64, float64, bool, error) {
	rows, err := qAll(a.db, `SELECT COALESCE(pc.gramos_por_prenda,0)+COALESCE(pc.merma_gramos,0) AS gramos,
		COALESCE((SELECT d.precio_kg FROM compra_materias_detalle d JOIN compras c ON c.codigo_compra=d.codigo_compra
			WHERE d.codigo_hilo=pc.codigo_materia AND d.precio_kg IS NOT NULL
			ORDER BY c.fecha_compra DESC,d.id DESC LIMIT 1),h.precio_catalogo_min_kg,0) AS precio_kg
		,COALESCE((SELECT d.precio_kg FROM compra_materias_detalle d JOIN compras c ON c.codigo_compra=d.codigo_compra
			WHERE d.codigo_hilo=pc.codigo_materia AND d.precio_kg IS NOT NULL
			ORDER BY c.fecha_compra DESC,d.id DESC LIMIT 1),h.precio_catalogo_max_kg,h.precio_catalogo_min_kg,0) AS precio_max_kg
		FROM producto_composicion pc LEFT JOIN hilos_catalogo h ON h.codigo_hilo=pc.codigo_materia WHERE pc.codigo_producto=?`, code)
	if err != nil {
		return 0, 0, false, err
	}
	if len(rows) == 0 {
		return 0, 0, false, nil
	}
	totalMin, totalMax := 0.0, 0.0
	complete := true
	for _, row := range rows {
		grams, _ := strconv.ParseFloat(strVal(row["gramos"]), 64)
		price, _ := strconv.ParseFloat(strVal(row["precio_kg"]), 64)
		priceMax, _ := strconv.ParseFloat(strVal(row["precio_max_kg"]), 64)
		if grams > 0 && price <= 0 {
			complete = false
		}
		totalMin += grams * price / 1000
		totalMax += grams * priceMax / 1000
	}
	return totalMin, totalMax, complete, nil
}

func serveCompositionEditor(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/javascript; charset=utf-8")
	w.Header().Set("Cache-Control", "no-cache")
	w.Write(compositionEditorJS)
}
