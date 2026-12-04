package handlers

import (
	"encoding/json"
	"net/http"
	"os"
	"strings"

	"golang.org/x/crypto/bcrypt"

	"ascencio/backend/internal/store"
)

// The React storefront consumes these small JSON resources while the existing
// server-rendered routes remain available for backwards compatibility.
type apiColor struct {
	Name string `json:"name"`
	Hex  string `json:"hex"`
}

type apiProduct struct {
	Slug        string     `json:"slug"`
	Name        string     `json:"name"`
	Category    string     `json:"category"`
	Fiber       string     `json:"fiber"`
	Description string     `json:"description"`
	Price       float64    `json:"price"`
	Image       string     `json:"image"`
	Gallery     []string   `json:"gallery"`
	Colors      []apiColor `json:"colors"`
	Sizes       []string   `json:"sizes"`
	Public      bool       `json:"public"`
	Badge       string     `json:"badge,omitempty"`
	Stock       int        `json:"stock"`
}

func apiImagePath(image string) string {
	image = strings.TrimSpace(strings.ReplaceAll(image, "\\", "/"))
	image = strings.TrimPrefix(image, "/")
	if strings.HasPrefix(image, "assets/") {
		return "/" + image
	}
	return "/assets/" + strings.TrimPrefix(image, "assets/")
}

func parseAPIList(value string) []string {
	parts := strings.Split(value, ",")
	out := make([]string, 0, len(parts))
	for _, part := range parts {
		part = strings.TrimSpace(part)
		if part != "" {
			out = append(out, part)
		}
	}
	return out
}

func apiProductFrom(p *store.Product) apiProduct {
	image := apiImagePath(p.Image)
	colors := make([]apiColor, 0)
	for _, raw := range parseAPIList(p.Colors) {
		name, hex := raw, "#b9b0a5"
		if pieces := strings.SplitN(raw, ":", 2); len(pieces) == 2 {
			name, hex = strings.TrimSpace(pieces[0]), strings.TrimSpace(pieces[1])
		}
		colors = append(colors, apiColor{Name: name, Hex: hex})
	}
	if len(colors) == 0 {
		colors = append(colors, apiColor{Name: "Natural", Hex: "#b9b0a5"})
	}
	sizes := parseAPIList(p.Sizes)
	if len(sizes) == 0 {
		sizes = []string{"Única"}
	}
	badge := ""
	if p.Featured {
		badge = "Selección de la casa"
	}
	return apiProduct{
		Slug: p.Slug, Name: p.Name, Category: p.Category, Fiber: p.Fiber,
		Description: p.Summary, Price: p.Price, Image: image, Gallery: []string{image},
		Colors: colors, Sizes: sizes, Public: p.Visibility == "public", Badge: badge, Stock: p.Stock,
	}
}

func (a *App) writeAPI(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(value)
}

func (a *App) apiHeaders(c *Ctx) {
	// Persist a freshly-created session/CSRF cookie before the JSON body writes headers.
	c.SES.Save(c.W)
	origin := c.R.Header.Get("Origin")
	allowed := origin == "http://localhost:3000" || origin == "http://127.0.0.1:3000" || origin == os.Getenv("FRONTEND_ORIGIN")
	if allowed {
		c.W.Header().Set("Access-Control-Allow-Origin", origin)
		c.W.Header().Set("Access-Control-Allow-Credentials", "true")
		c.W.Header().Set("Vary", "Origin")
	}
	c.W.Header().Set("Access-Control-Allow-Headers", "Content-Type, X-CSRF-Token")
	c.W.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
}

func (a *App) handleAPIProducts(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	items, err := a.productsFor(c)
	if err != nil {
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo cargar el catálogo."})
		return
	}
	products := make([]apiProduct, 0, len(items))
	for _, item := range items {
		products = append(products, a.productWithGallery(item))
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{"products": products, "locale": c.Locale, "country": c.Country})
}

func (a *App) handleAPIProduct(c *Ctx, slug string) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	p, err := a.productBySlug(c, cleanSlug(slug))
	if err != nil {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "Producto no encontrado."})
		return
	}
	a.writeAPI(c.W, http.StatusOK, a.productWithGallery(p))
}

type apiCustomer struct {
	FirstName string `json:"firstName"`
	LastName string `json:"lastName"`
	DocumentType string `json:"documentType"`
	Address string `json:"address"`
	ProfileComplete bool `json:"profileComplete"`
	ID             int64  `json:"id"`
	Name           string `json:"name"`
	Email          string `json:"email"`
	Phone          string `json:"phone"`
	DocumentNumber string `json:"documentNumber"`
	Country        string `json:"country"`
	City           string `json:"city"`
	CatalogAccess  string `json:"catalogAccess"`
}

func apiCustomerFrom(customer *store.Customer) apiCustomer {
	return apiCustomer{ID: customer.ID, Name: customer.Name, Email: customer.Email, Phone: customer.Phone, DocumentNumber: customer.DocumentNumber, Country: customer.Country, City: customer.City, CatalogAccess: customer.CatalogAccess,FirstName:customer.FirstName,LastName:customer.LastName,DocumentType:customer.DocumentType,Address:customer.Address,ProfileComplete:customer.ProfileComplete()}
}

func (a *App) handleAPISession(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	result := map[string]any{"authenticated": c.Customer != nil, "csrf": c.SES.CSRF(), "cartCount": a.cartCount(c), "cart": c.SES.Cart(), "providers": map[string]bool{"google": a.CFG.GoogleEnabled(), "github": a.CFG.GithubEnabled(), "facebook": a.CFG.FacebookEnabled()}}
	if p:=pendingSocial(c);p!=nil { result["socialVerification"]=map[string]string{"provider":p.Provider,"email":p.Email} }
	if c.Customer != nil {
		result["customer"] = apiCustomerFrom(c.Customer)
		if orders, err := a.Store.OrdersByEmail(c.R.Context(), c.Customer.Email); err == nil {
			result["orders"] = orders
		}
	}
	c.SES.Save(c.W)
	a.writeAPI(c.W, http.StatusOK, result)
}

func (a *App) handleAPILogin(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	var input struct {
		Email    string `json:"email"`
		Password string `json:"password"`
		CSRF     string `json:"csrf"`
	}
	if err := json.NewDecoder(c.R.Body).Decode(&input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	csrf := input.CSRF
	if csrf == "" {
		csrf = c.R.Header.Get("X-CSRF-Token")
	}
	if !c.SES.VerifyCSRF(csrf) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	identity := strings.ToLower(strings.TrimSpace(input.Email))
	var customer *store.Customer
	var err error
	if strings.Contains(identity, "@") {
		customer, err = a.Store.FindCustomerByEmail(c.R.Context(), identity)
	} else if isDocNumber(identity) {
		customer, err = a.Store.FindCustomerByDocument(c.R.Context(), identity)
	} else {
		err = store.ErrNotFound
	}
	if err != nil || customer == nil || customer.PasswordHash == "" || bcrypt.CompareHashAndPassword([]byte(customer.PasswordHash), []byte(input.Password)) != nil {
		a.writeAPI(c.W, http.StatusUnauthorized, map[string]string{"error": "Correo, documento o contraseña incorrectos."})
		return
	}
	if err := a.Store.TouchLogin(c.R.Context(), customer.ID, c.Locale); err != nil {
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No se pudo actualizar la sesión."})
		return
	}
	c.SES.SetCustomerID(customer.ID)
	c.SES.Save(c.W)
	a.writeAPI(c.W, http.StatusOK, map[string]any{"authenticated": true, "customer": apiCustomerFrom(customer), "csrf": c.SES.CSRF()})
}

func (a *App) handleAPILogout(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	if csrf := c.R.Header.Get("X-CSRF-Token"); !c.SES.VerifyCSRF(csrf) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	c.SES.RotateAndClear()
	c.SES.Save(c.W)
	a.writeAPI(c.W, http.StatusOK, map[string]bool{"authenticated": false})
}

func (a *App) handleAPICart(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	if !c.SES.VerifyCSRF(c.R.Header.Get("X-CSRF-Token")) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	var input struct {
		Slug     string `json:"slug"`
		Quantity int    `json:"quantity"`
		Action   string `json:"action"`
	}
	if err := json.NewDecoder(c.R.Body).Decode(&input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if c.International {
		a.writeAPI(c.W, http.StatusForbidden, map[string]string{"error": "Las compras internacionales requieren cotización."})
		return
	}
	slug := cleanSlug(input.Slug)
	if slug == "" {
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]string{"error": "Producto inválido."})
		return
	}
	cart := c.SES.Cart()
	if input.Action == "remove" || input.Quantity < 1 {
		delete(cart, slug)
	} else {
		p, err := a.productBySlug(c, slug)
		if err != nil || p.Stock < 1 {
			a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]string{"error": "Producto no disponible."})
			return
		}
		cart[slug] = minInt(20, p.Stock, input.Quantity)
	}
	c.SES.SetCart(cart)
	data := a.cartData(c)
	c.SES.Save(c.W)
	a.writeAPI(c.W, http.StatusOK, map[string]any{"count": data.Count, "subtotal": data.Subtotal, "cart": c.SES.Cart()})
}
