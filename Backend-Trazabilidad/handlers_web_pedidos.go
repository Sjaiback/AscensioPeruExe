package main

import (
	"net/http"
	"strings"
)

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
