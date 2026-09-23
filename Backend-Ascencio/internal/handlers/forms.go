package handlers

import (
	"crypto/rand"
	"fmt"
	"strings"
	"time"

	"ascencio/backend/internal/mailer"
)

var incoterms = []string{"EXW", "FCA", "FOB", "CFR", "CIF", "DAP", "DDP"}
var docTypes = []string{"DNI", "CE", "RUC", "PASSPORT"}

// ---- helpers --------------------------------------------------------------------------

func (a *App) mailAdmin(subject, body string) {
	to := firstNonEmpty(a.CFG.MailFrom, "ventas@ascencioperu.com")
	_ = mailer.Send(a.CFG, to, subject, body)
}

func claimCode() string {
	return fmt.Sprintf("LR-%s-%s", time.Now().In(limeTZ).Format("20060102"), randomHex(3))
}

func contactCode() string {
	return fmt.Sprintf("COT-%s-%s", time.Now().In(limeTZ).Format("060102"), randomHex(3))
}

func exportCode() string {
	return fmt.Sprintf("EXP-%s-%s", time.Now().In(limeTZ).Format("060102"), randomHex(3))
}

func parseInt(v string) (int, error) {
	n := 0
	_, err := fmt.Sscanf(strings.TrimSpace(v), "%d", &n)
	return n, err
}

func parseMoney(v string) (float64, error) {
	v = strings.ReplaceAll(strings.TrimSpace(v), "S/ ", "")
	v = strings.ReplaceAll(v, ",", "")
	f := 0.0
	_, err := fmt.Sscanf(v, "%f", &f)
	return f, err
}

var limeTZ = func() *time.Location {
	loc, err := time.LoadLocation("America/Lima")
	if err != nil {
		return time.FixedZone("PET", -5*3600)
	}
	return loc
}()

func randomHex(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		return ""
	}
	return strings.ToUpper(fmt.Sprintf("%x", b))
}