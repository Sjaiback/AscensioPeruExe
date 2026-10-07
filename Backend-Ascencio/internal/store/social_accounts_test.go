package store

import (
    "context"
    "fmt"
    "os"
    "testing"
    "time"
    "github.com/jackc/pgx/v5"
    "github.com/jackc/pgx/v5/pgxpool"
)

func TestSocialAccountReuse(t *testing.T) {
    dsn:=os.Getenv("ASCENCIO_TEST_DSN");if dsn=="" { t.Skip("ASCENCIO_TEST_DSN not set") }
    ctx:=context.Background()
    admin,err:=pgx.Connect(ctx,dsn);if err!=nil { t.Fatal("Test DB connection failed") };defer admin.Close(ctx)
    schema:=fmt.Sprintf("oauth_test_%d",time.Now().UnixNano())
    quoted:=pgx.Identifier{schema}.Sanitize()
    if _,err=admin.Exec(ctx,"CREATE SCHEMA "+quoted);err!=nil { t.Fatal(err) }
    defer admin.Exec(ctx,"DROP SCHEMA "+quoted+" CASCADE")
    if _,err=admin.Exec(ctx,"CREATE TABLE "+quoted+".customers (LIKE public.customers INCLUDING ALL)");err!=nil { t.Fatal(err) }
    cfg,err:=pgxpool.ParseConfig(dsn);if err!=nil { t.Fatal("Invalid test DSN") }
    cfg.AfterConnect=func(ctx context.Context,c *pgx.Conn) error { _,err:=c.Exec(ctx,"SET search_path TO "+quoted);return err }
    pool,err:=pgxpool.NewWithConfig(ctx,cfg);if err!=nil { t.Fatal(err) };defer pool.Close()
    s:=New(pool);if err=s.Migrate(ctx);err!=nil { t.Fatal(err) }
    id,_,err:=s.CreateCustomer(ctx,Customer{Name:"Ana Ascencio",Email:"ana@example.invalid",FirstName:"Ana",LastName:"Ascencio",DocumentType:"DNI",DocumentNumber:"12345678",Country:"PE",PasswordHash:"unchanged"})
    if err!=nil { t.Fatal(err) }
    for _,provider:=range []string{"google","github","facebook"} {
        c,err:=s.ResolveSocialCustomer(ctx,provider,"subject-"+provider,"ANA@example.invalid","Provider Name","Other","Other","es",true)
        if err!=nil { t.Fatal(err) }
        if c.ID!=id || c.FirstName!="Ana" || c.LastName!="Ascencio" || c.DocumentNumber!="12345678" || c.PasswordHash!="unchanged" { t.Fatal("Duplicate account or existing data overwritten") }
    }
    c,err:=s.ResolveSocialCustomer(ctx,"google","subject-google","different@example.invalid","Changed","Changed","Changed","es",true)
    if err!=nil || c.ID!=id { t.Fatal("Provider subject was reassigned after email change") }
    if _,err=s.ResolveSocialCustomer(ctx,"github","unverified","ana@example.invalid","Name","","","es",false);err==nil { t.Fatal("Unverified email accepted") }
    created,err:=s.ResolveSocialCustomer(ctx,"google","new-subject","new@example.invalid","Samy Ascencio","Samy","Ascencio","es",true)
    if err!=nil { t.Fatal(err) };if created.ProfileComplete() || created.FirstName!="Samy" || created.LastName!="Ascencio" { t.Fatal("Missing DNI not requested or provider names missing") }
    var count int
    if err=pool.QueryRow(ctx,"SELECT count(*) FROM customers").Scan(&count);err!=nil || count!=2 { t.Fatal("Unexpected customer count") }
}
