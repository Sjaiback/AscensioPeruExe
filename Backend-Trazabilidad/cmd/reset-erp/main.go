// Explicit local-only maintenance command. All data is backed up transactionally.
package main

import (
    "context"
    "fmt"
    "os"
    "strings"
    "time"

    "github.com/jackc/pgx/v5"
)

func main() {
    if err := run(); err != nil { fmt.Fprintln(os.Stderr, err); os.Exit(1) }
}

func run() error {
    ctx := context.Background()
    conn,err := pgx.Connect(ctx,os.Getenv("ERP_RESET_DSN"))
    if err != nil { return fmt.Errorf("No se pudo conectar al ERP") }
    defer conn.Close(ctx)
    var database string
    if err=conn.QueryRow(ctx,"SELECT current_database()").Scan(&database);err!=nil { return err }
    if database!="CRM_Ascencio" || os.Getenv("ERP_RESET_CONFIRM")!="EMPTY_CRM_ASCENCIO" { return fmt.Errorf("Objetivo o confirmación incorrectos; no se modificó nada") }
    tx,err:=conn.Begin(ctx)
    if err!=nil { return err }; defer tx.Rollback(ctx)
    if _,err=tx.Exec(ctx,"SET LOCAL lock_timeout='10s'");err!=nil { return err }
    rows,err:=tx.Query(ctx,"SELECT tablename FROM pg_tables WHERE schemaname='public' ORDER BY tablename")
    if err!=nil { return err }
    var tables []string
    for rows.Next() { var name string; if err=rows.Scan(&name);err!=nil { rows.Close();return err };tables=append(tables,name) }
    rows.Close();if err=rows.Err();err!=nil { return err }
    if len(tables)==0 { return fmt.Errorf("No hay tablas que vaciar") }
    targets:=make([]string,0,len(tables))
    for _,name:=range tables { targets=append(targets,pgx.Identifier{"public",name}.Sanitize()) }
    if _,err=tx.Exec(ctx,"LOCK TABLE "+strings.Join(targets,",")+" IN ACCESS EXCLUSIVE MODE");err!=nil { return err }
    backup:="erp_backup_"+time.Now().UTC().Format("20060102_150405")
    if _,err=tx.Exec(ctx,"CREATE SCHEMA "+pgx.Identifier{backup}.Sanitize());err!=nil { return err }
    for _,name:=range tables {
        if _,err=tx.Exec(ctx,"CREATE TABLE "+pgx.Identifier{backup,name}.Sanitize()+" AS TABLE "+pgx.Identifier{"public",name}.Sanitize());err!=nil { return err }
    }
    // No CASCADE: unexpected foreign keys outside public abort the transaction.
    if _,err=tx.Exec(ctx,"TRUNCATE TABLE "+strings.Join(targets,",")+" RESTART IDENTITY");err!=nil { return err }
    for _,name:=range tables {
        var count int64
        if err=tx.QueryRow(ctx,"SELECT count(*) FROM "+pgx.Identifier{"public",name}.Sanitize()).Scan(&count);err!=nil { return err }
        if count!=0 { return fmt.Errorf("La tabla %s no quedó vacía",name) }
    }
    if err=tx.Commit(ctx);err!=nil { return err }
    fmt.Printf("ERP vaciado: %d tablas públicas, cero registros. Respaldo: %s (misma base, esquema separado).\n",len(tables),backup)
    return nil
}
