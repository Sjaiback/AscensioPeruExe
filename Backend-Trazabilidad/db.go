package main

import (
	"database/sql"
	"fmt"
	"log"
	"net/url"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"
)

// App centraliza la conexión y renders.
type App struct {
	db  *RebindDB
	tpl *TemplateMap
	soa *soaServiceClient
}

// Opt es una opción para combos.
type Opt struct {
	Value string
	Label string
}

// ---------------------------------------------------------------
// RebindDB/RecidTx: envoltorios que convierten los placeholders
// estilo SQLite (?, ?) y dialéctismos a PostgreSQL ($1, $2, ...) en
// tiempo de ejecución. Así los handlers conservan su sintaxis original.
// ---------------------------------------------------------------

// rebind convierte una consulta con placeholders `?` y dialéctismos
// SQLite a PostgreSQL, permitiendo usar argumentos posicionales pgx.
type RebindDB struct {
	*sql.DB
}

type RebindTx struct {
	*sql.Tx
}

// rebindSQL reescribe la consulta SQL de SQLite a PostgreSQL.
func rebindSQL(s string) string {
	// INSERT OR IGNORE → ON CONFLICT DO NOTHING (preserva semántica)
	if strings.Contains(s, "INSERT OR IGNORE INTO ") {
		s = strings.ReplaceAll(s, "INSERT OR IGNORE INTO ", "INSERT INTO ")
		s = s + " ON CONFLICT DO NOTHING"
	}
	// INSERT OR REPLACE → ON CONFLICT DO UPDATE (ver caso producto_ficha_tecnica)
	if strings.Contains(s, "INSERT OR REPLACE INTO ") {
		s = strings.ReplaceAll(s, "INSERT OR REPLACE INTO ", "INSERT INTO ")
		s = s + " ON CONFLICT DO NOTHING"
	}
	// GLOB (SQLite) → regexp (PostgreSQL)
	s = strings.ReplaceAll(s, "GLOB", "~")
	// fecha/hora actual
	s = strings.ReplaceAll(s, "datetime('now','localtime')", "now()")
	s = strings.ReplaceAll(s, "datetime('now')", "now()")
	s = strings.ReplaceAll(s, "date('now','localtime')", "current_date")
	s = strings.ReplaceAll(s, "date('now')", "current_date")
	// strftime → to_char (solo lo usado)
	s = strings.ReplaceAll(s, "strftime('%Y-%m-%d','now','localtime')", "to_char(now(),'YYYY-MM-DD')")
	s = strings.ReplaceAll(s, "strftime('%Y-%m-%d','now')", "to_char(now(),'YYYY-MM-DD')")
	s = strings.ReplaceAll(s, "strftime('%Y%m%d%H%M%S','now','localtime')", "to_char(now(),'YYYYMMDDHH24MISS')")
	// ROUND(expr, prec) → ROUND((expr)::numeric, prec):
	// en PostgreSQL round(double precision, int) no existe, solo round(numeric, int).
	s = convertRound(s)
	return rebind(s)
}

// convertRound reescribe ROUND(expr, prec) → ROUND((expr)::numeric, prec)
// para que las columnas double precision no rompan en PostgreSQL.
func convertRound(s string) string {
	const marker = "ROUND("
	var b strings.Builder
	i := 0
	for i < len(s) {
		idx := strings.Index(s[i:], marker)
		if idx < 0 {
			b.WriteString(s[i:])
			break
		}
		idx += i
		b.WriteString(s[i:idx])
		start := idx + len(marker)
		// busca el paréntesis de cierre balanceado
		depth := 1
		closed := -1
		for j := start; j < len(s); j++ {
			switch s[j] {
			case '(':
				depth++
			case ')':
				depth--
				if depth == 0 {
					closed = j
					j = len(s)
				}
			}
		}
		if closed < 0 {
			b.WriteString(s[idx:])
			break
		}
		inner := s[start:closed]
		// separa los dos argumentos por la coma de nivel 0
		comma := -1
		depth = 0
		for k := 0; k < len(inner); k++ {
			switch inner[k] {
			case '(':
				depth++
			case ')':
				depth--
			case ',':
				if depth == 0 {
					comma = k
				}
			}
		}
		if comma >= 0 {
			// ROUND(expr, prec) → ROUND((expr)::numeric, prec)
			b.WriteString("ROUND((" + inner[:comma] + ")::numeric, " + strings.TrimSpace(inner[comma+1:]) + ")")
		} else {
			// ROUND de un solo argumento: válido en PG tal cual
			b.WriteString(marker + inner + ")")
		}
		i = closed + 1
	}
	return b.String()
}

// rebind convierte los `?` en `$N` para PostgreSQL.
func rebind(s string) string {
	var b strings.Builder
	b.Grow(len(s) + 8)
	n := 0
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c == '?' {
			n++
			b.WriteString("$")
			b.WriteString(strconv.Itoa(n))
			continue
		}
		b.WriteByte(c)
	}
	return b.String()
}

// rebindTx reescribe una consulta de transacción SQLite→PG.
func (t *RebindTx) Exec(query string, args ...any) (sql.Result, error) {
	return t.Tx.Exec(rebindSQL(query), args...)
}

func (t *RebindTx) Query(query string, args ...any) (*sql.Rows, error) {
	return t.Tx.Query(rebindSQL(query), args...)
}

func (t *RebindTx) QueryRow(query string, args ...any) *sql.Row {
	return t.Tx.QueryRow(rebindSQL(query), args...)
}

// RebindDB métodos.
func (d *RebindDB) Exec(query string, args ...any) (sql.Result, error) {
	return d.DB.Exec(rebindSQL(query), args...)
}

func (d *RebindDB) Query(query string, args ...any) (*sql.Rows, error) {
	return d.DB.Query(rebindSQL(query), args...)
}

func (d *RebindDB) QueryRow(query string, args ...any) *sql.Row {
	return d.DB.QueryRow(rebindSQL(query), args...)
}

func (d *RebindDB) Begin() (*RebindTx, error) {
	tx, err := d.DB.Begin()
	if err != nil {
		return nil, err
	}
	return &RebindTx{tx}, nil
}

// nextCode genera el siguiente código secuencial para una tabla/columna.
// LLama y devuelve ej: tabla=trabajadores col=codigo_trabajador prefijo="TR-" -> TR-056
func nextCode(db *RebindDB, table, column, prefix string) (string, error) {
	query := fmt.Sprintf("SELECT %s FROM %s WHERE %s LIKE $1 AND %s ~ '[0-9]' ORDER BY %s DESC LIMIT 1",
		column, table, column, column, column)
	var last string
	err := db.QueryRow(query, prefix+"%").Scan(&last)
	if err != nil && err != sql.ErrNoRows {
		return "", err
	}
	re := regexp.MustCompile(`[0-9]+$`)
	m := re.FindString(last)
	n := 0
	if m != "" {
		if v, e := strconv.Atoi(m); e == nil {
			n = v
		}
	}
	n++
	// tres dígitos mínimo
	return fmt.Sprintf("%s%03d", prefix, n), nil
}

// nextNumericCode genera código con sufijo numérico incrementable (p.ej. R_012).
func nextNumericCode(db *RebindDB, table, column, prefix string) (string, error) {
	query := fmt.Sprintf("SELECT %s FROM %s WHERE %s LIKE $1 ORDER BY %s DESC LIMIT 1", column, table, column, column)
	var last string
	err := db.QueryRow(query, prefix+"%").Scan(&last)
	if err != nil && err != sql.ErrNoRows {
		return "", err
	}
	re := regexp.MustCompile(`[0-9]+$`)
	m := re.FindString(last)
	n := 0
	if m != "" {
		if v, e := strconv.Atoi(m); e == nil {
			n = v
		}
	}
	n++
	return fmt.Sprintf("%s%03d", prefix, n), nil
}

// opts devuelve lista de opciones (valor, etiqueta) para combos.
func opts(db *RebindDB, sqlStr string, args ...any) ([]Opt, error) {
	rows, err := db.Query(sqlStr, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []Opt{}
	for rows.Next() {
		var v, l string
		if err := rows.Scan(&v, &l); err != nil {
			return nil, err
		}
		list = append(list, Opt{Value: v, Label: l})
	}
	return list, rows.Err()
}

// qOne escanea una fila hacia un mapa genérico.
func qOne(db *RebindDB, sqlStr string, args ...any) (map[string]any, error) {
	rows, err := db.Query(sqlStr, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	cols, err := rows.Columns()
	if err != nil {
		return nil, err
	}
	if !rows.Next() {
		return nil, sql.ErrNoRows
	}
	ret := make(map[string]any)
	vals := make([]any, len(cols))
	ptrs := make([]any, len(cols))
	for i := range vals {
		ptrs[i] = &vals[i]
	}
	if err := rows.Scan(ptrs...); err != nil {
		return nil, err
	}
	for i, c := range cols {
		ret[c] = vals[i]
	}
	return ret, rows.Err()
}

// qAll escanea todas las filas de una consulta como mapas.
func qAll(db *RebindDB, sqlStr string, args ...any) ([]map[string]any, error) {
	rows, err := db.Query(sqlStr, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	cols, err := rows.Columns()
	if err != nil {
		return nil, err
	}
	out := []map[string]any{}
	for rows.Next() {
		vals := make([]any, len(cols))
		ptrs := make([]any, len(cols))
		for i := range vals {
			ptrs[i] = &vals[i]
		}
		if err := rows.Scan(ptrs...); err != nil {
			return nil, err
		}
		row := make(map[string]any)
		for i, c := range cols {
			row[c] = vals[i]
		}
		out = append(out, row)
	}
	return out, rows.Err()
}

// strVal convierte un valor de mapa a string (nullable-friendly).
func strVal(v any) string {
	if v == nil {
		return ""
	}
	switch t := v.(type) {
	case string:
		return t
	case []byte:
		return string(t)
	case time.Time:
		return t.Format("2006-01-02 15:04:05")
	case int64:
		return strconv.FormatInt(t, 10)
	case float64:
		return strconv.FormatFloat(t, 'f', -1, 64)
	case bool:
		if t {
			return "1"
		}
		return "0"
	default:
		return fmt.Sprintf("%v", t)
	}
}

// formVal devuelve el valor de un campo del formulario posteado.
func formVal(r *url.Values, key string) string {
	return r.Get(key)
}

// hasForm devuelve true si el checkbox fue marcado.
func hasForm(r *url.Values, key string) bool {
	return r.Get(key) != ""
}

// cleanPath normaliza nombres de archivo de plantilla.
func cleanPath(name string) string {
	return strings.TrimSuffix(filepath.Base(name), filepath.Ext(name))
}

func init() {
	log.SetFlags(log.LstdFlags)
}
