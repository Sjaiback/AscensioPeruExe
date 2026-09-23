package mailer

import (
	"crypto/tls"
	"encoding/base64"
	"fmt"
	"net"
	"strconv"
	"strings"
	"time"

	"ascencio/backend/internal/config"
)

// Send delivers an HTML message via SMTP using the same protocol as the PHP
// mailer (EHLO → optional STARTTLS → AUTH LOGIN → MAIL/RCPT/DATA). Falls back
// to false when SMTP is disabled or misconfigured, mirroring send_site_mail().
func Send(cfg *config.Config, to, subject, html string) bool {
	if cfg.SMTPHost == "" || cfg.SMTPUser == "" || cfg.SMTPPass == "" {
		return false
	}
	address := net.JoinHostPort(cfg.SMTPHost, strconv.Itoa(cfg.SMTPPort))
	conn, err := net.DialTimeout("tcp", address, 15*time.Second)
	if err != nil {
		return false
	}
	defer conn.Close()
	_ = conn.SetDeadline(time.Now().Add(15 * time.Second))
	br := newBufferedReader(conn)

	if cfg.SMTPSecret == "ssl" {
		tlsConn := tls.Client(conn, &tls.Config{ServerName: cfg.SMTPHost})
		if err := tlsConn.Handshake(); err != nil {
			return false
		}
		conn = tlsConn
		br = newBufferedReader(conn)
	}

	if code, _, ok := br.readReply(); !ok || code != 220 {
		return false
	}
	host := cfg.SMTPHost
	if _, _, ok := command(conn, br, "EHLO "+host, 250); !ok {
		return false
	}
	if cfg.SMTPSecret == "tls" {
		if _, _, ok := command(conn, br, "STARTTLS", 220); !ok {
			return false
		}
		tlsConn := tls.Client(conn, &tls.Config{ServerName: cfg.SMTPHost})
		if err := tlsConn.Handshake(); err != nil {
			return false
		}
		conn = tlsConn
		br = newBufferedReader(conn)
		if _, _, ok := command(conn, br, "EHLO "+host, 250); !ok {
			return false
		}
	}
	if _, _, ok := command(conn, br, "AUTH LOGIN", 334); !ok {
		return false
	}
	if _, _, ok := command(conn, br, base64.StdEncoding.EncodeToString([]byte(cfg.SMTPUser)), 334); !ok {
		return false
	}
	if _, _, ok := command(conn, br, base64.StdEncoding.EncodeToString([]byte(cfg.SMTPPass)), 235); !ok {
		return false
	}
	if _, _, ok := command(conn, br, "MAIL FROM:<"+cfg.MailFrom+">", 250); !ok {
		return false
	}
	if _, _, ok := command(conn, br, "RCPT TO:<"+to+">", 250, 251); !ok {
		return false
	}
	if _, _, ok := command(conn, br, "DATA", 354); !ok {
		return false
	}
	headers := []string{
		"Date: " + time.Now().Format(time.RFC1123Z),
		"From: " + cfg.MailFromName + " <" + cfg.MailFrom + ">",
		"To: <" + to + ">",
		"Subject: =?UTF-8?B?" + base64.StdEncoding.EncodeToString([]byte(subject)) + "?=",
		"MIME-Version: 1.0",
		"Content-Type: text/html; charset=UTF-8",
		"Content-Transfer-Encoding: 8bit",
	}
	payload := strings.Join(headers, "\r\n") + "\r\n\r\n" + html
	payload = dotStuff(payload)
	if _, _, ok := command(conn, br, payload+"\r\n.", 250); !ok {
		return false
	}
	_, _, _ = command(conn, br, "QUIT", 221)
	return true
}

func dotStuff(s string) string {
	var b strings.Builder
	for _, line := range strings.Split(s, "\n") {
		line = strings.TrimSuffix(line, "\r")
		if strings.HasPrefix(line, ".") {
			b.WriteString(".")
		}
		b.WriteString(line)
		b.WriteString("\r\n")
	}
	return b.String()
}

func command(conn net.Conn, br *bufferedReader, cmd string, expected ...int) (int, string, bool) {
	if _, err := conn.Write([]byte(cmd + "\r\n")); err != nil {
		return 0, "", false
	}
	code, text, ok := br.readReply()
	if !ok {
		return code, text, false
	}
	for _, e := range expected {
		if code == e {
			return code, text, true
		}
	}
	return code, text, false
}

type bufferedReader struct {
	conn net.Conn
	buf  []byte
	pos  int
}

func newBufferedReader(conn net.Conn) *bufferedReader {
	return &bufferedReader{conn: conn}
}

func (br *bufferedReader) readLine() (string, bool) {
	for {
		for i := br.pos; i < len(br.buf); i++ {
			if br.buf[i] == '\n' {
				line := string(br.buf[br.pos:i])
				br.pos = i + 1
				return strings.TrimRight(line, "\r"), true
			}
		}
		if len(br.buf) > 0 {
			br.buf = br.buf[br.pos:]
			br.pos = 0
		}
		tmp := make([]byte, 4096)
		n, err := br.conn.Read(tmp)
		if err != nil || n == 0 {
			return "", false
		}
		br.buf = append(br.buf, tmp[:n]...)
	}
}

func (br *bufferedReader) readReply() (int, string, bool) {
	text := ""
	for {
		line, ok := br.readLine()
		if !ok {
			return 0, text, false
		}
		text += line + "\n"
		if len(line) < 4 || line[3] == ' ' {
			code := 0
			fmt.Sscanf(line[:3], "%d", &code)
			return code, text, true
		}
	}
}
