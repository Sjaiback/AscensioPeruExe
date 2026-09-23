package store

import (
	"context"
	"errors"
	"strings"

	"github.com/jackc/pgx/v5"
)

// PublishedProduct reúne los campos que llegan del exterior (CRM/panel)
// para crear o actualizar una prenda en el catálogo del ecommerce.
// Solo se usan las columnas que ya existen en `products`; el resto de
// campos del catálogo (traducciones, países dinámicos) se conservan tal
// cual para no romper la ficha que ya quedó publicada en la tienda.
type PublishedProduct struct {
	Slug            string
	Name            string
	Category        string
	Price           float64
	Image           string // ruta relativa ya guardada en assets/uploads/…
	Fiber           string
	Summary         string
	Stock           int
	Featured        bool
	Active          bool
	ExportEnabled   bool
	Countries       string // CSV, p. ej. "PE,US,ES"
	Sku             string
	Composition     string
	Colors          string
	Sizes           string
	Dimensions      string
	WeightGrams     int
	CareInstructions string
	OriginCountry   string
	HsCode          string
	MinimumOrderQty int
	LeadTimeDays    int
}

// UpsertPublishedProduct inserta la prenda en `products` y, si el slug ya
// existe, actualiza únicamente los campos de venta (precio, stock, imagen,
// visibilidad básica) sin tocar traducciones ni vistas de locales.
// Devuelve el id y true si fue una creación.
func (s *Store) UpsertPublishedProduct(ctx context.Context, p *PublishedProduct) (int64, bool, error) {
	const q = `
INSERT INTO products
  (slug, name, category, price, image, fiber, summary, stock,
   featured, active, export_enabled, countries, sku, composition,
   colors, sizes, dimensions, weight_grams, care_instructions,
   origin_country, hs_code, minimum_order_qty, lead_time_days)
VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,$22,$23)
ON CONFLICT (slug) DO UPDATE SET
  name=EXCLUDED.name, category=EXCLUDED.category, price=EXCLUDED.price,
  image=CASE WHEN EXCLUDED.image='' THEN products.image ELSE EXCLUDED.image END,
  fiber=EXCLUDED.fiber, summary=EXCLUDED.summary,
  stock=EXCLUDED.stock, featured=EXCLUDED.featured, active=EXCLUDED.active,
  export_enabled=EXCLUDED.export_enabled, countries=EXCLUDED.countries,
  sku=EXCLUDED.sku, composition=EXCLUDED.composition, colors=EXCLUDED.colors,
  sizes=EXCLUDED.sizes, dimensions=EXCLUDED.dimensions,
  weight_grams=EXCLUDED.weight_grams, care_instructions=EXCLUDED.care_instructions,
  origin_country=EXCLUDED.origin_country, hs_code=EXCLUDED.hs_code,
  minimum_order_qty=EXCLUDED.minimum_order_qty, lead_time_days=EXCLUDED.lead_time_days,
  updated_at=now()
RETURNING id, (xmax = 0) AS inserted`

	var id int64
	var inserted bool
	err := s.Pool.QueryRow(ctx, q,
		p.Slug, p.Name, p.Category, p.Price, p.Image, nullStr(p.Fiber), p.Summary, p.Stock,
		p.Featured, p.Active, p.ExportEnabled, normCountriesCSV(p.Countries),
		nullStr(p.Sku), nullStr(p.Composition), nullStr(p.Colors), nullStr(p.Sizes),
		nullStr(p.Dimensions), nullInt(p.WeightGrams), nullStr(p.CareInstructions),
		normCountry(p.OriginCountry), nullStr(p.HsCode), intDef(p.MinimumOrderQty, 1),
		intDef(p.LeadTimeDays, 0),
	).Scan(&id, &inserted)
	if err != nil {
		return 0, false, err
	}
	return id, inserted, nil
}

// UnpublishProduct oculta una prenda del catálogo público (active=false)
// sin borrar la fila ni sus traducciones. El slug queda intacto para que
// una republicación posterior lo vuelva a activar con el upsert.
func (s *Store) UnpublishProduct(ctx context.Context, slug string) error {
	const q = `UPDATE products SET active=false, updated_at=now() WHERE slug=$1`
	tag, err := s.Pool.Exec(ctx, q, slug)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return pgx.ErrNoRows
	}
	return nil
}

func nullStr(v string) any {
	v = strings.TrimSpace(v)
	if v == "" {
		return nil
	}
	return v
}

func nullInt(v int) any {
	if v == 0 {
		return nil
	}
	return v
}

func intDef(v, def int) int {
	if v == 0 {
		return def
	}
	return v
}

func normCountriesCSV(v string) string {
	parts := strings.Split(v, ",")
	seen := map[string]bool{}
	out := make([]string, 0, len(parts))
	for _, raw := range parts {
		c := strings.ToUpper(strings.TrimSpace(raw))
		if c != "" && !seen[c] {
			seen[c] = true
			out = append(out, c)
		}
	}
	if len(out) == 0 {
		return "PE"
	}
	return strings.Join(out, ",")
}

func normCountry(v string) string {
	v = strings.ToUpper(strings.TrimSpace(v))
	if len(v) != 2 {
		return "PE"
	}
	return v
}

var _ = errors.Is // placeholder para futuras validaciones dedicadas
