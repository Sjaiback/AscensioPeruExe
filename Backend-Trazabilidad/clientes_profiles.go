package main

import (
	"fmt"
	"net/mail"
	"net/url"
	"regexp"
	"strings"
	"time"
)

// This migration preserves client codes and all order/payment foreign keys.
func (a *App) migrateClientProfiles() error {
	tx, err := a.db.Begin()
	if err != nil { return err }
	defer tx.Rollback()
	var exists bool
	if err := tx.QueryRow(`SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema=current_schema() AND table_name='clientes' AND column_name='perfil_cliente')`).Scan(&exists); err != nil { return err }
	if !exists {
		if _, err := tx.Exec(`CREATE TABLE clientes_respaldo_perfiles_20261006 AS TABLE clientes`); err != nil { return err }
	}
	statements := []string{
		`ALTER TABLE clientes ADD COLUMN IF NOT EXISTS perfil_cliente TEXT`,
		`ALTER TABLE clientes ADD COLUMN IF NOT EXISTS nombres TEXT`,
		`ALTER TABLE clientes ADD COLUMN IF NOT EXISTS apellidos TEXT`,
		`ALTER TABLE clientes ADD COLUMN IF NOT EXISTS tipo_documento TEXT`,
		`ALTER TABLE clientes ADD COLUMN IF NOT EXISTS documento_numero TEXT`,
		`ALTER TABLE clientes ALTER COLUMN razon_social DROP NOT NULL`,
		`UPDATE clientes SET perfil_cliente=CASE WHEN tipo_cliente='CONSUMIDOR' THEN 'B2C' ELSE 'B2B' END WHERE perfil_cliente IS NULL`,
		// Do not guess how to split historical full names; editing completes surnames.
		`UPDATE clientes SET nombres=COALESCE(NULLIF(nombres,''),razon_social), apellidos=COALESCE(apellidos,''), documento_numero=COALESCE(documento_numero,NULLIF(ruc_tax_id,'')), tipo_documento=CASE WHEN NULLIF(ruc_tax_id,'') IS NOT NULL THEN COALESCE(tipo_documento,'OTRO') ELSE tipo_documento END, razon_social=NULL, ruc_tax_id=NULL WHERE perfil_cliente='B2C' AND razon_social IS NOT NULL`,
		`ALTER TABLE clientes ALTER COLUMN perfil_cliente SET NOT NULL`,
		`CREATE INDEX IF NOT EXISTS clientes_perfil_idx ON clientes(perfil_cliente)`,
		`CREATE OR REPLACE VIEW vw_clientes_identidad AS SELECT c.*, CASE WHEN perfil_cliente='B2C' THEN trim(COALESCE(nombres,'')||' '||COALESCE(apellidos,'')) ELSE razon_social END AS nombre_cliente FROM clientes c`,
	}
	for _, statement := range statements { if _, err := tx.Exec(statement); err != nil { return fmt.Errorf("perfiles de cliente: %w",err) } }
	if !exists {
		if _, err := tx.Exec(`ALTER TABLE clientes ADD CONSTRAINT clientes_perfil_check CHECK (perfil_cliente IN ('B2C','B2B')), ADD CONSTRAINT clientes_identidad_check CHECK ((perfil_cliente='B2C' AND NULLIF(trim(nombres),'') IS NOT NULL AND razon_social IS NULL AND ruc_tax_id IS NULL AND tipo_cliente='CONSUMIDOR') OR (perfil_cliente='B2B' AND NULLIF(trim(razon_social),'') IS NOT NULL AND tipo_cliente <> 'CONSUMIDOR'))`); err != nil { return err }
	}
	return tx.Commit()
}

func nullableClient(value string) any {
	if strings.TrimSpace(value)=="" { return nil }
	return strings.TrimSpace(value)
}

func validateClientForm(f url.Values) error {
	for key, values := range f { if len(values)>0 { f.Set(key,strings.TrimSpace(values[0])) } }
	if f.Get("perfil_cliente")!="B2C" && f.Get("perfil_cliente")!="B2B" { return fmt.Errorf("Selecciona Particular (B2C) o Empresa (B2B).") }
	if !clientChoice(f.Get("estado"),"ACTIVO","INACTIVO","PROSPECTO") { return fmt.Errorf("Selecciona un estado válido.") }
	if !clientChoice(f.Get("canal_venta"),"","DIRECTO","BROKER","FERIA","DIGITAL","OTRO") { return fmt.Errorf("Selecciona un canal válido.") }
	if f.Get("fecha_registro")=="" { f.Set("fecha_registro",time.Now().Format("2006-01-02")) }
	if _,err:=time.Parse("2006-01-02",f.Get("fecha_registro"));err!=nil { return fmt.Errorf("La fecha de registro no es válida.") }
	address,err:=mail.ParseAddress(f.Get("correo"))
	if err!=nil || address.Address!=f.Get("correo") { return fmt.Errorf("Ingresa un correo electrónico válido.") }
	if f.Get("perfil_cliente")=="B2C" {
		if f.Get("nombres")=="" || f.Get("apellidos")=="" { return fmt.Errorf("El particular necesita nombres y apellidos.") }
		if !clientChoice(f.Get("tipo_documento"),"","DNI","CE","PASAPORTE","OTRO") { return fmt.Errorf("El tipo de documento no es válido.") }
		if (f.Get("tipo_documento")=="") != (f.Get("documento_numero")=="") { return fmt.Errorf("Completa tipo y número de documento, o deja ambos vacíos.") }
		if f.Get("tipo_documento")=="DNI" && !regexp.MustCompile(`^[0-9]{8}$`).MatchString(f.Get("documento_numero")) { return fmt.Errorf("El DNI debe tener 8 dígitos.") }
		f.Set("tipo_cliente","CONSUMIDOR")
		f.Set("contacto_nombre",f.Get("nombres")+" "+f.Get("apellidos"))
		for _,key:=range []string{"razon_social","nombre_comercial","ruc_tax_id","condicion_pago","incoterm_habitual","requisitos_particulares","responsable_comercial_interno"} { f.Set(key,"") }
	} else {
		if f.Get("mercado_pais_destino")=="" { return fmt.Errorf("Selecciona el país de la empresa.") }
		if f.Get("razon_social")=="" || f.Get("ruc_tax_id")=="" || f.Get("contacto_nombre")=="" { return fmt.Errorf("La empresa necesita razón social, RUC/Tax ID y nombre del contacto comercial.") }
		if !clientChoice(f.Get("tipo_cliente"),"DISTRIBUIDOR","BOUTIQUE","BROKER","EMPRESA","OTRO") { return fmt.Errorf("Selecciona una clasificación empresarial válida.") }
		if f.Get("mercado_pais_destino")=="PE" && !regexp.MustCompile(`^[0-9]{11}$`).MatchString(f.Get("ruc_tax_id")) { return fmt.Errorf("El RUC de Perú debe tener 11 dígitos.") }
		for _,key:=range []string{"nombres","apellidos","tipo_documento","documento_numero"} { f.Set(key,"") }
	}
	return nil
}

func clientChoice(value string, choices ...string) bool {
	for _,choice:=range choices { if value==choice { return true } }
	return false
}

// Only the principal contact and address are edited; secondary records survive.
func saveClientContact(tx *RebindTx, code string, f url.Values) error {
	result,err:=tx.Exec(`UPDATE cliente_contactos SET nombre=?,correo=?,telefono=? WHERE codigo_cliente=? AND es_principal=1`,f.Get("contacto_nombre"),f.Get("correo"),nullableClient(f.Get("telefono")),code)
	if err!=nil { return err }
	n,_:=result.RowsAffected()
	if n==0 { if _,err:=tx.Exec(`INSERT INTO cliente_contactos(codigo_cliente,nombre,correo,telefono,es_principal) VALUES(?,?,?,?,1)`,code,f.Get("contacto_nombre"),f.Get("correo"),nullableClient(f.Get("telefono")));err!=nil { return err } }
	if f.Get("direccion")!="" || f.Get("ciudad")!="" {
		result,err=tx.Exec(`UPDATE cliente_direcciones SET direccion=?,ciudad=?,pais_codigo=? WHERE id_direccion=(SELECT id_direccion FROM cliente_direcciones WHERE codigo_cliente=? AND tipo_direccion='PRINCIPAL' AND es_vigente=1 ORDER BY id_direccion LIMIT 1)`,f.Get("direccion"),nullableClient(f.Get("ciudad")),nullableClient(f.Get("mercado_pais_destino")),code)
		if err!=nil { return err }; n,_=result.RowsAffected()
		if n==0 { _,err=tx.Exec(`INSERT INTO cliente_direcciones(codigo_cliente,tipo_direccion,direccion,ciudad,pais_codigo,es_vigente) VALUES(?,'PRINCIPAL',?,?,?,1)`,code,f.Get("direccion"),nullableClient(f.Get("ciudad")),nullableClient(f.Get("mercado_pais_destino"))) }
		return err
	}
	return nil
}
