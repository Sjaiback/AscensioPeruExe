package handlers

import (
	"ascencio/backend/internal/session"
	"ascencio/backend/internal/store"
	"fmt"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestAddressAPIAccess(t *testing.T) {
	app := &App{}
	for _, method := range []string{"GET", "POST", "PUT", "DELETE"} {
		req := httptest.NewRequest(method, "/api/v1/addresses", strings.NewReader(`{}`))
		w := httptest.NewRecorder()
		app.HandleAPIAddresses(&Ctx{W: w, R: req, SES: session.New([]byte("test"), false)})
		if w.Code != 401 {
			t.Fatalf("unauthenticated %s returned %d", method, w.Code)
		}
	}
	for _, method := range []string{"POST", "PUT", "DELETE"} {
		req := httptest.NewRequest(method, "/api/v1/addresses", strings.NewReader(`{"id":1,"csrf":"wrong"}`))
		w := httptest.NewRecorder()
		app.HandleAPIAddresses(&Ctx{W: w, R: req, SES: session.New([]byte("test"), false), Customer: &store.Customer{ID: 1}})
		if w.Code != 403 {
			t.Fatalf("invalid CSRF %s returned %d", method, w.Code)
		}
	}
	ses := session.New([]byte("test"), false)
	body := fmt.Sprintf(`{"deliveryMethod":"delivery","addressId":1,"csrf":%q}`, ses.CSRF())
	req := httptest.NewRequest("POST", "/api/v1/checkout", strings.NewReader(body))
	w := httptest.NewRecorder()
	app.HandleAPICheckout(&Ctx{W: w, R: req, SES: ses})
	if w.Code != 401 {
		t.Fatalf("guest used a saved address: %d", w.Code)
	}
}
