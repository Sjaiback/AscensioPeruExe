package main

import (
	"net/http"
	"net/url"
)

// Local administration still needs protection from cross-site form submissions.
func erpSecurity(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("X-Frame-Options", "DENY")
		w.Header().Set("Referrer-Policy", "same-origin")
		w.Header().Set("Cache-Control", "no-store")
		if r.Method != "GET" && r.Method != "HEAD" && r.Method != "OPTIONS" {
			origin := r.Header.Get("Origin")
			if origin == "" {
				origin = r.Header.Get("Referer")
			}
			u, err := url.Parse(origin)
			if err != nil || u.Host != r.Host || u.User != nil || (u.Scheme != "http" && u.Scheme != "https") {
				http.Error(w, "Solicitud no autorizada. Abre el formulario desde este ERP.", http.StatusForbidden)
				return
			}
			r.Body = http.MaxBytesReader(w, r.Body, 30<<20)
		}
		next.ServeHTTP(w, r)
	})
}
