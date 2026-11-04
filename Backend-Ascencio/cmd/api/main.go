package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"ascencio/backend/internal/config"
	"ascencio/backend/internal/handlers"
	"ascencio/backend/internal/store"
)

func main() {
	var envPath string
	flag.StringVar(&envPath, "env", defaultEnvPath(), "path to environment file")
	flag.Parse()

	if envPath == "" {
		envPath = ".env"
	}
	cfg, err := config.Load(envPath)
	if err != nil {
		log.Fatalf("config: %v", err)
	}
	if logFile := os.Getenv("LOG_FILE"); logFile != "" {
		f, err := os.OpenFile(logFile, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o644)
		if err == nil {
			log.SetOutput(f)
		}
	}
	log.Printf("env loaded (%q)", envPath)

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	dsn := fmt.Sprintf("postgres://%s:%s@%s:%d/%s",
		cfg.DBUser, cfg.DBPass, cfg.DBHost, cfg.DBPort, cfg.DBName)
	pool, err := pgxpool.New(ctx, dsn)
	if err != nil {
		log.Fatalf("pgxpool: %v", err)
	}
	defer pool.Close()
	if err := pool.Ping(ctx); err != nil {
		log.Fatalf("database ping: %v", err)
	}
	log.Printf("database ok (%s:%d/%s)", cfg.DBHost, cfg.DBPort, cfg.DBName)

	stSvc := store.New(pool)
	if err := stSvc.Migrate(ctx); err != nil {
		log.Fatalf("migrate: %v", err)
	}
	if crmDSN := os.Getenv("CRM_DATABASE_URL"); crmDSN != "" {
		crm, err := pgxpool.New(ctx, crmDSN)
		if err != nil {
			log.Fatal("CRM: configuración inválida")
		}
		defer crm.Close()
		stSvc.CRM = crm
		if err := stSvc.MigrateCommerceCRM(ctx); err != nil {
			log.Fatal("CRM: no se pudo preparar el puente comercial: ", err)
		}
		go stSvc.RunCRMSync(ctx)
	}

	app := &handlers.App{
		CFG:    cfg,
		Store:  stSvc,
		Secret: []byte(cfg.SessionSecret),
	}

	mux := http.NewServeMux()
	registerRoutes(mux, app, cfg)

	srv := &http.Server{
		Addr:         ":" + cfg.Port,
		Handler:      logRequests(mux),
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 30 * time.Second,
		IdleTimeout:  60 * time.Second,
	}
	go func() {
		log.Printf("ascencio listening on :%s", cfg.Port)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatalf("listen: %v", err)
		}
	}()

	<-ctx.Done()
	log.Println("shutting down…")
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	_ = srv.Shutdown(shutdownCtx)
}

func registerRoutes(mux *http.ServeMux, app *handlers.App, cfg *config.Config) {
	wrap := func(fn func(c *handlers.Ctx)) http.HandlerFunc {
		return func(w http.ResponseWriter, r *http.Request) {
			c := app.DollarCtx(w, r)
			defer c.SES.Save(w)
			fn(c)
		}
	}

	// OAuth flows (start + callback redirect to the React frontend)
	mux.HandleFunc("GET /cliente-acceso/google", wrap(app.HandleGoogleStart))
	mux.HandleFunc("GET /cliente-acceso/google/callback", wrap(app.HandleGoogleCallback))
	mux.HandleFunc("GET /cliente-acceso/github", wrap(app.HandleGithubStart))
	mux.HandleFunc("GET /cliente-acceso/github/callback", wrap(app.HandleGithubCallback))
	mux.HandleFunc("GET /cliente-acceso/facebook", wrap(app.HandleFacebookStart))
	mux.HandleFunc("GET /cliente-acceso/facebook/callback", wrap(app.HandleFacebookCallback))
	mux.HandleFunc("GET /api/document", wrap(app.HandleDocumentLookup))
	mux.HandleFunc("GET /api/address", wrap(app.HandleAddressSearch))
	mux.HandleFunc("GET /api/v1/products", wrap(app.HandleAPIProducts))
	mux.HandleFunc("OPTIONS /api/v1/products", wrap(app.HandleAPIProducts))
	mux.HandleFunc("GET /api/v1/products/{slug}", wrap(app.HandleAPIProduct))
	mux.HandleFunc("OPTIONS /api/v1/products/{slug}", wrap(app.HandleAPIProduct))
	mux.HandleFunc("GET /api/v1/session", wrap(app.HandleAPISession))
	mux.HandleFunc("OPTIONS /api/v1/session", wrap(app.HandleAPISession))
	mux.HandleFunc("POST /api/v1/auth/login", wrap(app.HandleAPILogin))
	mux.HandleFunc("OPTIONS /api/v1/auth/login", wrap(app.HandleAPILogin))
	mux.HandleFunc("POST /api/v1/auth/logout", wrap(app.HandleAPILogout))
	mux.HandleFunc("OPTIONS /api/v1/auth/logout", wrap(app.HandleAPILogout))
	mux.HandleFunc("POST /api/v1/auth/forgot", wrap(app.HandleAPIForgotPassword))
	mux.HandleFunc("OPTIONS /api/v1/auth/forgot", wrap(app.HandleAPIForgotPassword))
	mux.HandleFunc("POST /api/v1/auth/verify-code", wrap(app.HandleAPIVerifyResetCode))
	mux.HandleFunc("OPTIONS /api/v1/auth/verify-code", wrap(app.HandleAPIVerifyResetCode))
	mux.HandleFunc("POST /api/v1/auth/reset-password", wrap(app.HandleAPIResetPassword))
	mux.HandleFunc("OPTIONS /api/v1/auth/reset-password", wrap(app.HandleAPIResetPassword))
	mux.HandleFunc("POST /api/v1/cart", wrap(app.HandleAPICart))
	mux.HandleFunc("OPTIONS /api/v1/cart", wrap(app.HandleAPICart))
	mux.HandleFunc("POST /api/v1/auth/register", wrap(app.HandleAPIRegister))
	mux.HandleFunc("POST /api/v1/auth/profile", wrap(app.HandleAPICompleteProfile))
	for _, method := range []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"} {
		mux.HandleFunc(method+" /api/v1/addresses", wrap(app.HandleAPIAddresses))
	}
	for _, method := range []string{"POST", "OPTIONS"} {
		mux.HandleFunc(method+" /api/v1/auth/social-email", wrap(app.HandleAPISocialEmail))
		mux.HandleFunc(method+" /api/v1/auth/social-confirm", wrap(app.HandleAPISocialConfirm))
		mux.HandleFunc(method+" /api/v1/auth/social-cancel", wrap(app.HandleAPISocialCancel))
	}
	mux.HandleFunc("OPTIONS /api/v1/auth/profile", wrap(app.HandleAPICompleteProfile))
	mux.HandleFunc("OPTIONS /api/v1/auth/register", wrap(app.HandleAPIRegister))
	mux.HandleFunc("POST /api/v1/checkout", wrap(app.HandleAPICheckout))
	mux.HandleFunc("OPTIONS /api/v1/checkout", wrap(app.HandleAPICheckout))
	mux.HandleFunc("GET /api/v1/order-confirmation", wrap(app.HandleAPIOrderConfirmation))
	mux.HandleFunc("OPTIONS /api/v1/order-confirmation", wrap(app.HandleAPIOrderConfirmation))
	mux.HandleFunc("POST /api/v1/export-quote", wrap(app.HandleAPIExportQuote))
	mux.HandleFunc("OPTIONS /api/v1/export-quote", wrap(app.HandleAPIExportQuote))
	mux.HandleFunc("POST /api/v1/claims", wrap(app.HandleAPIClaims))
	mux.HandleFunc("OPTIONS /api/v1/claims", wrap(app.HandleAPIClaims))
	mux.HandleFunc("GET /api/v1/claim-confirmation", wrap(app.HandleAPIClaimConfirmation))
	mux.HandleFunc("OPTIONS /api/v1/claim-confirmation", wrap(app.HandleAPIClaimConfirmation))

	// Puente CRM → ecommerce (publicar prendas con foto; requiere PUBLISH_TOKEN)
	mux.HandleFunc("POST /api/v1/admin/products", wrap(app.HandlePublishProduct))
	mux.HandleFunc("OPTIONS /api/v1/admin/products", wrap(app.HandlePublishProduct))
	mux.HandleFunc("DELETE /api/v1/admin/products/{slug}", wrap(app.HandleUnpublishProduct))
	mux.HandleFunc("OPTIONS /api/v1/admin/products/{slug}", wrap(app.HandleUnpublishProduct))

	staticDir := cfg.StaticDir
	assets := http.StripPrefix("/assets/", http.FileServer(http.Dir(filepath.Join(staticDir, "assets"))))
	// Los assets nunca deben poder interpretarse como documentos activos.
	mux.Handle("GET /assets/", http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		assets.ServeHTTP(w, r)
	}))

	// legacy index.php alias
	mux.HandleFunc("GET /index.php", func(w http.ResponseWriter, r *http.Request) {
		http.Redirect(w, r, "/", http.StatusFound)
	})
}

func defaultEnvPath() string {
	if exe, err := os.Executable(); err == nil {
		// backend/cmd/api/bin/api.exe → backend/.env
		root := filepath.Dir(filepath.Dir(filepath.Dir(filepath.Dir(exe))))
		candidate := filepath.Join(root, ".env")
		if _, err := os.Stat(candidate); err == nil {
			return candidate
		}
	}
	return ".env"
}

func logRequests(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		next.ServeHTTP(w, r)
		if strings.HasPrefix(r.URL.Path, "/assets") || strings.HasPrefix(r.URL.Path, "/css") || strings.HasPrefix(r.URL.Path, "/js") {
			return
		}
		// OAuth callback queries contain single-use credentials: never log them.
		log.Printf("%s %s %s", r.Method, r.URL.EscapedPath(), time.Since(start).Round(time.Millisecond))
	})
}
