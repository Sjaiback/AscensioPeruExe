package main

import (
 "fmt"
 "net/http"
 "time"
)

func (a *App) hClientesList(w http.ResponseWriter, r *http.Request) {
 buscar:=r.URL.Query().Get("buscar")
 perfil:=r.URL.Query().Get("perfil")
 query:=`SELECT c.*, COALESCE(p.nombre,'') AS mercado_nombre,
 COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre,
 COALESCE((SELECT correo FROM cliente_contactos WHERE codigo_cliente=c.codigo_cliente AND es_principal=1 LIMIT 1),'') AS correo
 FROM vw_clientes_identidad c LEFT JOIN paises p ON p.codigo_iso2=c.mercado_pais_destino
 LEFT JOIN trabajadores t ON t.codigo_trabajador=c.responsable_comercial_interno WHERE 1=1`
 args:=[]any{}
 if buscar!="" {
  query+=` AND (c.codigo_cliente ILIKE ? OR c.nombre_cliente ILIKE ? OR c.nombre_comercial ILIKE ? OR c.ruc_tax_id ILIKE ? OR c.documento_numero ILIKE ? OR EXISTS(SELECT 1 FROM cliente_contactos cc WHERE cc.codigo_cliente=c.codigo_cliente AND cc.correo ILIKE ?))`
  for i:=0;i<6;i++ {args=append(args,"%"+buscar+"%")}
 }
 if perfil=="B2C" || perfil=="B2B" { query+=" AND c.perfil_cliente=?"; args=append(args,perfil) }
 query+=" ORDER BY c.codigo_cliente LIMIT 100"
 rows,err:=qAll(a.db,query,args...)
 if err!=nil {http.Error(w,err.Error(),500);return}
 a.render(w,r,"clientes_list",map[string]any{"Active":"/clientes","Nav":nav("/clientes"),"Rows":rows,"Buscar":buscar,"Perfil":perfil})
}

func (a *App) renderClientForm(w http.ResponseWriter,r *http.Request,values map[string]any,mode,formError string) {
 monedas,_:=opts(a.db,"SELECT codigo,nombre FROM monedas ORDER BY codigo")
 paises,_:=opts(a.db,"SELECT codigo_iso2,nombre FROM paises ORDER BY nombre")
 trabajadores,_:=opts(a.db,`SELECT codigo_trabajador,nombres||' '||apellidos FROM trabajadores WHERE estado_actual='TRABAJA' ORDER BY apellidos`)
 a.render(w,r,"cliente_form",map[string]any{"Active":"/clientes","Nav":nav("/clientes"),"Monedas":monedas,"Paises":paises,"Trabajadores":trabajadores,"Mode":mode,"C":values,"Error":formError})
}

func (a *App) hClienteNuevoForm(w http.ResponseWriter,r *http.Request) {
 code,err:=nextCode(a.db,"clientes","codigo_cliente","CLI-")
 if err!=nil {http.Error(w,err.Error(),500);return}
 perfil:=r.URL.Query().Get("perfil");if perfil!="B2B" {perfil="B2C"}
 a.renderClientForm(w,r,map[string]any{"codigo_cliente":code,"perfil_cliente":perfil,"estado":"ACTIVO","tipo_cliente":"EMPRESA","fecha_registro":time.Now().Format("2006-01-02")},"nuevo","")
}

func (a *App) clientValues(code string) (map[string]any,error) {
 row,err:=qOne(a.db,`SELECT c.*, COALESCE(p.nombre,'') AS mercado_nombre, COALESCE(m.nombre,'') AS moneda_nombre, COALESCE(t.nombres||' '||t.apellidos,'') AS responsable_nombre FROM vw_clientes_identidad c LEFT JOIN paises p ON p.codigo_iso2=c.mercado_pais_destino LEFT JOIN monedas m ON m.codigo=c.moneda_habitual LEFT JOIN trabajadores t ON t.codigo_trabajador=c.responsable_comercial_interno WHERE c.codigo_cliente=?`,code)
 if err!=nil {return nil,err}
 contact,err:=qOne(a.db,`SELECT nombre AS contacto_nombre,correo,telefono FROM cliente_contactos WHERE codigo_cliente=? AND es_principal=1 LIMIT 1`,code)
 if err==nil { for k,v:=range contact { row[k]=v } }
 address,err:=qOne(a.db,`SELECT direccion,ciudad FROM cliente_direcciones WHERE codigo_cliente=? AND tipo_direccion='PRINCIPAL' AND es_vigente=1 ORDER BY id_direccion LIMIT 1`,code)
 if err==nil { for k,v:=range address { row[k]=v } }
 return row,nil
}

func (a *App) hClienteDetail(w http.ResponseWriter,r *http.Request) {
 code:=r.PathValue("id")
 row,err:=a.clientValues(code)
 if err!=nil {redirectMsg(w,r,"/clientes","Cliente no encontrado","danger");return}
 contactos,_:=qAll(a.db,"SELECT * FROM cliente_contactos WHERE codigo_cliente=? ORDER BY es_principal DESC",code)
 direcciones,_:=qAll(a.db,"SELECT * FROM cliente_direcciones WHERE codigo_cliente=? ORDER BY tipo_direccion",code)
 fechas,_:=qAll(a.db,"SELECT * FROM cliente_fechas_importantes WHERE codigo_cliente=? ORDER BY fecha",code)
 historial,_:=qAll(a.db,`SELECT p.codigo_pedido, p.fecha_hora_recepcion AS fecha_pedido, p.estado,
 COALESCE((SELECT ROUND(SUM(d.cantidad*d.precio_unitario),2) FROM pedido_detalle d WHERE d.codigo_pedido=p.codigo_pedido),0) AS total
 FROM pedidos p WHERE p.codigo_cliente=? ORDER BY p.fecha_hora_recepcion DESC`,code)
 a.render(w,r,"cliente_detail",map[string]any{"Active":"/clientes","Nav":nav("/clientes"),"R":row,"Contactos":contactos,"Direcciones":direcciones,"Fechas":fechas,"Historial":historial})
}

func (a *App) hClienteEditForm(w http.ResponseWriter,r *http.Request) {
 row,err:=a.clientValues(r.PathValue("id"))
 if err!=nil {redirectMsg(w,r,"/clientes","Cliente no encontrado","danger");return}
 a.renderClientForm(w,r,row,"editar","")
}

func (a *App) hClienteNuevoSave(w http.ResponseWriter,r *http.Request) {a.saveClient(w,r,false)}
func (a *App) hClienteEditSave(w http.ResponseWriter,r *http.Request) {a.saveClient(w,r,true)}

func (a *App) saveClient(w http.ResponseWriter,r *http.Request,editing bool) {
 if err:=r.ParseForm();err!=nil {http.Error(w,"Formulario inválido",400);return}
 f:=r.PostForm
 mode:="nuevo";code:=""
 var original map[string]any
 if editing {
  mode="editar";code=r.PathValue("id")
  var err error;original,err=a.clientValues(code)
  if err!=nil {http.Error(w,"Cliente no encontrado",404);return}
  if f.Get("perfil_cliente")!=strVal(original["perfil_cliente"]) {http.Error(w,"No se puede cambiar el perfil de un cliente existente.",400);return}
 } else {
  var err error;code,err=nextCode(a.db,"clientes","codigo_cliente","CLI-")
  if err!=nil {http.Error(w,err.Error(),500);return}
 }
 showError:=func(err error){
  values:=map[string]any{}
  for key:=range f {values[key]=f.Get(key)}
  values["codigo_cliente"]=code
  if editing {values["perfil_cliente"]=original["perfil_cliente"]}
  a.renderClientForm(w,r,values,mode,err.Error())
 }
 if err:=validateClientForm(f);err!=nil {showError(err);return}
 tx,err:=a.db.Begin()
 if err!=nil {showError(fmt.Errorf("No se pudo iniciar el guardado."));return}
 defer tx.Rollback()
 fields:=[]string{"razon_social","nombre_comercial","ruc_tax_id","tipo_cliente","estado","mercado_pais_destino","moneda_habitual","condicion_pago","incoterm_habitual","canal_venta","requisitos_particulares","responsable_comercial_interno","fecha_registro","observaciones","perfil_cliente","nombres","apellidos","tipo_documento","documento_numero"}
 args:=[]any{}
 for _,field:=range fields {args=append(args,nullableClient(f.Get(field)))}
 if editing {
  args=append(args,code)
  _,err=tx.Exec(`UPDATE clientes SET razon_social=?,nombre_comercial=?,ruc_tax_id=?,tipo_cliente=?,estado=?,mercado_pais_destino=?,moneda_habitual=?,condicion_pago=?,incoterm_habitual=?,canal_venta=?,requisitos_particulares=?,responsable_comercial_interno=?,fecha_registro=?,observaciones=?,perfil_cliente=?,nombres=?,apellidos=?,tipo_documento=?,documento_numero=? WHERE codigo_cliente=?`,args...)
 } else {
  args=append([]any{code},args...)
  _,err=tx.Exec(`INSERT INTO clientes(codigo_cliente,razon_social,nombre_comercial,ruc_tax_id,tipo_cliente,estado,mercado_pais_destino,moneda_habitual,condicion_pago,incoterm_habitual,canal_venta,requisitos_particulares,responsable_comercial_interno,fecha_registro,observaciones,perfil_cliente,nombres,apellidos,tipo_documento,documento_numero) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,args...)
 }
 if err==nil {err=saveClientContact(tx,code,f)}
 if err!=nil {showError(fmt.Errorf("No se pudo guardar. Revisa los datos y que el RUC/Tax ID no esté registrado."));return}
 if err=tx.Commit();err!=nil {showError(fmt.Errorf("No se pudo confirmar el guardado."));return}
 redirectMsg(w,r,"/clientes/"+code,"Cliente guardado correctamente","success")
}

func (a *App) hClienteDelete(w http.ResponseWriter, r *http.Request) {
	db := a.db
	id := r.PathValue("id")
	var nPedidos, nProd, nCodigos int
	_ = db.QueryRow(`SELECT COUNT(*) FROM pedidos WHERE codigo_cliente=?`, id).Scan(&nPedidos)
	_ = db.QueryRow(`SELECT COUNT(*) FROM cliente_productos_interes WHERE codigo_cliente=?`, id).Scan(&nProd)
	_ = db.QueryRow(`SELECT COUNT(*) FROM producto_codigos_cliente WHERE codigo_cliente=?`, id).Scan(&nCodigos)
	if nPedidos > 0 || nProd > 0 || nCodigos > 0 {
		msg := "No se puede eliminar: tiene "
		parts := []string{}
		if nPedidos > 0 {
			parts = append(parts, itoa(nPedidos)+" pedido(s)")
		}
		if nProd > 0 {
			parts = append(parts, itoa(nProd)+" producto(s) de interés")
		}
		if nCodigos > 0 {
			parts = append(parts, itoa(nCodigos)+" código(s) de producto")
		}
		for i, p := range parts {
			if i > 0 {
				msg += ", "
			}
			msg += p
		}
		redirectMsg(w, r, "/clientes", msg, "danger")
		return
	}
	tx, err := db.Begin()
	if err == nil {
		tx.Exec(`DELETE FROM cliente_contactos WHERE codigo_cliente=?`, id)
		tx.Exec(`DELETE FROM cliente_direcciones WHERE codigo_cliente=?`, id)
		tx.Exec(`DELETE FROM cliente_fechas_importantes WHERE codigo_cliente=?`, id)
		_, err = tx.Exec(`DELETE FROM clientes WHERE codigo_cliente=?`, id)
		if err == nil {
			tx.Commit()
			redirectMsg(w, r, "/clientes", "Cliente eliminado", "success")
			return
		}
		tx.Rollback()
	}
	redirectMsg(w, r, "/clientes", "No se pudo eliminar el cliente: "+err.Error(), "danger")
}
