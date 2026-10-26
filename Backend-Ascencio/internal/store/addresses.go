package store

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"unicode/utf8"

	"github.com/jackc/pgx/v5"
)

type DeliveryAddress struct {
	ID        int64  `json:"id"`
	Label     string `json:"label"`
	Street    string `json:"street"`
	Number    string `json:"number"`
	Apartment string `json:"apartment"`
	District  string `json:"district"`
	City      string `json:"city"`
	Region    string `json:"region"`
	Reference string `json:"reference"`
	IsDefault bool   `json:"isDefault"`
}

func (a *DeliveryAddress) Validate() error {
	fields := []struct {
		value    *string
		name     string
		max      int
		required bool
	}{
		{&a.Label, "Nombre de la dirección", 60, false}, {&a.Street, "Calle o avenida", 180, true},
		{&a.Number, "Número", 30, true}, {&a.Apartment, "Departamento o interior", 60, false},
		{&a.District, "Distrito", 120, true}, {&a.City, "Ciudad / provincia", 120, true},
		{&a.Region, "Región", 120, true}, {&a.Reference, "Referencia", 500, false},
	}
	for _, f := range fields {
		*f.value = strings.TrimSpace(*f.value)
		if (f.required && *f.value == "") || utf8.RuneCountInString(*f.value) > f.max {
			return fmt.Errorf("Revisa el campo %s.", f.name)
		}
	}
	if a.Label == "" {
		a.Label = "Mi dirección"
	}
	return nil
}

func (a DeliveryAddress) FullAddress() string {
	result := a.Street + " " + a.Number
	if a.Apartment != "" {
		result += ", " + a.Apartment
	}
	return result + ", " + a.District
}

const addressColumns = `id,label,street,number,apartment,district,city,region,reference,is_default`

func scanAddress(row pgx.Row) (DeliveryAddress, error) {
	var a DeliveryAddress
	err := row.Scan(&a.ID, &a.Label, &a.Street, &a.Number, &a.Apartment, &a.District, &a.City, &a.Region, &a.Reference, &a.IsDefault)
	return a, err
}

func (s *Store) CustomerAddresses(ctx context.Context, owner int64) ([]DeliveryAddress, error) {
	rows, err := s.Pool.Query(ctx, `SELECT `+addressColumns+` FROM customer_addresses WHERE customer_id=$1 ORDER BY is_default DESC,id`, owner)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	result := []DeliveryAddress{}
	for rows.Next() {
		a, err := scanAddress(rows)
		if err != nil {
			return nil, err
		}
		result = append(result, a)
	}
	return result, rows.Err()
}
func (s *Store) CustomerAddress(ctx context.Context, owner, id int64) (DeliveryAddress, error) {
	a, err := scanAddress(s.Pool.QueryRow(ctx, `SELECT `+addressColumns+` FROM customer_addresses WHERE customer_id=$1 AND id=$2`, owner, id))
	if errors.Is(err, pgx.ErrNoRows) {
		err = ErrNotFound
	}
	return a, err
}

func (s *Store) SaveCustomerAddress(ctx context.Context, owner int64, a DeliveryAddress) (DeliveryAddress, error) {
	if err := a.Validate(); err != nil {
		return a, err
	}
	tx, err := s.Pool.Begin(ctx)
	if err != nil {
		return a, err
	}
	defer tx.Rollback(ctx)
	// Serialize edits for this customer, including first-address/default promotion.
	var customerID int64
	if err = tx.QueryRow(ctx, `SELECT id FROM customers WHERE id=$1 FOR UPDATE`, owner).Scan(&customerID); err != nil {
		return a, err
	}
	var count int
	var hasDefault bool
	if err = tx.QueryRow(ctx, `SELECT count(*),COALESCE(bool_or(is_default),false) FROM customer_addresses WHERE customer_id=$1`, owner).Scan(&count, &hasDefault); err != nil {
		return a, err
	}
	if a.ID != 0 {
		var wasDefault bool
		err = tx.QueryRow(ctx, `SELECT is_default FROM customer_addresses WHERE customer_id=$1 AND id=$2`, owner, a.ID).Scan(&wasDefault)
		if errors.Is(err, pgx.ErrNoRows) {
			return a, ErrNotFound
		}
		if err != nil {
			return a, err
		}
		a.IsDefault = a.IsDefault || wasDefault
	} else if count >= 20 {
		return a, fmt.Errorf("Puedes guardar hasta 20 direcciones.")
	}
	a.IsDefault = a.IsDefault || !hasDefault
	if a.IsDefault {
		if _, err = tx.Exec(ctx, `UPDATE customer_addresses SET is_default=false WHERE customer_id=$1 AND is_default`, owner); err != nil {
			return a, err
		}
	}
	if a.ID == 0 {
		err = tx.QueryRow(ctx, `INSERT INTO customer_addresses(customer_id,label,street,number,apartment,district,city,region,reference,is_default) VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING id`, owner, a.Label, a.Street, a.Number, a.Apartment, a.District, a.City, a.Region, a.Reference, a.IsDefault).Scan(&a.ID)
	} else {
		_, err = tx.Exec(ctx, `UPDATE customer_addresses SET label=$3,street=$4,number=$5,apartment=$6,district=$7,city=$8,region=$9,reference=$10,is_default=$11 WHERE customer_id=$1 AND id=$2`, owner, a.ID, a.Label, a.Street, a.Number, a.Apartment, a.District, a.City, a.Region, a.Reference, a.IsDefault)
	}
	if err != nil {
		return a, err
	}
	return a, tx.Commit(ctx)
}
func (s *Store) DeleteCustomerAddress(ctx context.Context, owner, id int64) error {
	tx, err := s.Pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	var customerID int64
	if err = tx.QueryRow(ctx, `SELECT id FROM customers WHERE id=$1 FOR UPDATE`, owner).Scan(&customerID); err != nil {
		return err
	}
	result, err := tx.Exec(ctx, `DELETE FROM customer_addresses WHERE customer_id=$1 AND id=$2`, owner, id)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return ErrNotFound
	}
	_, err = tx.Exec(ctx, `UPDATE customer_addresses SET is_default=true WHERE id=(SELECT id FROM customer_addresses WHERE customer_id=$1 ORDER BY id LIMIT 1) AND NOT EXISTS(SELECT 1 FROM customer_addresses WHERE customer_id=$1 AND is_default)`, owner)
	if err != nil {
		return err
	}
	return tx.Commit(ctx)
}
