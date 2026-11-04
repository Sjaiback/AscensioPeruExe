package handlers

import (
	"bytes"
	"mime/multipart"
	"net/http/httptest"
	"testing"

	"ascencio/backend/internal/config"
)

const testPublishToken = "token-de-prueba-suficientemente-largo"

func publishRequest(t *testing.T, fields map[string]string, imageName string, imageBody []byte) *Ctx {
	t.Helper()
	var body bytes.Buffer
	mw := multipart.NewWriter(&body)
	for k, v := range fields {
		if err := mw.WriteField(k, v); err != nil {
			t.Fatal(err)
		}
	}
	if imageName != "" {
		part, err := mw.CreateFormFile("image", imageName)
		if err != nil {
			t.Fatal(err)
		}
		if _, err = part.Write(imageBody); err != nil {
			t.Fatal(err)
		}
	}
	if err := mw.Close(); err != nil {
		t.Fatal(err)
	}
	req := httptest.NewRequest("POST", "/api/v1/admin/products", &body)
	req.Header.Set("Content-Type", mw.FormDataContentType())
	req.Header.Set("X-Publish-Token", testPublishToken)
	return &Ctx{W: httptest.NewRecorder(), R: req}
}

func newPublishApp() *App {
	return &App{CFG: &config.Config{PublishToken: testPublishToken, StaticDir: "../../data"}}
}

func validFields() map[string]string {
	return map[string]string{"slug": "polo-pima-azul", "name": "Polo de pima", "category": "Polos", "price": "89.90"}
}

// Un slug con "/" o ".." podría escribir fuera de assets/uploads.
func TestPublishRejectsUnsafeSlug(t *testing.T) {
	for _, slug := range []string{"../escape", "a/b", "Polo Azul", "..", "polo--azul", " "} {
		fields := validFields()
		fields["slug"] = slug
		c := publishRequest(t, fields, "", nil)
		newPublishApp().HandlePublishProduct(c)
		if got := c.W.(*httptest.ResponseRecorder).Code; got != 400 {
			t.Errorf("slug %q returned %d, want 400", slug, got)
		}
	}
}

// La extensión se deduce del contenido: un HTML disfrazado de .jpg no debe guardarse.
func TestPublishRejectsNonImageUpload(t *testing.T) {
	c := publishRequest(t, validFields(), "foto.jpg", []byte("<html><script>alert(1)</script></html>"))
	newPublishApp().HandlePublishProduct(c)
	if got := c.W.(*httptest.ResponseRecorder).Code; got != 400 {
		t.Fatalf("HTML upload returned %d, want 400", got)
	}
}

func TestPublishRequiresToken(t *testing.T) {
	c := publishRequest(t, validFields(), "", nil)
	c.R.Header.Set("X-Publish-Token", "incorrecto")
	newPublishApp().HandlePublishProduct(c)
	if got := c.W.(*httptest.ResponseRecorder).Code; got != 401 {
		t.Fatalf("wrong token returned %d, want 401", got)
	}

	// Sin token configurado la ruta no debe revelar que existe.
	c = publishRequest(t, validFields(), "", nil)
	app := &App{CFG: &config.Config{StaticDir: "../../data"}}
	app.HandlePublishProduct(c)
	if got := c.W.(*httptest.ResponseRecorder).Code; got != 404 {
		t.Fatalf("unconfigured token returned %d, want 404", got)
	}
}

func TestPublishRejectsInvalidPrice(t *testing.T) {
	fields := validFields()
	fields["price"] = "12abc"
	c := publishRequest(t, fields, "", nil)
	newPublishApp().HandlePublishProduct(c)
	if got := c.W.(*httptest.ResponseRecorder).Code; got != 400 {
		t.Fatalf("invalid price returned %d, want 400", got)
	}
}
