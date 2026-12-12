package main

import (
	"fmt"
	"net/http"
)

// productStockDDL mantiene separado el stock comercial de prendas terminadas
// de los lotes y movimientos usados para trazabilidad y diseño.
const productStockDDL = `
CREATE TABLE IF NOT EXISTS stock_productos (
    codigo_producto TEXT PRIMARY KEY REFERENCES productos(codigo_producto),
    unidades_disponibles NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (unidades_disponibles >= 0),
    unidades_reservadas NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (unidades_reservadas >= 0),
    actualizado_el TIMESTAMP NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS stock_producto_movimientos (
    id BIGSERIAL PRIMARY KEY,
    codigo_pedido TEXT NOT NULL,
    item INTEGER NOT NULL,
    codigo_producto TEXT NOT NULL REFERENCES productos(codigo_producto),
    tipo TEXT NOT NULL CHECK (tipo IN ('RESERVA','LIBERACION','DESPACHO')),
    cantidad NUMERIC(12,2) NOT NULL CHECK (cantidad > 0),
    creado_el TIMESTAMP NOT NULL DEFAULT now(),
    UNIQUE(codigo_pedido,item,tipo)
);`

func (a *App) migrateProductStock() error {
	if _, err := a.db.Exec(productStockDDL); err != nil {
		return err
	}
	_, err := a.db.Exec(`INSERT INTO stock_productos(codigo_producto, unidades_disponibles)
		SELECT p.codigo_producto, 0 FROM productos p
		ON CONFLICT(codigo_producto) DO NOTHING`)
	return err
}

// adjustWebOrderProductStock reserva, libera o descuenta unidades terminadas.
// Es idempotente por pedido e ítem, por lo que repetir una transición no duplica
// movimientos ni descuenta dos veces el mismo producto.
func adjustWebOrderProductStock(tx *RebindTx, order, action string) error {
	rows, err := tx.Query(`SELECT item,codigo_producto,cantidad FROM pedido_detalle WHERE codigo_pedido=? ORDER BY item`, order)
	if err != nil {
		return err
	}
	type orderLine struct {
		item    int
		product string
		qty     float64
	}
	var lines []orderLine
	for rows.Next() {
		var line orderLine
		if err := rows.Scan(&line.item, &line.product, &line.qty); err != nil {
			rows.Close()
			return err
		}
		lines = append(lines, line)
	}
	// La transacción de PostgreSQL usa una sola conexión. Libérala antes de escribir.
	rows.Close()
	if err := rows.Err(); err != nil {
		return err
	}
	for _, line := range lines {
		item, product, qty := line.item, line.product, line.qty
		if qty <= 0 {
			continue
		}
		movementQty := qty
		if _, err := tx.Exec(`INSERT INTO stock_productos(codigo_producto,unidades_disponibles) VALUES (?,0) ON CONFLICT(codigo_producto) DO NOTHING`, product); err != nil {
			return err
		}
		var exists int
		movement := map[string]string{"reserve": "RESERVA", "release": "LIBERACION", "dispatch": "DESPACHO"}[action]
		if movement == "" {
			return fmt.Errorf("acción de stock inválida: %s", action)
		}
		if err := tx.QueryRow(`SELECT COUNT(*) FROM stock_producto_movimientos WHERE codigo_pedido=? AND item=? AND tipo=?`, order, item, movement).Scan(&exists); err != nil {
			return err
		}
		if exists > 0 {
			continue
		}
		var available, reserved float64
		if err := tx.QueryRow(`SELECT unidades_disponibles,unidades_reservadas FROM stock_productos WHERE codigo_producto=? FOR UPDATE`, product).Scan(&available, &reserved); err != nil {
			return err
		}
		switch action {
		case "reserve":
			if available < qty {
				return fmt.Errorf("stock insuficiente para %s: disponibles %.0f, solicitadas %.0f", product, available, qty)
			}
			if _, err = tx.Exec(`UPDATE stock_productos SET unidades_disponibles=unidades_disponibles-?,unidades_reservadas=unidades_reservadas+?,actualizado_el=now() WHERE codigo_producto=?`, qty, qty, product); err != nil {
				return err
			}
		case "release":
			releaseQty := qty
			if reserved < releaseQty {
				releaseQty = reserved
			}
			if releaseQty > 0 {
				if _, err = tx.Exec(`UPDATE stock_productos SET unidades_disponibles=unidades_disponibles+?,unidades_reservadas=unidades_reservadas-?,actualizado_el=now() WHERE codigo_producto=?`, releaseQty, releaseQty, product); err != nil {
					return err
				}
			}
		case "dispatch":
			if reserved >= qty {
				if _, err = tx.Exec(`UPDATE stock_productos SET unidades_reservadas=unidades_reservadas-?,actualizado_el=now() WHERE codigo_producto=?`, qty, product); err != nil {
					return err
				}
			} else {
				if available+reserved < qty {
					return fmt.Errorf("stock insuficiente para despachar %s", product)
				}
				remaining := qty - reserved
				if _, err = tx.Exec(`UPDATE stock_productos SET unidades_disponibles=unidades_disponibles-?,unidades_reservadas=0,actualizado_el=now() WHERE codigo_producto=?`, remaining, product); err != nil {
					return err
				}
			}
		}
		if _, err = tx.Exec(`INSERT INTO stock_producto_movimientos(codigo_pedido,item,codigo_producto,tipo,cantidad) VALUES (?,?,?,?,?)`, order, item, product, movement, movementQty); err != nil {
			return err
		}
	}
	return nil
}

func (a *App) hStockProductos(w http.ResponseWriter, r *http.Request) {
	rows, err := qAll(a.db, `SELECT p.codigo_producto,p.nombre_comercial,
		COALESCE(fp.nombre,'') AS categoria,p.estado,
		COALESCE(s.unidades_disponibles,0) AS unidades_disponibles,
		COALESCE(s.unidades_reservadas,0) AS unidades_reservadas,
		COALESCE(ws.imagen,'') AS imagen_url
		FROM productos p
		LEFT JOIN familias_producto fp ON fp.codigo=p.familia_codigo
		LEFT JOIN stock_productos s ON s.codigo_producto=p.codigo_producto
		LEFT JOIN web_catalogo_snapshot ws ON ws.codigo_producto=p.codigo_producto
		WHERE p.estado <> 'DESCONTINUADO'
		ORDER BY p.nombre_comercial`)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	data := map[string]any{"Active": "/stock-productos", "Nav": nav("/stock-productos"), "Rows": rows}
	a.render(w, r, "stock_productos", data)
}
