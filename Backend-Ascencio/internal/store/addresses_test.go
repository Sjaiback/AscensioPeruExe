package store

import (
	"context"
	"errors"
	"fmt"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"os"
	"sync"
	"testing"
	"time"
)

func TestAddressBookIsolation(t *testing.T) {
	dsn := os.Getenv("SHOP_COMMERCE_TEST_DSN")
	if dsn == "" {
		t.Skip("Set SHOP_COMMERCE_TEST_DSN for isolated database verification")
	}
	ctx := context.Background()
	admin, err := pgxpool.New(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	defer admin.Close()
	schema := pgx.Identifier{fmt.Sprintf("test_addresses_%d", time.Now().UnixNano())}.Sanitize()
	if _, err = admin.Exec(ctx, `CREATE SCHEMA `+schema); err != nil {
		t.Fatal(err)
	}
	defer admin.Exec(ctx, `DROP SCHEMA `+schema+` CASCADE`)
	cfg, err := pgxpool.ParseConfig(dsn)
	if err != nil {
		t.Fatal(err)
	}
	cfg.AfterConnect = func(ctx context.Context, c *pgx.Conn) error {
		_, err := c.Exec(ctx, `SET search_path TO `+schema)
		return err
	}
	pool, err := pgxpool.NewWithConfig(ctx, cfg)
	if err != nil {
		t.Fatal(err)
	}
	defer pool.Close()
	_, err = pool.Exec(ctx, `CREATE TABLE customers(id BIGINT PRIMARY KEY,name TEXT,email TEXT,phone TEXT,document_number TEXT,country TEXT,city TEXT,address TEXT)`)
	if err != nil {
		t.Fatal(err)
	}
	s := New(pool)
	if err = s.Migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if _, err = pool.Exec(ctx, `INSERT INTO customers(id) VALUES(1),(2)`); err != nil {
		t.Fatal(err)
	}
	a := DeliveryAddress{Label: "Casa", Street: "Av. Prueba", Number: "123", Apartment: "Interior 2", District: "El Tambo", City: "Huancayo", Region: "Junín", Reference: "Frente al parque"}
	first, err := s.SaveCustomerAddress(ctx, 1, a)
	if err != nil {
		t.Fatal(err)
	}
	if !first.IsDefault {
		t.Fatal("first address must be default")
	}
	a.Label = "Trabajo"
	second, err := s.SaveCustomerAddress(ctx, 1, a)
	if err != nil {
		t.Fatal(err)
	}
	if second.IsDefault {
		t.Fatal("second address replaced default without request")
	}
	if _, err = s.CustomerAddress(ctx, 2, first.ID); !errors.Is(err, ErrNotFound) {
		t.Fatal("address visible to another customer")
	}
	first.Street = "Changed by other customer"
	if _, err = s.SaveCustomerAddress(ctx, 2, first); !errors.Is(err, ErrNotFound) {
		t.Fatal("address edited by another customer")
	}
	if err = s.DeleteCustomerAddress(ctx, 2, first.ID); !errors.Is(err, ErrNotFound) {
		t.Fatal("address deleted by another customer")
	}
	var wg sync.WaitGroup
	failures := make(chan error, 2)
	for _, a := range []DeliveryAddress{first, second} {
		a.IsDefault = true
		wg.Add(1)
		go func(a DeliveryAddress) { defer wg.Done(); _, err := s.SaveCustomerAddress(ctx, 1, a); failures <- err }(a)
	}
	wg.Wait()
	close(failures)
	for err := range failures {
		if err != nil {
			t.Fatal(err)
		}
	}
	rows, err := s.CustomerAddresses(ctx, 1)
	if err != nil || len(rows) != 2 {
		t.Fatalf("addresses: %v %v", rows, err)
	}
	defaults := 0
	var defaultID int64
	for _, a := range rows {
		if a.IsDefault {
			defaults++
			defaultID = a.ID
		}
	}
	if defaults != 1 {
		t.Fatal("concurrent changes broke default uniqueness")
	}
	if err = s.DeleteCustomerAddress(ctx, 1, defaultID); err != nil {
		t.Fatal(err)
	}
	rows, err = s.CustomerAddresses(ctx, 1)
	if err != nil || len(rows) != 1 || !rows[0].IsDefault {
		t.Fatal("deleting default did not promote remaining address")
	}
	rows[0].Street = "Nueva calle"
	if _, err = s.SaveCustomerAddress(ctx, 1, rows[0]); err != nil {
		t.Fatal(err)
	}
	updated, err := s.CustomerAddress(ctx, 1, rows[0].ID)
	if err != nil || updated.Street != "Nueva calle" {
		t.Fatal("address edit was not persisted")
	}
	a.ID = 0
	a.Number = ""
	if _, err = s.SaveCustomerAddress(ctx, 1, a); err == nil {
		t.Fatal("missing house number accepted")
	}
}
