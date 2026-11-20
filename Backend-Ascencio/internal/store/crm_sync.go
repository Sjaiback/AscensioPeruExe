package store

import (
	"context"
	"fmt"
	"log"
	"strings"
	"time"
)

func (c *Customer) ProfileComplete() bool {
	return strings.TrimSpace(c.FirstName) != "" && strings.TrimSpace(c.LastName) != "" && c.DocumentType != "" && c.DocumentNumber != "" && c.Country != ""
}

func (s *Store) CompleteCustomerProfile(ctx context.Context, c Customer) error {
	_, err := s.Pool.Exec(ctx, `UPDATE customers SET first_name=$1,last_name=$2,name=$1||' '||$2,document_type=$3,document_number=$4,phone=$5,country=$6,city=$7,address=$8 WHERE id=$9`, c.FirstName, c.LastName, c.DocumentType, c.DocumentNumber, c.Phone, c.Country, c.City, c.Address, c.ID)
	return err
}

// A durable outbox survives ERP downtime; the stable WEB-ID prevents duplicates.
func (s *Store) RunCRMSync(ctx context.Context) {
	ticker := time.NewTicker(5 * time.Second)
	defer ticker.Stop()
	for {
		syncCtx, cancel := context.WithTimeout(ctx, 20*time.Second)
		if err := s.FlushCRMSync(syncCtx); err != nil {
			log.Print("CRM: sincronización pendiente; se reintentará")
		}
		if err := s.SyncCommerce(syncCtx); err != nil {
			log.Printf("CRM: puente comercial pendiente (%v)", err)
		}
		cancel()
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
		}
	}
}

func (s *Store) FlushCRMSync(ctx context.Context) error {
	if s.CRM == nil {
		return nil
	}
	rows, err := s.Pool.Query(ctx, `SELECT customer_id,version FROM crm_customer_outbox ORDER BY updated_at LIMIT 50`)
	if err != nil {
		return err
	}
	type item struct{ id, version int64 }
	var items []item
	for rows.Next() {
		var i item
		if err = rows.Scan(&i.id, &i.version); err != nil {
			rows.Close()
			return err
		}
		items = append(items, i)
	}
	rows.Close()
	if err = rows.Err(); err != nil {
		return err
	}
	for _, i := range items {
		customer, err := s.FindCustomerByID(ctx, i.id)
		if err != nil {
			return err
		}
		if err = s.syncCRMCustomer(ctx, customer); err != nil {
			s.Pool.Exec(ctx, `UPDATE crm_customer_outbox SET attempts=attempts+1,updated_at=now() WHERE customer_id=$1`, i.id)
			return err
		}
		if _, err = s.Pool.Exec(ctx, `DELETE FROM crm_customer_outbox WHERE customer_id=$1 AND version=$2`, i.id, i.version); err != nil {
			return err
		}
	}
	return nil
}

func (s *Store) syncCRMCustomer(ctx context.Context, c *Customer) error {
	addresses, err := s.CustomerAddresses(ctx, c.ID)
	if err != nil {
		return err
	}
	tx, err := s.CRM.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	code := fmt.Sprintf("WEB-%d", c.ID)
	first := c.FirstName
	if first == "" {
		first = c.Name
	}
	if strings.TrimSpace(first) == "" {
		first = "Cliente web"
	}
	status := "PROSPECTO"
	if c.ProfileComplete() {
		status = "ACTIVO"
	}
	var country any
	if c.Country != "" {
		if _, err = tx.Exec(ctx, `INSERT INTO paises(codigo_iso2,nombre) VALUES($1,$1) ON CONFLICT(codigo_iso2) DO NOTHING`, c.Country); err != nil {
			return err
		}
		country = c.Country
	}
	result, err := tx.Exec(ctx, `INSERT INTO clientes(codigo_cliente,perfil_cliente,nombres,apellidos,tipo_documento,documento_numero,tipo_cliente,estado,canal_venta,mercado_pais_destino,fecha_registro)
        VALUES($1,'B2C',$2,$3,$4,$5,'CONSUMIDOR',$6,'DIGITAL',$7,current_date)
        ON CONFLICT(codigo_cliente) DO UPDATE SET nombres=EXCLUDED.nombres,apellidos=EXCLUDED.apellidos,tipo_documento=EXCLUDED.tipo_documento,documento_numero=EXCLUDED.documento_numero,mercado_pais_destino=EXCLUDED.mercado_pais_destino,estado=EXCLUDED.estado
        WHERE clientes.perfil_cliente='B2C'`, code, first, c.LastName, nilIfEmpty(c.DocumentType), nilIfEmpty(c.DocumentNumber), status, country)
	if err != nil {
		return err
	}
	if result.RowsAffected() != 1 {
		return fmt.Errorf("El código web pertenece a otro perfil")
	}
	result, err = tx.Exec(ctx, `UPDATE cliente_contactos SET nombre=$1,correo=$2,telefono=$3 WHERE codigo_cliente=$4 AND es_principal=1`, c.Name, c.Email, nilIfEmpty(c.Phone), code)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		if _, err = tx.Exec(ctx, `INSERT INTO cliente_contactos(codigo_cliente,nombre,correo,telefono,es_principal) VALUES($1,$2,$3,$4,1)`, code, c.Name, c.Email, nilIfEmpty(c.Phone)); err != nil {
			return err
		}
	}
	if c.Address != "" || c.City != "" {
		result, err = tx.Exec(ctx, `UPDATE cliente_direcciones SET direccion=$1,ciudad=$2,pais_codigo=$3 WHERE codigo_cliente=$4 AND tipo_direccion='PRINCIPAL' AND es_vigente=1`, c.Address, nilIfEmpty(c.City), country, code)
		if err != nil {
			return err
		}
		if result.RowsAffected() == 0 {
			if _, err = tx.Exec(ctx, `INSERT INTO cliente_direcciones(codigo_cliente,tipo_direccion,direccion,ciudad,pais_codigo,es_vigente) VALUES($1,'PRINCIPAL',$2,$3,$4,1)`, code, c.Address, nilIfEmpty(c.City), country); err != nil {
				return err
			}
		}
	}
	if err = syncCRMAddressBook(ctx, tx, code, country, addresses); err != nil {
		return err
	}
	return tx.Commit(ctx)
}
