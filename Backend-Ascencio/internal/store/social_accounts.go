package store

import (
    "context"
    "fmt"
    "strings"

    "github.com/jackc/pgx/v5"
)

// Provider subject is permanent; a changing email never reassigns a linked account.
func (s *Store) FindSocialCustomer(ctx context.Context,provider,subject string) (*Customer,error) {
    var id int64
    if err:=s.Pool.QueryRow(ctx,`SELECT customer_id FROM customer_social_identities WHERE provider=$1 AND subject=$2`,provider,subject).Scan(&id);err!=nil { return nil,err }
    return s.FindCustomerByID(ctx,id)
}

// Email ownership must be proved by the provider or by our emailed OTP first.
func (s *Store) ResolveSocialCustomer(ctx context.Context,provider,subject,email,name,first,last,locale string,verified bool) (*Customer,error) {
    email=strings.ToLower(strings.TrimSpace(email));first=strings.TrimSpace(first);last=strings.TrimSpace(last)
    if subject=="" || !verified || email=="" || (provider!="google" && provider!="github" && provider!="facebook") { return nil,fmt.Errorf("Identidad o correo sin verificar") }
    tx,err:=s.Pool.Begin(ctx);if err!=nil { return nil,err };defer tx.Rollback(ctx)
    if _,err=tx.Exec(ctx,`SELECT pg_advisory_xact_lock(hashtext($1))`,provider+":"+subject);err!=nil { return nil,err }
    var id int64
    err=tx.QueryRow(ctx,`SELECT customer_id FROM customer_social_identities WHERE provider=$1 AND subject=$2`,provider,subject).Scan(&id)
    if err==pgx.ErrNoRows {
        if _,err=tx.Exec(ctx,`SELECT pg_advisory_xact_lock(hashtext($1))`,email);err!=nil { return nil,err }
        var count int
        if err=tx.QueryRow(ctx,`SELECT count(*),COALESCE(min(id),0) FROM customers WHERE lower(email)=$1`,email).Scan(&count,&id);err!=nil { return nil,err }
        if count>1 { return nil,fmt.Errorf("El correo tiene cuentas históricas duplicadas; requiere revisión") }
        if count==0 {
            name=strings.TrimSpace(name);if name=="" { name=strings.Split(email,"@")[0] }
            if err=tx.QueryRow(ctx,`INSERT INTO customers(name,email,first_name,last_name,country,status,catalog_access,preferred_language) VALUES($1,$2,$3,$4,'','active','pending',$5) RETURNING id`,name,email,first,last,locale).Scan(&id);err!=nil { return nil,err }
        }
        if _,err=tx.Exec(ctx,`INSERT INTO customer_social_identities(provider,subject,customer_id) VALUES($1,$2,$3)`,provider,subject,id);err!=nil { return nil,err }
    } else if err!=nil { return nil,err }
    // Fill only missing structured names; do not overwrite user-confirmed data,
    // DNI, password, email, address or commercial fields with provider guesses.
    if _,err=tx.Exec(ctx,`UPDATE customers SET first_name=CASE WHEN first_name='' THEN $1 ELSE first_name END,last_name=CASE WHEN last_name='' THEN $2 ELSE last_name END WHERE id=$3 AND (first_name='' OR last_name='')`,first,last,id);err!=nil { return nil,err }
    if err=tx.Commit(ctx);err!=nil { return nil,err }
    return s.FindCustomerByID(ctx,id)
}
