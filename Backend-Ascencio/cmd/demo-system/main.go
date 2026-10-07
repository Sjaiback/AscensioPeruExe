// Adds one explicitly-labelled, unpaid demonstration order. Never sends email or payment requests.
package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"time"

	"ascencio/backend/internal/config"
	"ascencio/backend/internal/store"
	"github.com/jackc/pgx/v5/pgxpool"
)

func main() {
	cfg, err := config.Load(".env")
	if err != nil {
		log.Fatal("No se pudo leer la configuración")
	}
	if os.Getenv("CRM_DATABASE_URL") == "" || cfg.DBName != "ascencio" {
		log.Fatal("La demostración necesita la base ascencio y CRM_DATABASE_URL configurada explícitamente")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()
	shop, err := pgxpool.New(ctx, fmt.Sprintf("postgres://%s:%s@%s:%d/%s", cfg.DBUser, cfg.DBPass, cfg.DBHost, cfg.DBPort, cfg.DBName))
	if err != nil {
		log.Fatal("Conexión web inválida")
	}
	defer shop.Close()
	crm, err := pgxpool.New(ctx, os.Getenv("CRM_DATABASE_URL"))
	if err != nil {
		log.Fatal("Conexión ERP inválida")
	}
	defer crm.Close()
	s := store.New(shop)
	s.CRM = crm
	if err = s.Migrate(ctx); err != nil {
		log.Fatal(err)
	}
	if err = s.MigrateCommerceCRM(ctx); err != nil {
		log.Fatal(err)
	}
	var id int64
	err = shop.QueryRow(ctx, `SELECT id FROM customers WHERE email='demo-sistema@example.invalid' ORDER BY id LIMIT 1`).Scan(&id)
	if err != nil {
		_, _, err = s.CreateCustomer(ctx, store.Customer{FirstName: "Demostración", LastName: "Sistema", Name: "Demostración Sistema", Email: "demo-sistema@example.invalid", Phone: "999000000", Country: "PE", City: "Huancayo", DocumentType: "DNI", DocumentNumber: "00000000"})
		if err != nil {
			log.Fatal(err)
		}
	}
	buyer := store.Buyer{CheckoutKey: "DEMO-SISTEMA-20261007", BuyerName: "DEMOSTRACIÓN · Sistema", BuyerEmail: "demo-sistema@example.invalid", BuyerPhone: "999000000", DocumentNumber: "00000000", Region: "Junín", City: "Huancayo", Address: "Dirección ficticia para demostración", ShippingAgency: "Shalom", PaymentMethod: "transferencia", CustomerNotes: "DEMOSTRACIÓN: no es una venta real, no hay pago ni envío. Pedido de prueba para comprobar el puente web/ERP."}
	order, err := s.CreateCheckoutOrder(ctx, map[string]int{"panuelo-cory": 1}, "PE", buyer, "127.0.0.1", "demo-system", true, "es")
	if err != nil {
		log.Fatal(err)
	}
	for _, p := range []struct{ code, name string }{{"DEMO-ESTOLA-INTI", "Estola Inti · PROTOTIPO"}, {"DEMO-GORRO-PUNA", "Gorro Puna · PROTOTIPO"}, {"DEMO-MANTA-SUMAQ", "Manta Sumaq · PROTOTIPO"}} {
		if _, err = crm.Exec(ctx, `INSERT INTO productos(codigo_producto,nombre_comercial,estado,unidad_inventario,fecha_alta) VALUES($1,$2,'DESARROLLO','UNIDAD',current_date) ON CONFLICT DO NOTHING`, p.code, p.name); err != nil {
			log.Fatal(err)
		}
	}
	if err = s.FlushCRMSync(ctx); err != nil {
		log.Fatal(err)
	}
	if err = s.SyncCommerce(ctx); err != nil {
		log.Fatal(err)
	}
	fmt.Println("Pedido DEMO sincronizado:", order.OrderCode, "· pendiente de pago · sin notificaciones externas")
	fmt.Println("3 prototipos en ERP (no publicados, sin precios ni stock ficticios).")
}
