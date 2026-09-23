package mailer

import (
	"bytes"
	"context"
	"encoding/json"
	"log"
	"net"
	"net/http"
	"strings"
	"time"

	"ascencio/backend/internal/config"
)

// SendBrevo delivers an HTML message through Brevo's transactional email API.
// The API key is only sent in the request header and is never logged.
func SendBrevo(cfg *config.Config, to, subject, html string) bool {
	if !cfg.BrevoConfigured() || strings.TrimSpace(to) == "" {
		return false
	}
	payload := struct {
		Sender struct {
			Email string `json:"email"`
			Name  string `json:"name,omitempty"`
		} `json:"sender"`
		To []struct {
			Email string `json:"email"`
		} `json:"to"`
		Subject     string `json:"subject"`
		HTMLContent string `json:"htmlContent"`
	}{
		Subject: subject, HTMLContent: html,
	}
	payload.Sender.Email = cfg.BrevoSenderEmail
	payload.Sender.Name = cfg.BrevoSenderName
	payload.To = []struct {
		Email string `json:"email"`
	}{{Email: to}}
	body, err := json.Marshal(payload)
	if err != nil {
		return false
	}
	req, err := http.NewRequest(http.MethodPost, "https://api.brevo.com/v3/smtp/email", bytes.NewReader(body))
	if err != nil {
		return false
	}
	req.Header.Set("accept", "application/json")
	req.Header.Set("content-type", "application/json")
	req.Header.Set("api-key", cfg.BrevoAPIKey)
	// Brevo's authorised-IP policy is currently configured for the public IPv4.
	// Force the transactional request over IPv4 so a rotating IPv6 does not
	// intermittently reject otherwise valid order confirmations.
	dialer := &net.Dialer{Timeout: 15 * time.Second}
	transport := &http.Transport{DialContext: func(ctx context.Context, network, address string) (net.Conn, error) {
		return dialer.DialContext(ctx, "tcp4", address)
	}}
	client := &http.Client{Timeout: 20 * time.Second, Transport: transport}
	res, err := client.Do(req)
	if err != nil {
		log.Printf("[brevo] request failed: %v", err)
		return false
	}
	defer res.Body.Close()
	if res.StatusCode < 200 || res.StatusCode >= 300 {
		log.Printf("[brevo] API returned HTTP %d", res.StatusCode)
		return false
	}
	return true
}
