package session

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
)

const cookieName = "ascencio_session"

type Flash struct {
	Type    string `json:"type,omitempty"`
	Message string `json:"message,omitempty"`
}

type LastOrder struct {
	Code           string  `json:"code,omitempty"`
	Email          string  `json:"email,omitempty"`
	Amount         float64 `json:"amount"`
	Payment        string  `json:"payment,omitempty"`
	EmailSimulated bool    `json:"emailSimulated,omitempty"`
}

type Store struct {
	PendingSocial *PendingSocial `json:"ps,omitempty"`
	Nonce      string         `json:"n,omitempty"`
	CSRF       string         `json:"c,omitempty"`
	Cart       map[string]int `json:"cart,omitempty"`
	CustomerID int64          `json:"uid,omitempty"`
	Flash      *Flash         `json:"f,omitempty"`
	LastOrder  *LastOrder     `json:"lo,omitempty"`
	ClaimCode  string         `json:"lc,omitempty"`
	ClaimMail  bool           `json:"lm,omitempty"`
	OAuthState string         `json:"os,omitempty"`
	fresh      bool           `json:"-"`
}

type PendingSocial struct {
    Provider string `json:"provider"`
    Subject string `json:"subject"`
    Email string `json:"email"`
    Name string `json:"name"`
    FirstName string `json:"firstName"`
    LastName string `json:"lastName"`
    Nonce string `json:"nonce"`
    Expires int64 `json:"expires"`
}

type Session struct {
	Data   *Store
	Secret []byte
	Secure bool

	cookie *http.Cookie
	loaded bool
	dirty  bool
	wrote  bool
}

func sign(secret []byte, payload []byte) string {
	mac := hmac.New(sha256.New, secret)
	mac.Write(payload)
	return base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
}

func newNonce() string {
	b := make([]byte, 16)
	_, _ = rand.Read(b)
	return base64.RawURLEncoding.EncodeToString(b)
}

func New(secret []byte, secure bool) *Session {
	nonce := newNonce()
	return &Session{
		Data:   &Store{Nonce: nonce, Cart: map[string]int{}, fresh: true},
		Secret: secret,
		Secure: secure,
		loaded: true,
		dirty:  true,
	}
}

func Load(r *http.Request, secret []byte, secure bool) *Session {
	cookie, err := r.Cookie(cookieName)
	if err != nil {
		return New(secret, secure)
	}
	encoded := cookie.Value
	dot := strings.LastIndex(encoded, ".")
	if dot < 0 {
		return New(secret, secure)
	}
	payload, sig := encoded[:dot], encoded[dot+1:]
	raw, err := base64.RawURLEncoding.DecodeString(payload)
	if err != nil {
		return New(secret, secure)
	}
	expected := sign(secret, raw)
	if !hmac.Equal([]byte(expected), []byte(sig)) {
		return New(secret, secure)
	}
	var data Store
	if err := json.Unmarshal(raw, &data); err != nil {
		return New(secret, secure)
	}
	if data.Cart == nil {
		data.Cart = map[string]int{}
	}
	return &Session{Data: &data, Secret: secret, Secure: secure, cookie: cookie, loaded: true, wrote: true}
}

func (s *Session) Save(w http.ResponseWriter) {
	if !s.dirty && s.wrote {
		return
	}
	if s.cookie == nil {
		s.cookie = &http.Cookie{Name: cookieName}
	}
	raw, err := json.Marshal(s.Data)
	if err != nil {
		return
	}
	encoded := base64.RawURLEncoding.EncodeToString(raw)
	sig := sign(s.Secret, raw)
	s.cookie.Path = "/"
	s.cookie.HttpOnly = true
	s.cookie.SameSite = http.SameSiteLaxMode
	s.cookie.Secure = s.Secure
	s.cookie.MaxAge = 60 * 60 * 24 * 30
	s.cookie.Value = encoded + "." + sig
	http.SetCookie(w, s.cookie)
	s.dirty = false
	s.wrote = true
}

func (s *Session) MarkDirty() { s.dirty = true }

func (s *Session) ResetID() {
	s.Data.Nonce = newNonce()
	s.MarkDirty()
}

func (s *Session) RotateAndClear() {
	s.Data.CustomerID = 0
	s.Data.Cart = map[string]int{}
	s.Data.Flash = nil
	s.Data.LastOrder = nil
	s.Data.ClaimCode = ""
	s.Data.ClaimMail = false
	s.Data.OAuthState = ""
	s.Data.PendingSocial = nil
	s.ResetID()
}

func (s *Session) CSRF() string {
	if s.Data.CSRF == "" {
		b := make([]byte, 32)
		_, _ = rand.Read(b)
		s.Data.CSRF = fmt.Sprintf("%x", b)
		s.MarkDirty()
	}
	return s.Data.CSRF
}

func (s *Session) VerifyCSRF(submitted string) bool {
	expected := s.Data.CSRF
	return expected != "" && submitted != "" && hmac.Equal([]byte(expected), []byte(submitted))
}

func (s *Session) Cart() map[string]int { return s.Data.Cart }

func (s *Session) SetCart(cart map[string]int) {
	if cart == nil {
		cart = map[string]int{}
	}
	s.Data.Cart = cart
	s.MarkDirty()
}
func (s *Session) CustomerID() int64 { return s.Data.CustomerID }
func (s *Session) SetCustomerID(id int64) {
	s.Data.CustomerID = id
	s.ResetID()
}

func (s *Session) SetFlash(f *Flash) {
	s.Data.Flash = f
	s.MarkDirty()
}

func (s *Session) PullFlash() *Flash {
	f := s.Data.Flash
	s.Data.Flash = nil
	if f != nil {
		s.MarkDirty()
	}
	return f
}

func (s *Session) SetLastOrder(o *LastOrder) {
	s.Data.LastOrder = o
	s.MarkDirty()
}

func (s *Session) LastOrder() *LastOrder { return s.Data.LastOrder }

func (s *Session) SetClaim(code string, mailSent bool) {
	s.Data.ClaimCode = code
	s.Data.ClaimMail = mailSent
	s.MarkDirty()
}

func (s *Session) OAuthState() string { return s.Data.OAuthState }

func (s *Session) SetOAuthState(state string) {
	s.Data.OAuthState = state
	s.MarkDirty()
}

func (s *Session) Claim() (string, bool) { return s.Data.ClaimCode, s.Data.ClaimMail }

func (s *Session) ClearCart() {
	s.Data.Cart = map[string]int{}
	s.MarkDirty()
}
