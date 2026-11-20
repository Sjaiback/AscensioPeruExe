package store

import (
	"context"
	"fmt"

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
		line1 := address.Street + " " + address.Number
		if address.Apartment != "" {
			line1 += ", " + address.Apartment
		}
		location := address.District + ", " + address.City + ", " + address.Region
		if _, err := tx.Exec(ctx, `INSERT INTO cliente_direcciones(codigo_cliente,tipo_direccion,direccion,ciudad,pais_codigo,es_vigente,web_origen,web_etiqueta,web_linea1,web_ubicacion,web_referencia,web_predeterminada)
		 VALUES($1,'ENTREGA',$2,$3,$4,1,$5,$6,$7,$8,$9,$10)
		 ON CONFLICT(codigo_cliente,web_origen) WHERE web_origen IS NOT NULL
		 DO UPDATE SET direccion=EXCLUDED.direccion,ciudad=EXCLUDED.ciudad,pais_codigo=EXCLUDED.pais_codigo,es_vigente=1,
		 web_etiqueta=EXCLUDED.web_etiqueta,web_linea1=EXCLUDED.web_linea1,web_ubicacion=EXCLUDED.web_ubicacion,web_referencia=EXCLUDED.web_referencia,web_predeterminada=EXCLUDED.web_predeterminada`, code, street, city, country, fmt.Sprintf("direccion:%d", address.ID), address.Label, line1, location, address.Reference, address.IsDefault); err != nil {
			return err
		}
	}
	return nil
}
