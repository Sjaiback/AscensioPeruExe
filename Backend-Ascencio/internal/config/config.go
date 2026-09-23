package config

import (
	"bufio"
	"os"
	"strconv"
	"strings"
)

type Config struct {
	AppURL               string
	FrontendURL          string
	AssetVersion         string
	Port                 string
	DBHost               string
	DBPort               int
	DBName               string
	DBUser               string
	DBPass               string
	MailFrom             string
	MailFromName         string
	SMTPEnabled          bool
	SMTPHost             string
	SMTPPort             int
	SMTPUser             string
	SMTPPass             string
	SMTPSecret           string
	BrevoEnabled         bool
	BrevoAPIKey          string
	BrevoSenderEmail     string
	BrevoSenderName      string
	GoogleTagID          string
	GoogleClientID       string
	GoogleClientSecret   string
	GithubClientID       string
	GithubClientSecret   string
	FacebookClientID     string
	FacebookClientSecret string
	DniRucToken          string
	DniRucBase           string
	NominatimBase        string
	NominatimEmail       string
	AtelierLat           string
	AtelierLon           string
	AtelierLabel         string
	AllowCountryOverride bool
	EnabledCountries     []string
	PaymentMethods       map[string]string
	ShippingAgencies     []string
	SessionSecret        string
	PublishToken         string
	StaticDir            string
}

func (c *Config) GoogleEnabled() bool { return c.GoogleClientID != "" && c.GoogleClientSecret != "" }
func (c *Config) GithubEnabled() bool { return c.GithubClientID != "" && c.GithubClientSecret != "" }
func (c *Config) FacebookEnabled() bool {
	return c.FacebookClientID != "" && c.FacebookClientSecret != ""
}

func (c *Config) DocsEnabled() bool { return c.DniRucToken != "" }
func (c *Config) BrevoConfigured() bool {
	return c.BrevoEnabled && strings.TrimSpace(c.BrevoAPIKey) != "" && strings.TrimSpace(c.BrevoSenderEmail) != ""
}

var defaultEnabledCountries = []string{"PE", "US", "ES", "CL"}

var defaultPaymentMethods = map[string]string{
	"yape":          "Yape / Plin",
	"transferencia": "Transferencia bancaria nacional",
	"tarjeta":       "Tarjeta / link de pago manual",
}

func Load(envPath string) (*Config, error) {
	loadEnvFile(envPath)
	cfg := &Config{
		AppURL:               get("APP_URL"),
		FrontendURL:          getDef("FRONTEND_URL", "http://localhost:3000"),
		AssetVersion:         getDef("ASSET_VERSION", "20260824-2"),
		Port:                 getDef("PORT", "8080"),
		DBHost:               getDef("DB_HOST", "127.0.0.1"),
		DBPort:               getInt("DB_PORT", 5432),
		DBName:               getDef("DB_NAME", "ascencio"),
		DBUser:               getDef("DB_USER", "postgres"),
		DBPass:               get("DB_PASS"),
		MailFrom:             getDef("MAIL_FROM", "ventas@ascencioperu.com"),
		MailFromName:         getDef("MAIL_FROM_NAME", "Ascencio Perú"),
		SMTPEnabled:          getBool("SMTP_ENABLED", false),
		SMTPHost:             getDef("SMTP_HOST", "smtp.tudominio.com"),
		SMTPPort:             getInt("SMTP_PORT", 587),
		SMTPUser:             get("SMTP_USER"),
		SMTPPass:             get("SMTP_PASS"),
		SMTPSecret:           getDef("SMTP_SECURE", "tls"),
		BrevoEnabled:         getBool("BREVO_ENABLED", false),
		BrevoAPIKey:          get("BREVO_API_KEY"),
		BrevoSenderEmail:     getDef("BREVO_SENDER_EMAIL", ""),
		BrevoSenderName:      getDef("BREVO_SENDER_NAME", "Ascencio Perú"),
		GoogleTagID:          get("GOOGLE_TAG_ID"),
		GoogleClientID:       get("GOOGLE_CLIENT_ID"),
		GoogleClientSecret:   get("GOOGLE_CLIENT_SECRET"),
		GithubClientID:       get("GITHUB_CLIENT_ID"),
		GithubClientSecret:   get("GITHUB_CLIENT_SECRET"),
		FacebookClientID:     get("FACEBOOK_CLIENT_ID"),
		FacebookClientSecret: get("FACEBOOK_CLIENT_SECRET"),
		DniRucToken:          get("DNIRUC_TOKEN"),
		DniRucBase:           getDef("DNIRUC_BASE", "https://dniruc.apisperu.com/api/v1"),
		NominatimBase:        getDef("NOMINATIM_BASE", "https://nominatim.openstreetmap.org"),
		NominatimEmail:       get("NOMINATIM_EMAIL"),
		AtelierLat:           getDef("ATELIER_LAT", "-12.0658"),
		AtelierLon:           getDef("ATELIER_LON", "-75.2065"),
		AtelierLabel:         getDef("ATELIER_LABEL", "Taller Ascencio · Huancayo, Perú"),
		AllowCountryOverride: getBool("ALLOW_COUNTRY_OVERRIDE", false),
		EnabledCountries:     defaultEnabledCountries,
		PaymentMethods:       defaultPaymentMethods,
		ShippingAgencies:     []string{"Shalom", "Olva Courier"},
		SessionSecret:        getDef("SESSION_SECRET", "ascencio-dev-secret-change-me"),
		PublishToken:         get("PUBLISH_TOKEN"),
		StaticDir:            getDef("STATIC_DIR", "data"),
	}
	if countries := get("ENABLED_COUNTRIES"); countries != "" {
		cfg.EnabledCountries = splitComma(countries)
	}
	return cfg, nil
}

func loadEnvFile(path string) {
	f, err := os.Open(path)
	if err != nil {
		return
	}
	defer f.Close()
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		key, value, ok := strings.Cut(line, "=")
		if !ok {
			continue
		}
		key = strings.TrimSpace(key)
		value = strings.TrimSpace(value)
		if os.Getenv(key) == "" {
			os.Setenv(key, value)
		}
	}
}

func get(key string) string { return os.Getenv(key) }

func getDef(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}

func getInt(key string, def int) int {
	if v := os.Getenv(key); v != "" {
		if n, err := strconv.Atoi(v); err == nil {
			return n
		}
	}
	return def
}

func getBool(key string, def bool) bool {
	if v := os.Getenv(key); v != "" {
		if b, err := strconv.ParseBool(v); err == nil {
			return b
		}
	}
	return def
}

func splitComma(s string) []string {
	parts := strings.Split(s, ",")
	out := make([]string, 0, len(parts))
	for _, p := range parts {
		p = strings.ToUpper(strings.TrimSpace(p))
		if p != "" {
			out = append(out, p)
		}
	}
	return out
}
