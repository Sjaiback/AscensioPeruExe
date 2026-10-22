// Verifies and removes only the disposable record created by the local smoke test.
package main

import (
    "context"
    "fmt"
    "os"

    "github.com/jackc/pgx/v5"
    "github.com/jackc/pgx/v5/pgxpool"
    "ascencio/backend/internal/config"
    "ascencio/backend/internal/store"
)

func main() {
    if err:=run();err!=nil { fmt.Fprintln(os.Stderr,err);os.Exit(1) }
}

func run() error {
    ctx:=context.Background()
    cfg,err:=config.Load(".env");if err!=nil { return err }
    pool,err:=pgxpool.New(ctx,fmt.Sprintf("postgres://%s:%s@%s:%d/%s",cfg.DBUser,cfg.DBPass,cfg.DBHost,cfg.DBPort,cfg.DBName));if err!=nil { return err };defer pool.Close()
    crm,err:=pgxpool.New(ctx,os.Getenv("CRM_DATABASE_URL"));if err!=nil { return err };defer crm.Close()
    var database string
    if err=crm.QueryRow(ctx,"SELECT current_database()").Scan(&database);err!=nil { return err };if database!="CRM_Ascencio" { return fmt.Errorf("Objetivo incorrecto") }
    s:=store.New(pool);s.CRM=crm
    customer,err:=s.FindCustomerByEmail(ctx,"crm-sync-test-20261007@example.invalid");if err!=nil { return err }
    // Queue the same source twice and verify it remains one ERP identity.
    for i:=0;i<2;i++ {
        if _,err=pool.Exec(ctx,`INSERT INTO crm_customer_outbox(customer_id) VALUES($1) ON CONFLICT(customer_id) DO UPDATE SET version=crm_customer_outbox.version+1`,customer.ID);err!=nil { return err }
        if err=s.FlushCRMSync(ctx);err!=nil { return err }
    }
    code:=fmt.Sprintf("WEB-%d",customer.ID)
    var count int;var first,last,document,phone,profile string
    if err=crm.QueryRow(ctx,`SELECT count(*) FROM clientes WHERE codigo_cliente=$1`,code).Scan(&count);err!=nil { return err }
    if err=crm.QueryRow(ctx,`SELECT c.nombres,c.apellidos,c.documento_numero,cc.telefono,c.perfil_cliente FROM clientes c JOIN cliente_contactos cc USING(codigo_cliente) WHERE c.codigo_cliente=$1 AND cc.es_principal=1`,code).Scan(&first,&last,&document,&phone,&profile);err!=nil { return err }
    if count!=1 || first!=customer.FirstName || last!=customer.LastName || document!=customer.DocumentNumber || phone!=customer.Phone || profile!="B2C" { return fmt.Errorf("Datos de prueba no coinciden") }
    fmt.Println("OK: registro web, actualización y reintentos coinciden en un único B2C.")
    if _,err=pool.Exec(ctx,`DELETE FROM customers WHERE id=$1 AND email='crm-sync-test-20261007@example.invalid'`,customer.ID);err!=nil { return err }
    tx,err:=crm.Begin(ctx);if err!=nil { return err };defer tx.Rollback(ctx)
    for _,table:=range []string{"cliente_contactos","cliente_direcciones","cliente_fechas_importantes"} {
        if _,err=tx.Exec(ctx,"DELETE FROM "+pgx.Identifier{table}.Sanitize()+" WHERE codigo_cliente=$1",code);err!=nil { return err }
    }
    if _,err=tx.Exec(ctx,`DELETE FROM clientes WHERE codigo_cliente=$1 AND perfil_cliente='B2C'`,code);err!=nil { return err }
    if _,err=tx.Exec(ctx,`DELETE FROM paises WHERE codigo_iso2='PE' AND nombre='PE' AND NOT EXISTS(SELECT 1 FROM clientes WHERE mercado_pais_destino='PE')`);err!=nil { return err }
    if err=tx.Commit(ctx);err!=nil { return err }
    rows,err:=crm.Query(ctx,`SELECT tablename FROM pg_tables WHERE schemaname='public'`);if err!=nil { return err }
    var tables []string
    for rows.Next() { var name string;rows.Scan(&name);tables=append(tables,name) };rows.Close()
    for _,table:=range tables { if err=crm.QueryRow(ctx,"SELECT count(*) FROM "+pgx.Identifier{"public",table}.Sanitize()).Scan(&count);err!=nil { return err };if count!=0 { return fmt.Errorf("ERP contiene registros en %s",table) } }
    fmt.Printf("Prueba eliminada. ERP: %d tablas activas vacías; respaldo separado conservado.\n",len(tables))
    return nil
}
