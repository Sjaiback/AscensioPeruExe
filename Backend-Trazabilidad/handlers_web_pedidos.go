package main

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"net/http"
	"strings"
)

func garmentConsumptionID(order string, item int) string {
	h := sha256.Sum256([]byte(fmt.Sprintf("garment-consumption:%s:%d", order, item)))
	return hex.EncodeToString(h[:])
}

func (a *App) consumeWebOrderGarment(ctx context.Context, order string, item int, product string, quantity float64) error {
	cmd := soaGarmentConsumption{ID: garmentConsumptionID(order, item), Order: order, Item: item, Product: product, Quantity: quantity}
	if a.soa == nil {
		_, status, err := a.applySOAGarmentConsumption(ctx, cmd)
		if err != nil {
			return fmt.Errorf("inventario (%d): %w", status, err)
		}
		return nil
	}
	_, err := a.soa.consumeGarment(ctx, map[string]any{"command_id": cmd.ID, "codigo_pedido": cmd.Order, "item": cmd.Item, "codigo_producto": cmd.Product, "cantidad": cmd.Quantity})
	return err
}

func (a *App) isWebPedido(id string) bool {
	var n int
	err := a.db.QueryRow(`SELECT count(*) FROM web_pedidos WHERE codigo_pedido=?`, id).Scan(&n)
	return err == nil && n > 0
}

func (a *App) hWebPedidoEstado(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if err := r.ParseForm(); err != nil {
		http.Error(w, "Formulario inválido", 400)
		return
	}
	state := r.PostForm.Get("estado")
	tracking := strings.TrimSpace(r.PostForm.Get("seguimiento"))
	if len(tracking) > 120 {
		http.Error(w, "El seguimiento admite hasta 120 caracteres", 422)
		return
	}
	allowed := map[string]bool{"COTIZADO": true, "CONFIRMADO": true, "EN_PRODUCCION": true, "PREPARACION": true, "DESPACHADO": true, "ENTREGADO": true, "CANCELADO": true}
	if !allowed[state] {
		http.Error(w, "Estado inválido", 422)
		return
	}
	tx, err := a.db.Begin()
	if err != nil {
		http.Error(w, "No se pudo abrir el pedido", 500)
		return
	}
	defer tx.Rollback()
	var current, web string
	if err = tx.QueryRow(`SELECT p.estado,w.estado_web FROM pedidos p JOIN web_pedidos w USING(codigo_pedido) WHERE codigo_pedido=? FOR UPDATE OF p,w`, id).Scan(&current, &web); err != nil {
		http.NotFound(w, r)
		return
	}
	if current == "ENTREGADO" || current == "CANCELADO" || web == "entregado" || web == "cancelado" {
		redirectMsg(w, r, "/pedidos/"+id, "El pedido ya está finalizado; no se puede reabrir.", "warning")
		return
	}
	if web == "pendiente_pago" && state != "COTIZADO" && state != "CONFIRMADO" && state != "CANCELADO" {
		redirectMsg(w, r, "/pedidos/"+id, "Registra y aplica el pago antes de preparar o despachar el pedido.", "warning")
		return
	}
	ranks := map[string]int{"COTIZADO": 0, "CONFIRMADO": 1, "EN_PRODUCCION": 2, "PREPARACION": 3, "DESPACHADO": 4, "ENTREGADO": 5}
	if state != "CANCELADO" && ranks[state] < ranks[current] {
		redirectMsg(w, r, "/pedidos/"+id, "No se puede retroceder el seguimiento del pedido.", "warning")
		return
	}
	// El stock comercial se reserva al confirmar, se libera al cancelar y se
	// descuenta definitivamente al despachar. La trazabilidad de lotes/hilos
	// sigue su propio flujo y no se mezcla con estas unidades terminadas.
	if state == "CANCELADO" {
		if ranks[current] >= ranks["CONFIRMADO"] {
			if err = adjustWebOrderProductStock(tx, id, "release"); err != nil {
				redirectMsg(w, r, "/pedidos/"+id, "No se pudo liberar el stock reservado: "+err.Error(), "danger")
				return
			}
		}
	} else {
		if ranks[state] >= ranks["CONFIRMADO"] && ranks[current] < ranks["CONFIRMADO"] {
			if err = adjustWebOrderProductStock(tx, id, "reserve"); err != nil {
				redirectMsg(w, r, "/pedidos/"+id, "No se pudo reservar el stock del producto: "+err.Error(), "danger")
				return
			}
		}
		if ranks[state] >= ranks["DESPACHADO"] && ranks[current] < ranks["DESPACHADO"] {
			if err = adjustWebOrderProductStock(tx, id, "dispatch"); err != nil {
				redirectMsg(w, r, "/pedidos/"+id, "No se pudo descontar el stock al despachar: "+err.Error(), "danger")
				return
			}
		}
	}
	// The yarn recipe is consumed exactly once when a paid web order enters
	// production. The inventory command is idempotent, so a lost response can
	// be retried without duplicating movements.
	if state != "CANCELADO" && ranks[state] >= ranks["EN_PRODUCCION"] && ranks[current] < ranks["EN_PRODUCCION"] {
		rows, qerr := tx.Query(`SELECT item,codigo_producto,cantidad FROM pedido_detalle WHERE codigo_pedido=? ORDER BY item`, id)
		if qerr != nil {
			redirectMsg(w, r, "/pedidos/"+id, "No se pudo leer el detalle para consumir inventario.", "danger")
			return
		}
		for rows.Next() {
			var item int
			var product string
			var quantity float64
			if qerr = rows.Scan(&item, &product, &quantity); qerr != nil {
				break
			}
			if qerr = a.consumeWebOrderGarment(r.Context(), id, item, product, quantity); qerr != nil {
				break
			}
		}
		rows.Close()
		if qerr != nil {
			redirectMsg(w, r, "/pedidos/"+id, "No se pudo descontar el hilo requerido. Recibe stock o revisa la receta antes de pasar el pedido a producción.", "danger")
			return
		}
	}
	if _, err = tx.Exec(`UPDATE web_pedidos SET seguimiento_solicitado=? WHERE codigo_pedido=?`, tracking, id); err != nil {
		http.Error(w, "No se pudo guardar el seguimiento", 500)
		return
	}
	if _, err = tx.Exec(`UPDATE pedidos SET estado=? WHERE codigo_pedido=?`, state, id); err != nil {
		http.Error(w, "No se pudo guardar el estado", 500)
		return
	}
	if err = tx.Commit(); err != nil {
		http.Error(w, "No se pudo guardar el estado", 500)
		return
	}
	redirectMsg(w, r, "/pedidos/"+id, "Estado guardado. La tienda se actualizará automáticamente en unos segundos.", "success")
}
