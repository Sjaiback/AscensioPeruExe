package handlers

import (
	"fmt"
	"net/http"
	"strings"

	"ascencio/backend/internal/config"
	"ascencio/backend/internal/locate"
	"ascencio/backend/internal/session"
	"ascencio/backend/internal/store"
)

type App struct {
	CFG    *config.Config
	Store  *store.Store
	Secret []byte
}

type Ctx struct {
	App           *App
	W             http.ResponseWriter
	R             *http.Request
	SES           *session.Session
	Country       string
	Locale        string
	International bool
	Customer      *store.Customer
}

func (a *App) redirect(c *Ctx, path string) {
	c.SES.Save(c.W)
	http.Redirect(c.W, c.R, path, http.StatusFound)
}

// ---- request/context helpers -----------------------------------------------------

func (a *App) dollarCtx(w http.ResponseWriter, r *http.Request) *Ctx {
	secure := r.TLS != nil || strings.EqualFold(r.Header.Get("X-Forwarded-Proto"), "https")
	ses := session.Load(r, a.Secret, secure)
	country := locate.VisitorCountry(
		r.Header.Get("CF-IPCountry"),
		r.Header.Get("X-Country-Code"),
		r.URL.Query().Get("country"),
		a.CFG.AllowCountryOverride,
	)
	c := &Ctx{
		App:           a,
		W:             w,
		R:             r,
		SES:           ses,
		Country:       country,
		Locale:        locate.LocaleForCountry(country),
		International: locate.IsInternational(country),
	}
	if id := ses.CustomerID(); id > 0 {
		customer, err := a.Store.FindCustomerByID(r.Context(), id)
		if err == nil && customer != nil && customer.Status == "active" {
			c.Customer = customer
		} else {
			ses.SetCustomerID(0)
		}
	}
	return c
}

func (a *App) absURL(path string) string {
	base := strings.TrimRight(a.CFG.AppURL, "/")
	if base == "" {
		base = "http://localhost:" + a.CFG.Port
	}
	return base + "/" + strings.TrimLeft(path, "/")
}

func (a *App) frontendURL(path string) string {
	base := strings.TrimRight(a.CFG.FrontendURL, "/")
	if base == "" {
		return a.absURL(path)
	}
	return base + "/" + strings.TrimLeft(path, "/")
}

func (a *App) cartCount(c *Ctx) int {
	total := 0
	for _, q := range c.SES.Cart() {
		total += q
	}
	return total
}

func clientIP(r *http.Request) string {
	if xff := r.Header.Get("X-Forwarded-For"); xff != "" {
		return strings.TrimSpace(strings.Split(xff, ",")[0])
	}
	if ra := r.Header.Get("X-Real-IP"); ra != "" {
		return strings.TrimSpace(ra)
	}
	return r.RemoteAddr
}

func (a *App) customerAuthorized(c *Ctx) bool {
	return c.Customer != nil && c.Customer.CatalogAccess == "approved"
}

func (a *App) productsFor(c *Ctx) ([]*store.Product, error) {
	return a.Store.Products(c.R.Context(), c.Country, c.Locale, a.customerAuthorized(c))
}

func (a *App) productBySlug(c *Ctx, slug string) (*store.Product, error) {
	return a.Store.ProductBySlug(c.R.Context(), slug, c.Country, c.Locale, a.customerAuthorized(c))
}

func firstNonEmpty(values ...string) string {
	for _, v := range values {
		if strings.TrimSpace(v) != "" {
			return v
		}
	}
	return ""
}

func money(v float64) string {
	neg := v < 0
	if neg {
		v = -v
	}
	whole := int64(v)
	cents := int64((v-float64(whole))*100 + 0.5)
	s := fmt.Sprintf("%d", whole)
	var groups []string
	for len(s) > 3 {
		groups = append([]string{s[len(s)-3:]}, groups...)
		s = s[:len(s)-3]
	}
	groups = append([]string{s}, groups...)
	out := strings.Join(groups, ",")
	if neg {
		out = "-" + out
	}
	return "S/ " + out + fmt.Sprintf(".%02d", cents)
}