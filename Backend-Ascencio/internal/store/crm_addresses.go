package store

import (
	"context"
	"fmt"
	"strings"

	"github.com/jackc/pgx/v5"
)

// Only rows carrying a web origin are maintained by the bridge. Manual ERP
// addresses and historical delivery snapshots remain independent.
func syncCRMAddressBook(ctx context.Context, tx pgx.Tx, code string, country any, addresses []DeliveryAddress) error {
	if _, err := tx.Exec(ctx, `UPDATE cliente_direcciones SET es_vigente=0 WHERE codigo_cliente=$1 AND web_origen LIKE 'direccion:%'`, code); err != nil {
		return err
	}
	for _, address := range addresses {
		street := address.FullAddress()
		if address.Reference != "" {
			street += " · Referencia: " + address.Reference
		}
		city := address.City
		if address.Region != "" && address.Region != city {
			city += ", " + address.Region
		}
		if _, err := tx.Exec(ctx, `INSERT INTO cliente_direcciones(codigo_cliente,tipo_direccion,direccion,ciudad,pais_codigo,es_vigente,web_origen)
		 VALUES($1,'ENTREGA',$2,$3,$4,1,$5)
		 ON CONFLICT(codigo_cliente,web_origen) WHERE web_origen IS NOT NULL
		 DO UPDATE SET direccion=EXCLUDED.direccion,ciudad=EXCLUDED.ciudad,pais_codigo=EXCLUDED.pais_codigo,es_vigente=1`, code, street, city, country, fmt.Sprintf("direccion:%d", address.ID)); err != nil {
			return err
		}
	}
	return nil
}

// Guest checkout and previously completed orders may have an address snapshot
// without an entry in the account's address book. Preserve that delivery too.
func syncCRMOrderAddress(ctx context.Context, tx pgx.Tx, code string, order webOrder) error {
	var country any
	if strings.TrimSpace(order.country) != "" {
		if _, err := tx.Exec(ctx, `INSERT INTO paises(codigo_iso2,nombre) VALUES($1,$1) ON CONFLICT DO NOTHING`, order.country); err != nil {
			return err
		}
		country = order.country
	}
	_, err := tx.Exec(ctx, `INSERT INTO cliente_direcciones(codigo_cliente,tipo_direccion,direccion,ciudad,pais_codigo,es_vigente,web_origen)
	 SELECT $1,'ENTREGA',$2,$3,$4,1,$5
	 WHERE NOT EXISTS(SELECT 1 FROM cliente_direcciones WHERE codigo_cliente=$1 AND es_vigente=1 AND split_part(direccion,' · Referencia: ',1)=$2)
	 ON CONFLICT(codigo_cliente,web_origen) WHERE web_origen IS NOT NULL DO NOTHING`, code, order.address, order.city, country, fmt.Sprintf("pedido:%d", order.id))
	return err
}
