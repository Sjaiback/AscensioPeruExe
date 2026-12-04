package store

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"regexp"
	"sort"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Product struct {
	ID               int64
	Slug             string
	Name             string
	Category         string
	Price            float64
	Image            string
	Fiber            string
	Summary          string
	Stock            int
	Featured         bool
	Countries        []string
	Visibility       string
	SKU              string
	Composition      string
	Colors           string
	Sizes            string
	Dimensions       string
	WeightGrams      int
	CareInstructions string
	OriginCountry    string
	HSCode           string
	MinimumOrderQty  int
	LeadTimeDays     int
	ExportEnabled    bool
	Quantity         int
	Subtotal         float64
}

type Customer struct {
	FirstName      string
	LastName       string
	DocumentType   string
	Address        string
	ID             int64
	Name           string
	Email          string
	Phone          string
	DocumentNumber string
	Country        string
	City           string
	LastInterest   string
	Status         string
	PasswordHash   string
	CatalogAccess  string
	PreferredLang  string
	LastLoginAt    *time.Time
	InternalNotes  string
	GoogleEmail    string
}

type Order struct {
	ID               int64
	OrderCode        string
	ProductName      string
	Amount           float64
	BuyerName        string
	BuyerEmail       string
	Status           string
	ShippingAgency   string
	ShippingTracking string
	UpdatedAt        time.Time
	CreatedAt        time.Time
}

type Store struct {
	Pool *pgxpool.Pool
	CRM  *pgxpool.Pool
}

var ErrNotFound = errors.New("cliente no encontrado")

func New(pool *pgxpool.Pool) *Store { return &Store{Pool: pool} }

// Migrate applies idempotent schema upgrades at startup.
func (s *Store) Migrate(ctx context.Context) error {
	stmts := []string{
		`CREATE TABLE IF NOT EXISTS customer_addresses(id BIGSERIAL PRIMARY KEY,customer_id BIGINT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,label TEXT NOT NULL,street TEXT NOT NULL,number TEXT NOT NULL,apartment TEXT NOT NULL DEFAULT '',district TEXT NOT NULL,city TEXT NOT NULL,region TEXT NOT NULL,reference TEXT NOT NULL DEFAULT '',is_default BOOLEAN NOT NULL DEFAULT false)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS customer_addresses_one_default ON customer_addresses(customer_id) WHERE is_default`,
		`CREATE INDEX IF NOT EXISTS customer_addresses_owner ON customer_addresses(customer_id,id)`,
		`DO $$ BEGIN IF to_regclass('order_items') IS NOT NULL THEN ALTER TABLE order_items ADD COLUMN IF NOT EXISTS selected_color TEXT NOT NULL DEFAULT '',ADD COLUMN IF NOT EXISTS selected_size TEXT NOT NULL DEFAULT ''; END IF; END $$`,
		`DO $$ BEGIN IF to_regclass('orders') IS NOT NULL THEN ALTER TABLE orders ADD COLUMN IF NOT EXISTS checkout_key TEXT; CREATE UNIQUE INDEX IF NOT EXISTS orders_checkout_key_unique ON orders(checkout_key) WHERE checkout_key IS NOT NULL; END IF; END $$`,
		`CREATE TABLE IF NOT EXISTS customer_social_identities(provider TEXT NOT NULL CHECK(provider IN ('google','github','facebook')),subject TEXT NOT NULL,customer_id BIGINT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,created_at TIMESTAMPTZ NOT NULL DEFAULT now(),PRIMARY KEY(provider,subject),UNIQUE(customer_id,provider))`,
		`ALTER TABLE customers ADD COLUMN IF NOT EXISTS first_name TEXT NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS last_name TEXT NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS document_type TEXT NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS address TEXT NOT NULL DEFAULT ''`,
		`CREATE TABLE IF NOT EXISTS crm_customer_outbox(customer_id BIGINT PRIMARY KEY REFERENCES customers(id) ON DELETE CASCADE, version BIGINT NOT NULL DEFAULT 1, attempts INTEGER NOT NULL DEFAULT 0, updated_at TIMESTAMPTZ NOT NULL DEFAULT now())`,
		`CREATE OR REPLACE FUNCTION queue_crm_customer() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN INSERT INTO crm_customer_outbox(customer_id) VALUES(NEW.id) ON CONFLICT(customer_id) DO UPDATE SET version=crm_customer_outbox.version+1,attempts=0,updated_at=now(); RETURN NEW; END $$`,
		`DROP TRIGGER IF EXISTS customers_crm_queue ON customers`,
		`CREATE TRIGGER customers_crm_queue AFTER INSERT OR UPDATE OF name,email,first_name,last_name,phone,document_type,document_number,country,city,address ON customers FOR EACH ROW EXECUTE FUNCTION queue_crm_customer()`,
		`ALTER TABLE customers ADD COLUMN IF NOT EXISTS google_email text`,
		`CREATE UNIQUE INDEX IF NOT EXISTS uq_customers_google_email ON customers (google_email) WHERE google_email IS NOT NULL`,
	}
	for _, stmt := range stmts {
		if _, err := s.Pool.Exec(ctx, stmt); err != nil {
			return err
		}
	}
	return nil
}

func nilIfEmpty(v string) any {
	if v == "" {
		return nil
	}
	return v
}

var slugRe = regexp.MustCompile(`[^a-z0-9]+`)

func NormalizeSlug(v string) string {
	v = strings.ToLower(strings.TrimSpace(v))
	v = slugRe.ReplaceAllString(v, "-")
	return strings.Trim(v, "-")
}

// ---- products -----------------------------------------------------------------

func (s *Store) Products(ctx context.Context, country, locale string, includeRestricted bool) ([]*Product, error) {
	sql, args, err := s.productsSQL(country, locale, includeRestricted)
	if err != nil {
		return nil, err
	}
	rows, err := s.Pool.Query(ctx, sql, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var items []*Product
	for rows.Next() {
		var p Product
		var countriesCSV string
		var compositionLocalized, colorsLocalized, sizesLocalized, careLocalized *string
		if err := rows.Scan(
			&p.ID, &p.Slug, &p.Category, &p.Price, &p.Image, &p.Fiber, &p.Stock, &p.Featured,
			&countriesCSV, &p.Visibility, &p.SKU, &p.Composition, &p.Colors, &p.Sizes, &p.Dimensions,
			&p.WeightGrams, &p.CareInstructions, &p.OriginCountry, &p.HSCode,
			&p.MinimumOrderQty, &p.LeadTimeDays, &p.ExportEnabled,
			&p.Name, &p.Summary, &compositionLocalized, &colorsLocalized, &sizesLocalized, &careLocalized,
		); err != nil {
			return nil, err
		}
		p.Countries = parseCSV(countriesCSV)
		if compositionLocalized != nil {
			p.Composition = *compositionLocalized
		}
		if colorsLocalized != nil {
			p.Colors = *colorsLocalized
		}
		if sizesLocalized != nil {
			p.Sizes = *sizesLocalized
		}
		if careLocalized != nil {
			p.CareInstructions = *careLocalized
		}
		items = append(items, &p)
	}
	return items, rows.Err()
}

func (s *Store) productsSQL(country, locale string, includeRestricted bool) (string, []any, error) {
	var b strings.Builder
	b.WriteString(`SELECT p.id,p.slug,p.category,p.price,p.image,COALESCE(p.fiber,''),p.stock,p.featured,
  p.countries,p.visibility,COALESCE(p.sku,''),COALESCE(p.composition,''),COALESCE(p.colors,''),COALESCE(p.sizes,''),COALESCE(p.dimensions,''),
  COALESCE(p.weight_grams,0),COALESCE(p.care_instructions,''),p.origin_country,COALESCE(p.hs_code,''),
  p.minimum_order_qty,COALESCE(p.lead_time_days,30),p.export_enabled,`)
	if locale == "es" {
		b.WriteString(`COALESCE(NULLIF(t.name,''),p.name) name,COALESCE(NULLIF(t.summary,''),p.summary) summary,
  COALESCE(NULLIF(t.composition,''),p.composition) composition_localized,
  COALESCE(NULLIF(t.colors,''),p.colors) colors_localized,
  COALESCE(NULLIF(t.sizes,''),p.sizes) sizes_localized,
  COALESCE(NULLIF(t.care_instructions,''),p.care_instructions) care_localized
  FROM products p LEFT JOIN product_translations t ON t.product_id=p.id AND t.locale=$1`)
	} else {
		b.WriteString(`COALESCE(NULLIF(en.name,''),p.name) name,COALESCE(NULLIF(en.summary,''),p.summary) summary,
  COALESCE(NULLIF(t.composition,''),COALESCE(NULLIF(en.composition,''),p.composition)) composition_localized,
  COALESCE(NULLIF(t.colors,''),COALESCE(NULLIF(en.colors,''),p.colors)) colors_localized,
  COALESCE(NULLIF(t.sizes,''),COALESCE(NULLIF(en.sizes,''),p.sizes)) sizes_localized,
  COALESCE(NULLIF(t.care_instructions,''),COALESCE(NULLIF(en.care_instructions,''),p.care_instructions)) care_localized
  FROM products p LEFT JOIN product_translations t ON t.product_id=p.id AND t.locale=$1
  LEFT JOIN product_translations en ON en.product_id=p.id AND en.locale='en'`)
	}
	b.WriteString(" WHERE p.active=TRUE")
	if !includeRestricted {
		b.WriteString(" AND p.visibility='public'")
	}
	if country != "PE" {
		b.WriteString(" AND p.export_enabled=TRUE")
	}
	b.WriteString(" ORDER BY p.featured DESC,p.name ASC")
	return b.String(), []any{locale}, nil
}

func (s *Store) ProductBySlug(ctx context.Context, slug, country, locale string, includeRestricted bool) (*Product, error) {
	items, err := s.Products(ctx, country, locale, includeRestricted)
	if err != nil {
		return nil, err
	}
	for _, p := range items {
		if p.Slug == slug {
			return p, nil
		}
	}
	return nil, pgx.ErrNoRows
}

// ---- cart ---------------------------------------------------------------------

func (s *Store) NormalizeCart(ctx context.Context, cart map[string]int, country, locale string, includeRestricted bool) ([]*Product, map[string]int) {
	normalized := map[string]int{}
	slugs := make([]string, 0, len(cart))
	for slug := range cart {
		slugs = append(slugs, slug)
	}
	sort.Strings(slugs)
	resolved := map[string]*Product{}
	for _, slug := range slugs {
		p, err := s.ProductBySlug(ctx, slug, country, locale, includeRestricted)
		if err != nil || p.Stock < 1 {
			continue
		}
		q := cart[slug]
		if q < 1 {
			q = 1
		}
		if q > 20 {
			q = 20
		}
		if q > p.Stock {
			q = p.Stock
		}
		normalized[slug] = q
		resolved[slug] = p
	}
	var items []*Product
	for slug, q := range normalized {
		p := resolved[slug]
		p.Quantity = q
		p.Subtotal = round2(p.Price * float64(q))
		copyP := *p
		items = append(items, &copyP)
	}
	sort.Slice(items, func(i, j int) bool { return items[i].Slug < items[j].Slug })
	return items, normalized
}

// ---- customers ----------------------------------------------------------------

func (s *Store) FindCustomerByEmail(ctx context.Context, email string) (*Customer, error) {
	return s.queryCustomer(ctx, "SELECT id,name,email,COALESCE(phone,''),COALESCE(document_number,''),COALESCE(country,''),COALESCE(city,''),COALESCE(last_interest,''),status,COALESCE(password_hash,''),COALESCE(catalog_access,'none'),COALESCE(preferred_language,'es'),last_login_at,COALESCE(internal_notes,''),COALESCE(google_email,'') FROM customers WHERE LOWER(email)=$1 ORDER BY id DESC LIMIT 1", email)
}

func (s *Store) FindCustomerByID(ctx context.Context, id int64) (*Customer, error) {
	return s.queryCustomer(ctx, "SELECT id,name,email,COALESCE(phone,''),COALESCE(document_number,''),COALESCE(country,''),COALESCE(city,''),COALESCE(last_interest,''),status,COALESCE(password_hash,''),COALESCE(catalog_access,'none'),COALESCE(preferred_language,'es'),last_login_at,COALESCE(internal_notes,''),COALESCE(google_email,'') FROM customers WHERE id=$1 LIMIT 1", id)
}

func (s *Store) FindCustomerByDocument(ctx context.Context, document string) (*Customer, error) {
	out, err := s.Pool.Query(ctx, "SELECT id FROM customers WHERE document_number=$1 ORDER BY id DESC LIMIT 1", document)
	if err != nil {
		return nil, err
	}
	defer out.Close()
	if !out.Next() {
		return nil, pgx.ErrNoRows
	}
	var id int64
	if err := out.Scan(&id); err != nil {
		return nil, err
	}
	return s.FindCustomerByID(ctx, id)
}

func (s *Store) FindCustomerByGoogleEmail(ctx context.Context, email string) (*Customer, error) {
	return s.queryCustomer(ctx, "SELECT id,name,email,COALESCE(phone,''),COALESCE(document_number,''),COALESCE(country,''),COALESCE(city,''),COALESCE(last_interest,''),status,COALESCE(password_hash,''),COALESCE(catalog_access,'none'),COALESCE(preferred_language,'es'),last_login_at,COALESCE(internal_notes,''),COALESCE(google_email,'') FROM customers WHERE LOWER(google_email)=$1 ORDER BY id DESC LIMIT 1", email)
}

func (s *Store) SetCustomerGoogleEmail(ctx context.Context, id int64, email string) error {
	_, err := s.Pool.Exec(ctx, "UPDATE customers SET google_email=$1 WHERE id=$2", email, id)
	return err
}

func (s *Store) queryCustomer(ctx context.Context, sql string, args ...any) (*Customer, error) {
	row := s.Pool.QueryRow(ctx, sql, args...)
	var c Customer
	err := row.Scan(&c.ID, &c.Name, &c.Email, &c.Phone, &c.DocumentNumber, &c.Country, &c.City,
		&c.LastInterest, &c.Status, &c.PasswordHash, &c.CatalogAccess, &c.PreferredLang, &c.LastLoginAt, &c.InternalNotes, &c.GoogleEmail)
	if err != nil {
		return nil, err
	}
	if err := s.Pool.QueryRow(ctx, `SELECT first_name,last_name,document_type,address FROM customers WHERE id=$1`, c.ID).Scan(&c.FirstName, &c.LastName, &c.DocumentType, &c.Address); err != nil {
		return nil, err
	}
	return &c, nil
}

func (s *Store) TouchLogin(ctx context.Context, id int64, locale string) error {
	_, err := s.Pool.Exec(ctx, "UPDATE customers SET last_login_at=now(),preferred_language=$2 WHERE id=$1", id, locale)
	return err
}

// CreateCustomer inserts a web-registered customer. Status starts as "pending",
// catalog_access as "pending" so the admin must approve access before the
// authenticated catalog becomes visible (mirrors PHP client-register).
func (s *Store) CreateCustomer(ctx context.Context, c Customer) (int64, string, error) {
	tx, err := s.Pool.Begin(ctx)
	if err != nil {
		return 0, "", err
	}
	defer tx.Rollback(ctx)
	c.Email = strings.ToLower(strings.TrimSpace(c.Email))
	if _, err = tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtext($1))`, c.Email); err != nil {
		return 0, "", err
	}
	var exists bool
	if err = tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM customers WHERE lower(email)=$1)`, c.Email).Scan(&exists); err != nil {
		return 0, "", err
	}
	if exists {
		return 0, "exists", fmt.Errorf("El correo ya está registrado")
	}
	var id int64
	err = tx.QueryRow(ctx, `INSERT INTO customers
  (name,email,phone,document_number,country,city,status,catalog_access,password_hash,preferred_language,internal_notes,google_email,first_name,last_name,document_type,address)
  VALUES ($1,$2,$3,$4,$5,$6,'active','pending',$7,$8,$9,$10,$11,$12,$13,$14) RETURNING id`,
		c.Name, c.Email, c.Phone, c.DocumentNumber, c.Country, c.City, c.PasswordHash, c.PreferredLang, c.InternalNotes, nilIfEmpty(c.GoogleEmail), c.FirstName, c.LastName, c.DocumentType, c.Address).Scan(&id)
	if err != nil {
		if strings.Contains(strings.ToLower(err.Error()), "unique") {
			return 0, "exists", err
		}
		return 0, "", err
	}
	if err = tx.Commit(ctx); err != nil {
		return 0, "", err
	}
	return id, "created", nil
}

func (s *Store) UpdateCustomerProfile(ctx context.Context, id int64, name, phone, document string) error {
	_, err := s.Pool.Exec(ctx, `UPDATE customers SET name=$1,phone=$2,document_number=$3 WHERE id=$4`, name, phone, document, id)
	return err
}

func (s *Store) UpdateCustomerPassword(ctx context.Context, id int64, hash string) error {
	_, err := s.Pool.Exec(ctx, `UPDATE customers SET password_hash=$1 WHERE id=$2`, hash, id)
	return err
}

func (s *Store) OrdersByEmail(ctx context.Context, email string) ([]*Order, error) {
	rows, err := s.Pool.Query(ctx, `SELECT id,order_code,product_name,amount,buyer_name,buyer_email,status,shipping_agency,COALESCE(shipping_tracking,''),created_at,updated_at FROM orders WHERE buyer_email=$1 ORDER BY created_at DESC`,
		strings.ToLower(email))
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []*Order
	for rows.Next() {
		var o Order
		if err := rows.Scan(&o.ID, &o.OrderCode, &o.ProductName, &o.Amount, &o.BuyerName, &o.BuyerEmail, &o.Status, &o.ShippingAgency, &o.ShippingTracking, &o.CreatedAt, &o.UpdatedAt); err != nil {
			return nil, err
		}
		out = append(out, &o)
	}
	return out, rows.Err()
}

// ---- claims -------------------------------------------------------------------

func (s *Store) InsertClaim(ctx context.Context, data map[string]any) (int64, error) {
	var id int64
	err := s.Pool.QueryRow(ctx, `INSERT INTO claims
  (claim_code,claim_type,consumer_name,document_type,document_number,email,phone,address,order_code,amount,item_type,item_description,minor_guardian,preferred_response,description,request,status,ip_address)
  VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18)
  RETURNING id`,
		data["claim_code"], data["claim_type"], data["consumer_name"], data["document_type"],
		data["document_number"], data["email"], data["phone"], data["address"], data["order_code"],
		data["amount"], data["item_type"], data["item_description"], data["minor_guardian"],
		data["preferred_response"], data["description"], data["request"], data["status"], data["ip_address"]).Scan(&id)
	return id, err
}

// ---- inquiries ----------------------------------------------------------------

func (s *Store) InsertInquiry(ctx context.Context, data map[string]any) (int64, error) {
	var id int64
	err := s.Pool.QueryRow(ctx, `INSERT INTO inquiries
  (inquiry_code,inquiry_type,name,company,email,phone,message,status,internal_notes)
  VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING id`,
		data["inquiry_code"], data["inquiry_type"], data["name"], data["company"],
		data["email"], data["phone"], data["message"], "nuevo", nil).Scan(&id)
	return id, err
}

func (s *Store) InsertExportInquiry(ctx context.Context, data map[string]any) (int64, error) {
	var id int64
	err := s.Pool.QueryRow(ctx, `INSERT INTO export_inquiries
  (inquiry_code,product_id,product_slug,product_name,company_name,contact_name,email,phone,country,city,quantity,preferred_incoterm,destination_place,message,ip_address)
  VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15) RETURNING id`,
		data["inquiry_code"], data["product_id"], data["product_slug"], data["product_name"],
		data["company_name"], data["contact_name"], data["email"], data["phone"], data["country"],
		data["city"], data["quantity"], data["preferred_incoterm"], data["destination_place"],
		data["message"], data["ip_address"]).Scan(&id)
	return id, err
}

// ---- visits -------------------------------------------------------------------

func (s *Store) TrackVisit(ctx context.Context, page, country, ip, userAgent, referrer string) {
	if len(userAgent) > 500 {
		userAgent = userAgent[:500]
	}
	if len(referrer) > 500 {
		referrer = referrer[:500]
	}
	_, _ = s.Pool.Exec(ctx, `INSERT INTO visits (page,country,ip_address,user_agent,referrer) VALUES ($1,$2,$3,$4,$5)`,
		page, country, ip, userAgent, referrer)
}

// ---- orders -------------------------------------------------------------------

var orderStatuses = []string{"pendiente_pago", "pagado", "preparando", "enviado", "entregado", "cancelado"}

func StatusLabel(status string) string {
	labels := map[string]string{
		"pendiente_pago": "Pendiente de pago", "pagado": "Pagado", "preparando": "Preparando",
		"enviado": "Enviado", "entregado": "Entregado", "cancelado": "Cancelado",
		"registrado": "Registrado", "en_revision": "En revisión", "respondido": "Respondido", "cerrado": "Cerrado",
	}
	if l, ok := labels[status]; ok {
		return l
	}
	return strings.Title(strings.ReplaceAll(status, "_", " "))
}

type lockedItem struct {
	Slug       string
	Name       string
	Category   string
	Price      float64
	Image      string
	Fiber      string
	Summary    string
	Stock      int
	Active     bool
	Countries  []string
	Visibility string
	Quantity   int
	Subtotal   float64
}

func (s *Store) CreateCheckoutOrder(ctx context.Context, cart map[string]int, country string, b Buyer, ip, userAgent string, customerAuthorized bool, locale string) (*Order, error) {
	tx, err := s.Pool.Begin(ctx)
	if err != nil {
		return nil, err
	}
	defer func() { _ = tx.Rollback(ctx) }()
	if len(b.CheckoutKey) > 80 {
		return nil, errors.New("Solicitud de compra inválida.")
	}
	if b.CheckoutKey != "" {
		if _, err := tx.Exec(ctx, `SELECT pg_advisory_xact_lock(hashtextextended($1,0))`, b.CheckoutKey); err != nil {
			return nil, err
		}
		var existing Order
		err := tx.QueryRow(ctx, `SELECT id,order_code,amount,buyer_email FROM orders WHERE checkout_key=$1`, b.CheckoutKey).Scan(&existing.ID, &existing.OrderCode, &existing.Amount, &existing.BuyerEmail)
		if err == nil {
			if !strings.EqualFold(existing.BuyerEmail, b.BuyerEmail) {
				return nil, errors.New("Solicitud de compra inválida.")
			}
			return &existing, nil
		}
		if !errors.Is(err, pgx.ErrNoRows) {
			return nil, err
		}
	}

	slugs := make([]string, 0, len(cart))
	for slug := range cart {
		slugs = append(slugs, slug)
	}
	sort.Strings(slugs)
	validSlug := regexp.MustCompile(`^[a-z0-9-]+$`)

	var items []lockedItem
	for _, rawSlug := range slugs {
		slug := strings.ToLower(strings.TrimSpace(rawSlug))
		if !validSlug.MatchString(slug) {
			continue
		}
		q := cart[rawSlug]
		if q < 1 {
			q = 1
		}
		if q > 20 {
			q = 20
		}
		var li lockedItem
		var countriesCSV string
		err := tx.QueryRow(ctx, `SELECT slug,name,category,price,image,COALESCE(fiber,''),COALESCE(summary,''),stock,active,countries,visibility FROM products WHERE slug=$1 LIMIT 1 FOR UPDATE`, slug).
			Scan(&li.Slug, &li.Name, &li.Category, &li.Price, &li.Image, &li.Fiber, &li.Summary, &li.Stock, &li.Active, &countriesCSV, &li.Visibility)
		if err != nil {
			return nil, errors.New("Una pieza del carrito ya no está disponible.")
		}
		if !li.Active {
			return nil, errors.New("Una pieza del carrito ya no está disponible.")
		}
		if li.Visibility == "authenticated" && !customerAuthorized {
			return nil, errors.New("Una pieza requiere acceso de cliente aprobado.")
		}
		countries := parseCSV(countriesCSV)
		if country != "PE" && !contains(countries, country) {
			return nil, errors.New("Una pieza no está disponible para el país seleccionado.")
		}
		if li.Stock < q {
			return nil, fmt.Errorf("Stock insuficiente para %s. Disponible: %d.", li.Name, li.Stock)
		}
		li.Quantity = q
		li.Subtotal = round2(li.Price * float64(q))
		items = append(items, li)
	}
	if len(items) == 0 {
		return nil, errors.New("Tu carrito está vacío.")
	}

	var subtotal float64
	for _, it := range items {
		subtotal = round2(subtotal + it.Subtotal)
	}
	shipping, err := checkoutShipping(subtotal, b.DeliveryMethod)
	if err != nil {
		return nil, err
	}
	amount := round2(subtotal + shipping)
	if b.DeliveryMethod == "pickup" {
		b.ShippingAgency = "Recojo en tienda"
	} else if b.DeliveryMethod == "delivery" {
		b.ShippingAgency = "Envío a domicilio"
	}

	lime := time.Now().In(LimaTZ)
	orderCode := fmt.Sprintf("ASC-%s-%s", lime.Format("060102"), randomHex(3))

	var summaryParts []string
	for _, it := range items {
		summaryParts = append(summaryParts, fmt.Sprintf("%d× %s", it.Quantity, it.Name))
	}
	summary := joinLimited(summaryParts, ", ", 160)
	first := items[0]

	if len(userAgent) > 500 {
		userAgent = userAgent[:500]
	}

	var orderID int64
	err = tx.QueryRow(ctx, `INSERT INTO orders
  (order_code,product_slug,product_name,amount,subtotal,shipping_cost,buyer_name,buyer_email,buyer_phone,document_number,country,region,city,address,shipping_agency,payment_method,status,customer_notes,ip_address,user_agent)
  VALUES ($1,$2,$3,$4,$5,$19,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,'pendiente_pago',$16,$17,$18) RETURNING id`,
		orderCode, first.Slug, summary, amount, subtotal, b.BuyerName, b.BuyerEmail, b.BuyerPhone,
		b.DocumentNumber, country, b.Region, b.City, b.Address, b.ShippingAgency, b.PaymentMethod,
		b.CustomerNotes, ip, userAgent, shipping).Scan(&orderID)
	if err != nil {
		return nil, errors.New("No pudimos registrar el pedido. Inténtalo nuevamente.")
	}

	for _, it := range items {
		choices := b.Selections[it.Slug]
		if len(choices) == 0 {
			choices = []ItemSelection{{Quantity: it.Quantity}}
		}
		var totalQuantity int
		for _, choice := range choices {
			if choice.Quantity < 1 || len(choice.Color) > 120 || len(choice.Size) > 120 {
				return nil, errors.New("Selección de prenda inválida.")
			}
			totalQuantity += choice.Quantity
			if _, err := tx.Exec(ctx, `INSERT INTO order_items(order_id,product_slug,product_name,unit_price,quantity,subtotal,selected_color,selected_size) VALUES($1,$2,$3,$4,$5,$6,$7,$8)`, orderID, it.Slug, it.Name, it.Price, choice.Quantity, round2(it.Price*float64(choice.Quantity)), choice.Color, choice.Size); err != nil {
				return nil, errors.New("No pudimos registrar el detalle del pedido.")
			}
		}
		if totalQuantity != it.Quantity {
			return nil, errors.New("Las cantidades seleccionadas no coinciden.")
		}
		if _, err := tx.Exec(ctx, `UPDATE products SET stock=stock-$1 WHERE slug=$2`, it.Quantity, it.Slug); err != nil {
			return nil, errors.New("No pudimos reservar el inventario.")
		}
	}
	if _, err := tx.Exec(ctx, `UPDATE orders SET inventory_committed_at=now() WHERE id=$1`, orderID); err != nil {
		return nil, err
	}
	if b.CheckoutKey != "" {
		if _, err := tx.Exec(ctx, `UPDATE orders SET checkout_key=$1 WHERE id=$2`, b.CheckoutKey, orderID); err != nil {
			return nil, err
		}
	}

	// Async-safe customer upsert by email (no FOR UPDATE lock to avoid deadlocks
	// between concurrent checkouts with the same email).
	var customerID int64
	err = tx.QueryRow(ctx, `SELECT id FROM customers WHERE LOWER(email)=$1 ORDER BY id DESC LIMIT 1`, b.BuyerEmail).Scan(&customerID)
	if err == nil {
		// Checkout delivery details are an order snapshot, not permission to overwrite
		// a verified account matched by email (especially during guest checkout).
		_, err = tx.Exec(ctx, `UPDATE customers SET last_interest=$1 WHERE id=$2`, summary, customerID)
	} else {
		err = tx.QueryRow(ctx, `INSERT INTO customers (name,email,phone,document_number,country,city,last_interest,status,internal_notes) VALUES ($1,$2,$3,$4,$5,$6,$7,'active',NULL) RETURNING id`,
			b.BuyerName, b.BuyerEmail, b.BuyerPhone, b.DocumentNumber, country, b.City, summary).Scan(&customerID)
	}
	if err != nil {
		return nil, errors.New("No pudimos registrar el pedido. Inténtalo nuevamente.")
	}

	if _, err := tx.Exec(ctx, `INSERT INTO order_status_history (order_id,from_status,to_status,notes,actor_name) VALUES ($1,NULL,'pendiente_pago','Pedido creado desde el checkout','Cliente web')`, orderID); err != nil {
		return nil, errors.New("No pudimos registrar el pedido. Inténtalo nuevamente.")
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, errors.New("No pudimos registrar el pedido. Inténtalo nuevamente.")
	}

	return &Order{ID: orderID, OrderCode: orderCode, Amount: amount}, nil
}

// Shipping is computed from locked catalog prices, never from a client total.
func checkoutShipping(subtotal float64, method string) (float64, error) {
	switch method {
	case "pickup":
		return 0, nil
	case "", "delivery":
		if subtotal >= 350 {
			return 0, nil
		}
		return 20, nil
	default:
		return 0, errors.New("Selecciona un tipo de entrega válido.")
	}
}

func (s *Store) FindOrder(ctx context.Context, code, email string) (*Order, error) {
	var o Order
	err := s.Pool.QueryRow(ctx, `SELECT id,order_code,product_name,amount,buyer_name,buyer_email,status,shipping_agency,COALESCE(shipping_tracking,''),created_at,updated_at FROM orders WHERE order_code=$1 AND buyer_email=$2 LIMIT 1`,
		code, strings.ToLower(email)).Scan(&o.ID, &o.OrderCode, &o.ProductName, &o.Amount, &o.BuyerName, &o.BuyerEmail, &o.Status, &o.ShippingAgency, &o.ShippingTracking, &o.CreatedAt, &o.UpdatedAt)
	if err != nil {
		return nil, err
	}
	return &o, nil
}

type ItemSelection struct {
	Quantity    int
	Color, Size string
}

type Buyer struct {
	Selections     map[string][]ItemSelection
	CheckoutKey    string
	BuyerName      string
	BuyerEmail     string
	BuyerPhone     string
	DocumentNumber string
	Region         string
	City           string
	Address        string
	ShippingAgency string
	DeliveryMethod string
	PaymentMethod  string
	CustomerNotes  string
}

type nullCountryCSV struct{}

func (nullCountryCSV) String() string { return "" }

var LimaTZ = mustLoadTZ()

func mustLoadTZ() *time.Location {
	loc, err := time.LoadLocation("America/Lima")
	if err != nil {
		return time.FixedZone("PET", -5*3600)
	}
	return loc
}

func round2(v float64) float64 {
	return float64(int64(v*100+0.5)) / 100
}

func randomHex(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		return ""
	}
	return strings.ToUpper(fmt.Sprintf("%x", b))
}

func randomBytesHex(n int) string {
	return randomHex(n)
}

func parseCSV(v string) []string {
	parts := strings.Split(v, ",")
	out := make([]string, 0, len(parts))
	for _, p := range parts {
		p = strings.ToUpper(strings.TrimSpace(p))
		if p != "" {
			out = append(out, p)
		}
	}
	if len(out) == 0 {
		return []string{"PE"}
	}
	return out
}

func contains(list []string, v string) bool {
	for _, item := range list {
		if item == v {
			return true
		}
	}
	return false
}

func joinLimited(parts []string, sep string, max int) string {
	out := strings.Join(parts, sep)
	if len(out) > max {
		out = out[:max]
	}
	return out
}
