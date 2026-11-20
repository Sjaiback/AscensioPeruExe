package store

import (
	"context"
)

// The ERP owns sellable units. Checkout first deducts in commerce and queues
// its reservation for the ERP. Lock commerce products before checking that
// queue: pending imports allow reductions only, never increases that restore
// sold units. This serializes reconciliation against concurrent checkout.
func (s *Store) reconcileCommercialStock(ctx context.Context) error {
	tx, err := s.Pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	rows, err := tx.Query(ctx, `SELECT id,stock FROM products ORDER BY slug FOR UPDATE`)
	if err != nil {
		return err
	}
	current := map[int64]int{}
	for rows.Next() {
		var id int64
		var stock int
		if err = rows.Scan(&id, &stock); err != nil {
			rows.Close()
			return err
		}
		current[id] = stock
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	var pending bool
	if err = tx.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM crm_order_outbox)`).Scan(&pending); err != nil {
		return err
	}
	source, err := s.CRM.Query(ctx, `SELECT w.web_product_id,floor(s.unidades_disponibles)::int
	 FROM stock_productos s JOIN web_catalogo_snapshot w USING(codigo_producto) ORDER BY w.web_product_id`)
	if err != nil {
		return err
	}
	defer source.Close()
	type balance struct {
		id        int64
		available int
	}
	var balances []balance
	for source.Next() {
		var id int64
		var available int
		if err = source.Scan(&id, &available); err != nil {
			return err
		}
		stock, exists := current[id]
		if !exists {
			continue
		}
		if pending && stock < available {
			available = stock
		}
		_, e := tx.Exec(ctx, `UPDATE products SET stock=$1 WHERE id=$2 AND stock IS DISTINCT FROM $1`, available, id)
		if e != nil {
			return e
		}
		balances = append(balances, balance{id, available})
	}
	if err = source.Err(); err != nil {
		return err
	}
	source.Close()
	if err = tx.Commit(ctx); err != nil {
		return err
	}
	for _, b := range balances {
		if _, err = s.CRM.Exec(ctx, `UPDATE web_catalogo_snapshot SET stock_disponible=$1,sincronizado_el=now()
		 WHERE web_product_id=$2 AND stock_disponible IS DISTINCT FROM $1`, b.available, b.id); err != nil {
			return err
		}
	}
	return nil
}
