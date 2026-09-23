package handlers

import (
	"html"
	"log"
	"net/http"
	"regexp"
	"strings"

	"ascencio/backend/internal/mailer"
	"ascencio/backend/internal/store"
)

type CartData struct {
	Items    []*store.Product
	Count    int
	Subtotal float64
}

// cartData normalizes the session cart against live products and stock,
// mirroring PHP cart_items()/cart_count()/cart_subtotal().
func (a *App) cartData(c *Ctx) CartData {
	if c.International {
		return CartData{}
	}
	items, normalized := a.Store.NormalizeCart(c.R.Context(), c.SES.Cart(), c.Country, c.Locale, a.customerAuthorized(c))
	if !equalMaps(normalized, c.SES.Cart()) {
		c.SES.SetCart(normalized)
	}
	var count int
	var subtotal float64
	for _, it := range items {
		count += it.Quantity
		subtotal = subtotal + it.Subtotal
	}
	return CartData{Items: items, Count: count, Subtotal: subtotal}
}

func equalMaps(a, b map[string]int) bool {
	if len(a) != len(b) {
		return false
	}
	for k, v := range a {
		if b[k] != v {
			return false
		}
	}
	return true
}

var returnPathRe = regexp.MustCompile(`^[a-z0-9?&=_/.#-]+$`)

func sanitizeReturn(v string) string {
	v = strings.TrimSpace(v)
	if v == "" || strings.HasPrefix(v, "//") || !returnPathRe.MatchString(v) {
		return "/carrito"
	}
	if !strings.HasPrefix(v, "/") {
		v = "/" + v
	}
	return v
}

func minInt(a, b, c int) int {
	m := a
	if b < m {
		m = b
	}
	if c < m {
		m = c
	}
	return m
}

func exportOnlyText(locale string) string {
	texts := map[string]string{
		"es": "Las compras internacionales se atienden mediante cotización; no se procesa pago en línea.",
		"en": "International purchases are handled by quotation; online payment is not available.",
		"fr": "Les achats internationaux sont traités sur devis; aucun paiement en ligne.",
		"pt": "Compras internacionais são atendidas por cotação; não há pagamento online.",
		"de": "Internationale Käufe erfolgen per Angebot; keine Online-Zahlung.",
	}
	if t, ok := texts[locale]; ok {
		return t
	}
	return texts["en"]
}

func payLabel(methods map[string]string, key string) string {
	if label, ok := methods[key]; ok {
		return label
	}
	return strings.Title(strings.ReplaceAll(key, "_", " "))
}

func (a *App) sendOrderMail(buyer store.Buyer, order *store.Order) {
	subject := "Pedido Ascencio " + order.OrderCode
	body := "<p>Hola " + html.EscapeString(buyer.BuyerName) + ", registramos tu pedido <strong>" + html.EscapeString(order.OrderCode) + "</strong> por " + html.EscapeString(money(order.Amount)) + ".</p><p>El estado inicial es pendiente de pago. Nuestro equipo confirmará disponibilidad, datos de cobro y envío por el taller.</p>"
	if a.CFG.BrevoConfigured() {
		if mailer.SendBrevo(a.CFG, buyer.BuyerEmail, subject, body) {
			log.Printf("[brevo] confirmation sent for %s -> %s", order.OrderCode, buyer.BuyerEmail)
		} else {
			log.Printf("[brevo] unable to send confirmation for %s", order.OrderCode)
		}
		return
	}
	if !a.CFG.SMTPEnabled || a.CFG.SMTPHost == "" || a.CFG.SMTPUser == "" || a.CFG.SMTPPass == "" {
		log.Printf("[smtp simulation] confirmation for %s -> %s", order.OrderCode, buyer.BuyerEmail)
		return
	}
	if !mailer.Send(a.CFG, buyer.BuyerEmail, subject, body) {
		log.Printf("[smtp] unable to send confirmation for %s", order.OrderCode)
	}
}

// ---- shared helpers ---------------------------------------------------------------

func requestValues(r *http.Request) map[string]string {
	out := map[string]string{}
	for k, vs := range r.PostForm {
		if len(vs) > 0 {
			out[k] = vs[0]
		}
	}
	return out
}

func containsString(list []string, v string) bool {
	for _, item := range list {
		if item == v {
			return true
		}
	}
	return false
}

func dedupeStrings(list []string) []string {
	seen := map[string]bool{}
	var out []string
	for _, v := range list {
		if !seen[v] {
			seen[v] = true
			out = append(out, v)
		}
	}
	return out
}

func validEmail(v string) bool {
	if len(v) < 3 || len(v) > 254 || !strings.Contains(v, "@") {
		return false
	}
	at := strings.LastIndex(v, "@")
	if at < 1 || at == len(v)-1 {
		return false
	}
	local, domain := v[:at], v[at+1:]
	if strings.Contains(local, " ") || strings.Contains(domain, " ") {
		return false
	}
	return strings.Contains(domain, ".")
}

func utf8Len(v string) int {
	return len([]rune(v))
}