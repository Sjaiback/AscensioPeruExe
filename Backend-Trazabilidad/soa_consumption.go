package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math"
	"net/http"
	"strings"
	"time"
)

const soaGarmentConsumptionPath = "/api/soa/v1/inventario/commands/consumos-prenda"

const soaGarmentConsumptionDDL = `CREATE TABLE IF NOT EXISTS soa_inventario_consumos_prenda(
 command_id TEXT PRIMARY KEY,codigo_pedido TEXT NOT NULL,item INTEGER NOT NULL,codigo_producto TEXT NOT NULL,
 cantidad NUMERIC(12,3) NOT NULL CHECK(cantidad>0),gramos_consumidos NUMERIC(14,3) NOT NULL CHECK(gramos_consumidos>0),
 creado TIMESTAMPTZ NOT NULL DEFAULT now(),UNIQUE(codigo_pedido,item))`

type soaGarmentConsumption struct {
	ID       string  `json:"command_id"`
	Order    string  `json:"codigo_pedido"`
	Item     int     `json:"item"`
	Product  string  `json:"codigo_producto"`
	Quantity float64 `json:"cantidad"`
}

func (c soaGarmentConsumption) validate() error {
	if len(c.ID) != 32 || c.ID != strings.ToLower(c.ID) {
		return errors.New("command_id inválido")
	}
	if c.Order == "" || len(c.Order) > 64 || c.Product == "" || len(c.Product) > 128 || c.Item <= 0 {
		return errors.New("referencia inválida")
	}
	if math.IsNaN(c.Quantity) || math.IsInf(c.Quantity, 0) || c.Quantity <= 0 || c.Quantity > 100000 || math.Abs(c.Quantity-math.Round(c.Quantity)) > .00001 {
		return errors.New("cantidad inválida")
	}
	return nil
}

func registerSOAGarmentConsumptionEndpoint(mux *http.ServeMux, app *App, service string) {
	if service != "inventario" {
		return
	}
	mux.HandleFunc("POST "+soaGarmentConsumptionPath, func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("X-SOA-Caller") != "pedidos" {
			soaJSON(w, 403, map[string]string{"error": "command_consumer_forbidden"})
			return
		}
		r.Body = http.MaxBytesReader(w, r.Body, 16<<10)
		dec := json.NewDecoder(r.Body)
		dec.DisallowUnknownFields()
		var cmd soaGarmentConsumption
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
			soaJSON(w, 422, map[string]string{"error": "invalid_consumption"})
			return
		}
		ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
		defer cancel()
		grams, status, err := app.applySOAGarmentConsumption(ctx, cmd)
		if err != nil {
			soaJSON(w, status, map[string]string{"error": "consumption_not_applied"})
			return
		}
		soaJSON(w, 200, map[string]any{"command_id": cmd.ID, "grams_consumed": grams, "status": "APLICADA"})
	})
}

func (a *App) applySOAGarmentConsumption(ctx context.Context, cmd soaGarmentConsumption) (float64, int, error) {
	if err := cmd.validate(); err != nil {
		return 0, 422, err
	}
	tx, err := a.db.DB.BeginTx(ctx, nil)
	if err != nil {
		return 0, 503, err
	}
	defer tx.Rollback()
	var existing float64
	if err = tx.QueryRowContext(ctx, `SELECT gramos_consumidos FROM soa_inventario_consumos_prenda WHERE command_id=$1`, cmd.ID).Scan(&existing); err == nil {
		return existing, 200, nil
	}
	if !errors.Is(err, sql.ErrNoRows) {
		return 0, 503, err
	}
	var productExists bool
	if err = tx.QueryRowContext(ctx, `SELECT EXISTS(SELECT 1 FROM productos WHERE codigo_producto=$1)`, cmd.Product).Scan(&productExists); err != nil {
		return 0, 503, err
	}
	if !productExists {
		return 0, 422, errors.New("producto inexistente")
	}
	rows, err := tx.QueryContext(ctx, `SELECT codigo_materia,COALESCE(gramos_por_prenda,0),COALESCE(merma_gramos,0) FROM producto_composicion WHERE codigo_producto=$1 ORDER BY codigo_materia`, cmd.Product)
	if err != nil {
		return 0, 503, err
	}
	requirements := map[string]float64{}
	for rows.Next() {
		var yarn string
		var grams, waste float64
		if err = rows.Scan(&yarn, &grams, &waste); err != nil {
			rows.Close()
			return 0, 503, err
		}
		if grams < 0 || waste < 0 {
			rows.Close()
			return 0, 422, errors.New("receta inválida")
		}
		requirements[yarn] += (grams + waste) * cmd.Quantity
	}
	if err = rows.Err(); err != nil {
		rows.Close()
		return 0, 503, err
	}
	rows.Close()
	if len(requirements) == 0 {
		return 0, 422, errors.New("el producto no tiene receta de hilos")
	}
	totalGrams := 0.0
	for yarn, grams := range requirements {
		if grams <= 0 {
			return 0, 422, errors.New("la receta no tiene gramaje por hilo")
		}
		needKG := grams / 1000
		if _, e := tx.ExecContext(ctx, `SELECT pg_advisory_xact_lock(hashtext($1))`, yarn); e != nil {
			return 0, 503, e
		}
		lotRows, e := tx.QueryContext(ctx, `SELECT e.codigo_lote,e.codigo_ubicacion,e.stock_actual FROM vw_existencias e JOIN lotes l ON l.codigo_lote=e.codigo_lote WHERE l.codigo_materia=$1 AND l.tipo_lote='MATERIA_PRIMA' AND l.unidad_codigo='KG' AND l.estado='DISPONIBLE' AND e.unidad='KG' AND e.stock_actual>0 ORDER BY l.fecha_produccion_recepcion,e.codigo_lote,e.codigo_ubicacion`, yarn)
		if e != nil {
			return 0, 503, e
		}
		type lot struct {
			code, location string
			stock          float64
		}
		lots := []lot{}
		available := 0.0
		for lotRows.Next() {
			var l lot
			if e = lotRows.Scan(&l.code, &l.location, &l.stock); e != nil {
				lotRows.Close()
				return 0, 503, e
			}
			lots = append(lots, l)
			available += l.stock
		}
		lotRows.Close()
		if available+0.000001 < needKG {
			return 0, 409, fmt.Errorf("stock insuficiente para %s", yarn)
		}
		left := needKG
		for _, l := range lots {
			if left <= .0000005 {
				break
			}
			take := math.Min(left, l.stock)
			if _, e = tx.ExecContext(ctx, `INSERT INTO movimientos_inventario(fecha_hora,tipo_movimiento,sentido,codigo_lote,codigo_ubicacion,cantidad,unidad_codigo,referencia) VALUES(now(),'CONSUMO_PRENDA','SALIDA',$1,$2,$3,'KG',$4)`, l.code, l.location, take, cmd.Order); e != nil {
				return 0, 503, e
			}
			left -= take
		}
		totalGrams += grams
	}
	if _, err = tx.ExecContext(ctx, `INSERT INTO soa_inventario_consumos_prenda(command_id,codigo_pedido,item,codigo_producto,cantidad,gramos_consumidos) VALUES($1,$2,$3,$4,$5,$6)`, cmd.ID, cmd.Order, cmd.Item, cmd.Product, cmd.Quantity, totalGrams); err != nil {
		return 0, 503, err
	}
	if err = tx.Commit(); err != nil {
		return 0, 503, err
	}
	return totalGrams, 200, nil
}
