package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"math"
	"net/http"
	"regexp"
	"strconv"
	"strings"
	"time"
)

const soaReceiptPath = "/api/soa/v1/inventario/commands/recepciones"

var soaReceiptPricePattern = regexp.MustCompile(`^[0-9]{1,10}(\.[0-9]{1,4})?$`)

const soaPurchaseOutboxDDL = `CREATE TABLE IF NOT EXISTS soa_compra_recepciones(
 command_id TEXT PRIMARY KEY,codigo_compra TEXT NOT NULL REFERENCES compras(codigo_compra),compra_item BIGINT NOT NULL REFERENCES compra_materias_detalle(id),
 cantidad_kg NUMERIC(14,3) NOT NULL CHECK(cantidad_kg>0),payload JSONB NOT NULL,
 estado TEXT NOT NULL DEFAULT 'PENDIENTE' CHECK(estado IN ('PENDIENTE','APLICADA','REVISION')),
 intentos INT NOT NULL DEFAULT 0,ultimo_error TEXT NOT NULL DEFAULT '',
 proximo_intento TIMESTAMPTZ NOT NULL DEFAULT now(),creado TIMESTAMPTZ NOT NULL DEFAULT now(),aplicado TIMESTAMPTZ);
 CREATE INDEX IF NOT EXISTS ix_soa_recepciones_pendientes ON soa_compra_recepciones(estado,proximo_intento);
 CREATE INDEX IF NOT EXISTS ix_soa_recepciones_item ON soa_compra_recepciones(compra_item,estado)`
const soaInventoryInboxDDL = `CREATE TABLE IF NOT EXISTS soa_inventario_recepciones(
 command_id TEXT PRIMARY KEY,payload_hash TEXT NOT NULL,codigo_lote TEXT NOT NULL,creado TIMESTAMPTZ NOT NULL DEFAULT now())`

func (a *App) migrateSOAReceipts(service string) error {
	var ddl string
	switch service {
	case "compras":
		ddl = soaPurchaseOutboxDDL
	case "inventario":
		ddl = soaInventoryInboxDDL + ";" + soaGarmentConsumptionDDL
	default:
		return nil
	}
	_, err := a.db.Exec(ddl)
	return err
}

// Strings preserve decimal precision on the wire. No credentials or SQL in DTOs.
type soaReceipt struct {
	ID            string  `json:"command_id"`
	Compra        string  `json:"codigo_compra"`
	Item          int64   `json:"compra_item"`
	Hilo          string  `json:"codigo_hilo"`
	Proveedor     string  `json:"codigo_proveedor"`
	KG            string  `json:"cantidad_kg"`
	Precio        *string `json:"precio_kg"`
	Ubicacion     string  `json:"codigo_ubicacion"`
	Color         string  `json:"color"`
	LoteProveedor string  `json:"lote_proveedor"`
}
type soaReceiptAck struct {
	ID   string `json:"command_id"`
	Lote string `json:"codigo_lote"`
}

func (c soaReceipt) validate() error {
	b, err := hex.DecodeString(c.ID)
	if err != nil || len(b) != 16 || c.ID != strings.ToLower(c.ID) {
		return errors.New("command_id inválido")
	}
	for _, v := range []string{c.Compra, c.Hilo, c.Proveedor, c.Ubicacion} {
		if v == "" || len(v) > 128 {
			return errors.New("referencia inválida")
		}
	}
	if c.Item <= 0 || len(c.Color) > 100 || len(c.LoteProveedor) > 100 {
		return errors.New("datos de recepción inválidos")
	}
	kg, err := parseKg(c.KG)
	if err != nil || fmt.Sprintf("%.3f", kg) != c.KG {
		return errors.New("cantidad_kg debe tener tres decimales")
	}
	if c.Precio != nil {
		n, err := strconv.ParseFloat(*c.Precio, 64)
		if err != nil || !soaReceiptPricePattern.MatchString(*c.Precio) || math.IsNaN(n) || math.IsInf(n, 0) || n < 0 || n >= 10000000000 {
			return errors.New("precio inválido")
		}
	}
	return nil
}

func (c soaReceipt) fingerprint() string {
	b, _ := json.Marshal(c)
	h := sha256.Sum256(b)
	return hex.EncodeToString(h[:])
}

func registerSOAReceiptEndpoint(mux *http.ServeMux, app *App, service string) {
	if service != "inventario" {
		return
	}
	mux.HandleFunc("POST "+soaReceiptPath, func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("X-SOA-Caller") != "compras" {
			soaJSON(w, 403, map[string]string{"error": "command_consumer_forbidden"})
			return
		}
		var cmd soaReceipt
		r.Body = http.MaxBytesReader(w, r.Body, 16<<10)
		dec := json.NewDecoder(r.Body)
		dec.DisallowUnknownFields()
		if err := dec.Decode(&cmd); err != nil {
			soaJSON(w, 400, map[string]string{"error": "invalid_command"})
			return
		}
		var extra any
		if err := dec.Decode(&extra); err != io.EOF {
			soaJSON(w, 400, map[string]string{"error": "invalid_command"})
			return
		}
		if err := cmd.validate(); err != nil {
			soaJSON(w, 422, map[string]string{"error": "invalid_receipt"})
			return
		}
		ctx, cancel := context.WithTimeout(r.Context(), 4*time.Second)
		defer cancel()
		ack, status, err := app.applySOAInventoryReceipt(ctx, cmd)
		if err != nil {
			soaJSON(w, status, map[string]string{"error": "receipt_not_applied"})
			return
		}
		soaJSON(w, 200, ack)
	})
}

func (a *App) applySOAInventoryReceipt(ctx context.Context, cmd soaReceipt) (soaReceiptAck, int, error) {
	ack := soaReceiptAck{ID: cmd.ID, Lote: "LOT-MP-" + cmd.ID}
	if err := cmd.validate(); err != nil {
		return ack, 422, err
	}
	tx, err := a.db.DB.BeginTx(ctx, nil)
	if err != nil {
		return ack, 503, err
	}
	defer tx.Rollback()
	result, err := tx.ExecContext(ctx, `INSERT INTO soa_inventario_recepciones(command_id,payload_hash,codigo_lote) VALUES($1,$2,$3) ON CONFLICT DO NOTHING`, cmd.ID, cmd.fingerprint(), ack.Lote)
	if err != nil {
		return ack, 503, err
	}
	n, err := result.RowsAffected()
	if err != nil {
		return ack, 503, err
	}
	if n == 0 {
		var hash string
		if err = tx.QueryRowContext(ctx, `SELECT payload_hash,codigo_lote FROM soa_inventario_recepciones WHERE command_id=$1`, cmd.ID).Scan(&hash, &ack.Lote); err != nil {
			return ack, 503, err
		}
		if hash != cmd.fingerprint() {
			return ack, 409, errors.New("idempotency conflict")
		}
		return ack, 200, nil
	}
	var valid bool
	if err = tx.QueryRowContext(ctx, `SELECT EXISTS(SELECT 1 FROM ubicaciones_inventario WHERE codigo_ubicacion=$1)`, cmd.Ubicacion).Scan(&valid); err != nil {
		return ack, 503, err
	}
	if !valid {
		return ack, 422, errors.New("unknown location")
	}
	statements := []struct {
		query string
		args  []any
	}{
		{`INSERT INTO lotes(codigo_lote,tipo_lote,codigo_materia,fecha_produccion_recepcion,cantidad_inicial,unidad_codigo,estado) VALUES($1,'MATERIA_PRIMA',$2,now(),$3,'KG','DISPONIBLE')`, []any{ack.Lote, cmd.Hilo, cmd.KG}},
		{`INSERT INTO inventario_saldos_iniciales(codigo_lote,codigo_ubicacion,cantidad_inicial,unidad_codigo) VALUES($1,$2,0,'KG')`, []any{ack.Lote, cmd.Ubicacion}},
		{`INSERT INTO lote_proveedores(codigo_lote,codigo_proveedor) VALUES($1,$2)`, []any{ack.Lote, cmd.Proveedor}},
		{`INSERT INTO hilo_lote_detalle(codigo_lote,color,lote_proveedor,compra_item,precio_kg,moneda) VALUES($1,$2,$3,$4,$5,'USD')`, []any{ack.Lote, cmd.Color, cmd.LoteProveedor, cmd.Item, cmd.Precio}},
		{`INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,referencia) VALUES(now(),'RECEPCION_COMPRA','ENTRADA',$1,$2,$3,'KG',$4)`, []any{ack.Lote, cmd.Ubicacion, cmd.KG, cmd.Compra}},
	}
	for _, s := range statements {
		if _, err = tx.ExecContext(ctx, s.query, s.args...); err != nil {
			return ack, 503, err
		}
	}
	if err = tx.Commit(); err != nil {
		return ack, 503, err
	}
	return ack, 200, nil
}

func (c *soaServiceClient) sendReceipt(ctx context.Context, cmd soaReceipt) (soaReceiptAck, int, error) {
	var ack soaReceiptAck
	if c.service != "compras" {
		return ack, 403, errors.New("caller forbidden")
	}
	body, err := json.Marshal(cmd)
	if err != nil {
		return ack, 400, err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.base+soaReceiptPath, bytes.NewReader(body))
	if err != nil {
		return ack, 503, err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-SOA-Caller", c.service)
	req.Header.Set("X-SOA-Token", c.token)
	if id, _ := ctx.Value(soaRequestIDKey{}).(string); id != "" {
		req.Header.Set("X-Request-ID", id)
	}
	resp, err := c.http.Do(req)
	if err != nil {
		return ack, 503, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 {
		return ack, resp.StatusCode, errors.New("inventory did not acknowledge receipt")
	}
	if err = json.NewDecoder(io.LimitReader(resp.Body, 16<<10)).Decode(&ack); err != nil || ack.ID != cmd.ID || ack.Lote != "LOT-MP-"+cmd.ID {
		return ack, 502, errors.New("invalid inventory acknowledgment")
	}
	return ack, 200, nil
}

func (a *App) hSOACompraReceive(w http.ResponseWriter, r *http.Request) {
	dest := "/compras/" + r.PathValue("id")
	fail := func(message string) { redirectMsg(w, r, dest, message, "danger") }
	if a.soa.service != "compras" {
		http.Error(w, "Operación exclusiva de Compras", 403)
		return
	}
	if err := r.ParseForm(); err != nil {
		fail("Formulario inválido")
		return
	}
	kg, err := parseKg(r.FormValue("cantidad_kg"))
	if err != nil {
		fail(err.Error())
		return
	}
	item, err := strconv.ParseInt(r.PathValue("item"), 10, 64)
	if err != nil || item <= 0 {
		fail("Línea inválida")
		return
	}
	cmd := soaReceipt{ID: r.FormValue("recepcion_token"), Compra: r.PathValue("id"), Item: item, KG: fmt.Sprintf("%.3f", kg), Ubicacion: strings.TrimSpace(r.FormValue("codigo_ubicacion")), Color: strings.TrimSpace(r.FormValue("color")), LoteProveedor: strings.TrimSpace(r.FormValue("lote_proveedor"))}
	if cmd.Ubicacion == "" {
		cmd.Ubicacion = "MP-PRINCIPAL"
	}
	if err = a.enqueueSOAReceipt(r.Context(), &cmd); err != nil {
		fail("No se pudo registrar la recepción: " + err.Error())
		return
	}
	// Queued durably before HTTP. A lost reply can safely be retried with the same ID.
	if err = a.deliverSOAReceipt(r.Context(), cmd.ID); err != nil {
		log.Printf("soa receipt=%s delivery_pending", cmd.ID)
	}
	var state string
	if err = a.db.QueryRow(`SELECT estado FROM soa_compra_recepciones WHERE command_id=?`, cmd.ID).Scan(&state); err != nil {
		fail("Recepción enviada; revisa su estado antes de volver a intentarlo.")
		return
	}
	if state == "APLICADA" {
		redirectMsg(w, r, dest, "Recepción confirmada por Inventario; no se duplicará si repites la solicitud.", "success")
		return
	}
	redirectMsg(w, r, dest, "Recepción registrada y pendiente de confirmación de Inventario. No vuelvas a registrar esos kg; consulta el estado de sincronización.", "warning")
}

func (a *App) enqueueSOAReceipt(ctx context.Context, cmd *soaReceipt) error {
	tx, err := a.db.DB.BeginTx(ctx, nil)
	if err != nil {
		return errors.New("no se pudo iniciar el registro")
	}
	defer tx.Rollback()
	var state, currency string
	if err = tx.QueryRowContext(ctx, `SELECT codigo_proveedor,estado,COALESCE(moneda_codigo,'') FROM compras WHERE codigo_compra=$1 FOR UPDATE`, cmd.Compra).Scan(&cmd.Proveedor, &state, &currency); err != nil {
		return errors.New("compra no encontrada")
	}
	var ordered, received, pending float64
	var price sql.NullString
	if err = tx.QueryRowContext(ctx, `SELECT codigo_hilo,cantidad_kg,recibido_kg,precio_kg::text FROM compra_materias_detalle WHERE id=$1 AND codigo_compra=$2 FOR UPDATE`, cmd.Item, cmd.Compra).Scan(&cmd.Hilo, &ordered, &received, &price); err != nil {
		return errors.New("línea no encontrada")
	}
	if price.Valid {
		cmd.Precio = &price.String
	}
	if err = cmd.validate(); err != nil {
		return err
	}
	var previous []byte
	err = tx.QueryRowContext(ctx, `SELECT payload FROM soa_compra_recepciones WHERE command_id=$1`, cmd.ID).Scan(&previous)
	if err == nil {
		var old soaReceipt
		if json.Unmarshal(previous, &old) != nil || old.fingerprint() != cmd.fingerprint() {
			return errors.New("el identificador ya se utilizó con otros datos")
		}
		return nil
	}
	if !errors.Is(err, sql.ErrNoRows) {
		return errors.New("no se pudo comprobar la recepción")
	}
	if state == "CANCELADA" || state == "CERRADA" || state == "CONCILIADA" || currency != "USD" {
		return errors.New("compra no habilitada para recepción en USD")
	}
	if err = tx.QueryRowContext(ctx, `SELECT COALESCE(SUM(cantidad_kg),0) FROM soa_compra_recepciones WHERE compra_item=$1 AND estado IN ('PENDIENTE','REVISION')`, cmd.Item).Scan(&pending); err != nil {
		return errors.New("no se pudieron comprobar recepciones pendientes")
	}
	kg, _ := strconv.ParseFloat(cmd.KG, 64)
	if kg > ordered-received-pending+.000001 {
		return errors.New("la cantidad supera el saldo libre, incluidas las recepciones pendientes")
	}
	body, _ := json.Marshal(cmd)
	if _, err = tx.ExecContext(ctx, `INSERT INTO soa_compra_recepciones(command_id,codigo_compra,compra_item,cantidad_kg,payload) VALUES($1,$2,$3,$4,$5)`, cmd.ID, cmd.Compra, cmd.Item, cmd.KG, string(body)); err != nil {
		return errors.New("no se pudo guardar la solicitud; recarga su estado")
	}
	if err = tx.Commit(); err != nil {
		return errors.New("no se pudo confirmar la solicitud; recarga su estado")
	}
	return nil
}

func (a *App) deliverSOAReceipt(ctx context.Context, id string) error {
	ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
	defer cancel()
	tx, err := a.db.DB.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var body []byte
	var attempts int
	query := `SELECT payload,intentos FROM soa_compra_recepciones WHERE estado='PENDIENTE' AND proximo_intento<=now()`
	args := []any{}
	if id != "" {
		query += ` AND command_id=$1`
		args = append(args, id)
	}
	query += ` ORDER BY creado,command_id LIMIT 1 FOR UPDATE SKIP LOCKED`
	if err = tx.QueryRowContext(ctx, query, args...).Scan(&body, &attempts); errors.Is(err, sql.ErrNoRows) {
		return nil
	} else if err != nil {
		return err
	}
	var cmd soaReceipt
	if err = json.Unmarshal(body, &cmd); err != nil {
		return err
	}
	ack, status, deliveryErr := a.soa.sendReceipt(ctx, cmd)
	if deliveryErr != nil {
		state := "PENDIENTE"
		if status == 409 || status == 422 || status == 400 || status == 401 || status == 403 || attempts >= 19 {
			state = "REVISION"
		}
		delay := min(300, 5*(1<<min(attempts, 6)))
		_, err = tx.ExecContext(ctx, `UPDATE soa_compra_recepciones SET intentos=intentos+1,estado=$1,ultimo_error=$2,proximo_intento=now()+$3*interval '1 second' WHERE command_id=$4`, state, fmt.Sprintf("Inventario HTTP %d", status), delay, cmd.ID)
		if err != nil {
			return err
		}
		return tx.Commit()
	}
	result, err := tx.ExecContext(ctx, `UPDATE compra_materias_detalle SET recibido_kg=recibido_kg+$1 WHERE id=$2 AND codigo_compra=$3 AND recibido_kg+$1<=cantidad_kg`, cmd.KG, cmd.Item, cmd.Compra)
	if err != nil {
		return err
	}
	n, err := result.RowsAffected()
	if err != nil {
		return err
	}
	if n != 1 {
		return errors.New("purchase line cannot confirm receipt; inventory acknowledgment retained by idempotency")
	}
	if _, err = tx.ExecContext(ctx, `INSERT INTO abastecimientos(fecha,codigo_proveedor,lote_origen,cantidad,unidad_codigo,codigo_compra,estado) VALUES(current_date,$1,$2,$3,'KG',$4,'RECIBIDO')`, cmd.Proveedor, ack.Lote, cmd.KG, cmd.Compra); err != nil {
		return err
	}
	if _, err = tx.ExecContext(ctx, `UPDATE compras SET estado=CASE WHEN EXISTS(SELECT 1 FROM compra_materias_detalle WHERE codigo_compra=$1 AND recibido_kg<cantidad_kg) THEN 'EN_ABASTECIMIENTO' ELSE 'RECIBIDA' END WHERE codigo_compra=$1`, cmd.Compra); err != nil {
		return err
	}
	if _, err = tx.ExecContext(ctx, `UPDATE soa_compra_recepciones SET estado='APLICADA',intentos=intentos+1,aplicado=now(),ultimo_error='' WHERE command_id=$1`, cmd.ID); err != nil {
		return err
	}
	return tx.Commit()
}

func (a *App) runSOAReceiptWorker() {
	ticker := time.NewTicker(5 * time.Second)
	defer ticker.Stop()
	for range ticker.C {
		if err := a.deliverSOAReceipt(context.Background(), ""); err != nil {
			log.Print("soa receipt_worker delivery_not_confirmed")
		}
	}
}

func (a *App) purchaseReceiptStatus(code string) ([]map[string]any, error) {
	return qAll(a.db, `SELECT command_id,compra_item,cantidad_kg,estado,intentos,ultimo_error,creado,aplicado FROM soa_compra_recepciones WHERE codigo_compra=? ORDER BY creado DESC,command_id LIMIT 100`, code)
}
