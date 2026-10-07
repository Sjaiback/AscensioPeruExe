package main

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestERPOriginProtection(t *testing.T) {
	handler := erpSecurity(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(204) }))
	for _, tc := range []struct {
		origin string
		want   int
	}{{"http://localhost:5000", 204}, {"https://evil.example", 403}, {"", 403}, {"null", 403}} {
		request := httptest.NewRequest("POST", "http://localhost:5000/pedidos", nil)
		request.Header.Set("Origin", tc.origin)
		recorder := httptest.NewRecorder()
		handler.ServeHTTP(recorder, request)
		if recorder.Code != tc.want {
			t.Errorf("origin %q status %d, want %d", tc.origin, recorder.Code, tc.want)
		}
	}
}
