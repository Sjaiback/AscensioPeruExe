package main

import (
	"database/sql"
	"log"
	"net"
	"net/http"
	"os"
	"time"
)

func main() {
	service := os.Getenv("SOA_SERVICE")
	if err := requireERPConfig(); err != nil {
		log.Fatal(err)
	}
	if service == "esb" {
		if err := runSOABus(); err != nil {
			log.Fatal(err)
		}
		return
	}
	if service != "" && !validSOAService(service) {
		log.Fatal("SOA_SERVICE no reconocido")
	}
	if service != "" && len(os.Getenv("SOA_INTERNAL_TOKEN")) < 32 {
		log.Fatal("SOA_INTERNAL_TOKEN requiere al menos 32 caracteres")
	}
	if service == "orquestador" {
		if err := runSOAOrchestrator(); err != nil {
			log.Fatal(err)
		}
		return
	}
	dsn := os.Getenv("DATABASE_URL")
	if dsn == "" {
		log.Fatal("Configura DATABASE_URL para conectar el ERP; no se utilizan credenciales incorporadas.")
	}

	db, err := sql.Open("pgx", dsn)
	if err != nil {
		log.Fatal("error abriendo la BDD: ", err)
	}
	defer db.Close()
	if service != "" {
		db.SetMaxOpenConns(8)
		db.SetMaxIdleConns(2)
		db.SetConnMaxLifetime(10 * time.Minute)
	}
	if err := db.Ping(); err != nil {
		log.Fatal("error al conectar: ", err)
	}

	tpl, err := parseTemplates()
	if err != nil {
		log.Fatal("error cargando plantillas: ", err)
	}

	app := &App{db: &RebindDB{DB: db}, tpl: tpl}
	if service != "" {
		app.soa, err = newSOAServiceClient(service, os.Getenv("SOA_ESB_URL"), os.Getenv("SOA_INTERNAL_TOKEN"))
		if err != nil {
			log.Fatal(err)
		}
	}
	// Only the portal/bootstrap process migrates the shared legacy schema.
	if service == "" || service == "portal" {
		if err := app.migrate(); err != nil {
			log.Fatal("error migrando esquema: ", err)
		}
		if err := app.migrateERPAuth(); err != nil {
			log.Fatal("error preparando el acceso del ERP: ", err)
		}
		if err := app.bootstrapERPAdmin(); err != nil {
			log.Fatal("error creando el administrador del ERP: ", err)
		}
	}
	if err := app.migrateSOAReceipts(service); err != nil {
		log.Fatal("error preparando contratos de recepción: ", err)
	}

	mux := http.NewServeMux()
	registerSOAEndpoints(mux, app, service)
	registerSOAReferenceEndpoints(mux, app, service)
	registerSOAReceiptEndpoint(mux, app, service)
	registerSOAGarmentConsumptionEndpoint(mux, app, service)
	if service == "compras" {
		go app.runSOAReceiptWorker()
	}
	mux.HandleFunc("GET /assets/composition-editor.js", serveCompositionEditor)
	mux.HandleFunc("POST /api/erp/voice", app.hERPVoice)
	mux.HandleFunc("POST /api/erp/chat", app.hERPChat)
	mux.HandleFunc("POST /api/erp/live-token", app.hGeminiLiveToken)

	// ── Acceso ──
	mux.HandleFunc("GET /login", app.hLoginForm)
	mux.HandleFunc("POST /login", app.hLoginSubmit)
	mux.HandleFunc("POST /logout", app.hLogout)
	mux.HandleFunc("GET /cuenta/contrasena", app.hPasswordForm)
	mux.HandleFunc("POST /cuenta/contrasena", app.hPasswordSave)

	// ── Usuarios y accesos (solo administración) ──
	mux.HandleFunc("GET /usuarios", app.hUsuariosList)
	mux.HandleFunc("POST /usuarios/nuevo", app.hUsuarioNuevo)
	mux.HandleFunc("POST /usuarios/{usuario}/estado", app.hUsuarioEstado)
	mux.HandleFunc("POST /usuarios/{usuario}/clave", app.hUsuarioClave)

	// ── Auditoría (solo administración, solo lectura) ──
	mux.HandleFunc("GET /auditoria", app.hAuditoria)

	// ── Dashboard ──
	mux.HandleFunc("GET /", app.hDashboard)

	// ── Trabajadores ──
	mux.HandleFunc("GET /trabajadores", app.hTrabajadoresList)
	mux.HandleFunc("GET /trabajadores/nuevo", app.hTrabajadorNuevoForm)
	mux.HandleFunc("POST /trabajadores/nuevo", app.hTrabajadorNuevoSave)
	mux.HandleFunc("GET /trabajadores/{id}", app.hTrabajadorDetail)
	mux.HandleFunc("GET /trabajadores/{id}/editar", app.hTrabajadorEditForm)
	mux.HandleFunc("POST /trabajadores/{id}/editar", app.hTrabajadorEditSave)
	mux.HandleFunc("POST /trabajadores/{id}/eliminar", app.hTrabajadorDelete)
	mux.HandleFunc("GET /trabajadores/{id}/permisos/nuevo", app.hWorkerPermissionForm)
	mux.HandleFunc("POST /trabajadores/{id}/permisos/nuevo", app.hWorkerPermissionSave)

	// ── Roles ──
	mux.HandleFunc("GET /roles", app.hRolesList)
	mux.HandleFunc("GET /roles/nuevo", app.hRolNuevoForm)
	mux.HandleFunc("POST /roles/nuevo", app.hRolNuevoSave)
	mux.HandleFunc("GET /roles/{id}", app.hRolDetail)
	mux.HandleFunc("GET /roles/{id}/editar", app.hRolEditForm)
	mux.HandleFunc("POST /roles/{id}/editar", app.hRolEditSave)
	mux.HandleFunc("POST /roles/{id}/eliminar", app.hRolDelete)

	// ── Reportes de incidentes ──
	mux.HandleFunc("GET /incidentes", app.hIncidentesList)
	mux.HandleFunc("GET /incidentes/nuevo", app.hIncidenteNuevoForm)
	mux.HandleFunc("POST /incidentes/nuevo", app.hIncidenteNuevoSave)
	mux.HandleFunc("GET /incidentes/{id}", app.hIncidenteDetail)
	mux.HandleFunc("GET /incidentes/{id}/editar", app.hIncidenteEditForm)
	mux.HandleFunc("POST /incidentes/{id}/editar", app.hIncidenteEditSave)
	mux.HandleFunc("POST /incidentes/{id}/eliminar", app.hIncidenteDelete)

	// ── Proveedores ──
	mux.HandleFunc("GET /proveedores", app.hProveedoresList)
	mux.HandleFunc("GET /proveedores/nuevo", app.hProveedorNuevoForm)
	mux.HandleFunc("POST /proveedores/nuevo", app.hProveedorNuevoSave)
	mux.HandleFunc("POST /proveedores/consultar-documento", app.hProveedorDocumentLookup)
	mux.HandleFunc("GET /proveedores/{id}", app.hProveedorDetail)
	mux.HandleFunc("GET /proveedores/{id}/editar", app.hProveedorEditForm)
	mux.HandleFunc("POST /proveedores/{id}/editar", app.hProveedorEditSave)
	mux.HandleFunc("POST /proveedores/{id}/eliminar", app.hProveedorDelete)

	// ── Clientes ──
	mux.HandleFunc("GET /clientes", app.hClientesList)
	mux.HandleFunc("GET /clientes/nuevo", app.hClienteNuevoForm)
	mux.HandleFunc("POST /clientes/nuevo", app.hClienteNuevoSave)
	mux.HandleFunc("GET /clientes/{id}", app.hClienteDetail)
	mux.HandleFunc("GET /clientes/{id}/editar", app.hClienteEditForm)
	mux.HandleFunc("POST /clientes/{id}/editar", app.hClienteEditSave)
	mux.HandleFunc("POST /clientes/{id}/eliminar", app.hClienteDelete)

	// ── Productos ──
	mux.HandleFunc("GET /productos", app.hProductosList)
	mux.HandleFunc("GET /stock-productos", app.hStockProductos)
	mux.HandleFunc("GET /productos/nuevo", app.hProductoNuevoForm)
	mux.HandleFunc("POST /productos/nuevo", app.hProductoNuevoSave)
	mux.HandleFunc("GET /productos/{id}", app.hProductoDetail)
	mux.HandleFunc("GET /productos/{id}/editar", app.hProductoEditForm)
	mux.HandleFunc("POST /productos/{id}/editar", app.hProductoEditSave)
	mux.HandleFunc("POST /productos/{id}/eliminar", app.hProductoDelete)
	mux.HandleFunc("GET /productos/{id}/publicar", app.hProductoPublicarForm)
	mux.HandleFunc("POST /productos/{id}/publicar", app.hProductoPublicarSave)
	mux.HandleFunc("POST /productos/{id}/quitar-web", app.hProductoQuitarWeb)

	// ── Pedidos ──
	mux.HandleFunc("GET /pedidos", app.hPedidosList)
	mux.HandleFunc("GET /pedidos/nuevo", app.hPedidoNuevoForm)
	mux.HandleFunc("POST /pedidos/nuevo", app.hPedidoNuevoSave)
	mux.HandleFunc("GET /pedidos/{id}", app.hPedidoDetail)
	mux.HandleFunc("GET /pedidos/{id}/editar", app.hPedidoEditForm)
	mux.HandleFunc("POST /pedidos/{id}/editar", app.hPedidoEditSave)
	mux.HandleFunc("POST /pedidos/{id}/eliminar", app.hPedidoDelete)
	mux.HandleFunc("POST /pedidos/{id}/estado-web", app.hWebPedidoEstado)

	// ── Lotes ──
	mux.HandleFunc("GET /lotes", app.hLotesList)
	mux.HandleFunc("GET /lotes/nuevo", app.hLoteNuevoForm)
	mux.HandleFunc("POST /lotes/nuevo", app.hLoteNuevoSave)
	mux.HandleFunc("GET /lotes/{id}", app.hLoteDetail)
	mux.HandleFunc("GET /lotes/{id}/editar", app.hLoteEditForm)
	mux.HandleFunc("POST /lotes/{id}/editar", app.hLoteEditSave)
	mux.HandleFunc("POST /lotes/{id}/eliminar", app.hLoteDelete)

	// ── Compras ──
	mux.HandleFunc("GET /compras/hilos", app.hCompraHilos)
	mux.HandleFunc("GET /inventario", app.hInventario)
	mux.HandleFunc("GET /inventario/{id}", app.hHiloDetail)
	mux.HandleFunc("POST /inventario/lotes/{id}/salida", app.hHiloSalida)
	mux.HandleFunc("POST /compras/{id}/materias", app.hCompraMateriaAdd)
	mux.HandleFunc("GET /compras/{id}/materias", app.hCompraMateriaForm)
	mux.HandleFunc("POST /compras/{id}/recibir/{item}", app.hCompraMateriaReceive)
	mux.HandleFunc("GET /compras", app.hComprasList)
	mux.HandleFunc("GET /compras/nuevo", app.hCompraNuevoForm)
	mux.HandleFunc("POST /compras/nuevo", app.hCompraNuevoSave)
	mux.HandleFunc("GET /compras/{id}", app.hCompraDetail)
	mux.HandleFunc("GET /compras/{id}/editar", app.hCompraEditForm)
	mux.HandleFunc("POST /compras/{id}/editar", app.hCompraEditSave)
	mux.HandleFunc("POST /compras/{id}/eliminar", app.hCompraDelete)

	// ── Pagos ──
	mux.HandleFunc("GET /pagos", app.hPagosList)
	mux.HandleFunc("GET /pagos/nuevo", app.hPagoNuevoForm)
	mux.HandleFunc("POST /pagos/nuevo", app.hPagoNuevoSave)
	mux.HandleFunc("GET /pagos/{id}", app.hPagoDetail)
	mux.HandleFunc("GET /pagos/{id}/editar", app.hPagoEditForm)
	mux.HandleFunc("POST /pagos/{id}/editar", app.hPagoEditSave)
	mux.HandleFunc("POST /pagos/{id}/eliminar", app.hPagoDelete)

	port := os.Getenv("PORT")
	if port == "" {
		port = "5000"
	}
	log.Printf("Servidor corriendo en http://localhost:%s", port)
	host := os.Getenv("ERP_BIND_HOST")
	if host == "" {
		host = "127.0.0.1"
	}
	if service != "" && host != "127.0.0.1" && host != "::1" && !(host == "0.0.0.0" && os.Getenv("SOA_ALLOW_PRIVATE_BIND") == "true") {
		log.Fatal("Los servicios SOA internos solo pueden escuchar en loopback o en la red privada autorizada")
	}
	handler := soaServiceHandler(service, os.Getenv("SOA_INTERNAL_TOKEN"), app.auditMutations(mux))
	// En modo SOA el portero es el ESB; el monolito se protege a sí mismo.
	if service == "" {
		handler = erpAuthGate(handler)
	}
	server := &http.Server{Addr: net.JoinHostPort(host, port), Handler: handler, ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 30 * time.Second, WriteTimeout: 45 * time.Second, IdleTimeout: 60 * time.Second}
	if err := server.ListenAndServe(); err != nil {
		log.Fatal(err)
	}
}

func runSOAOrchestrator() error {
	token := os.Getenv("SOA_INTERNAL_TOKEN")
	services, err := newSOAServiceClient("orquestador", os.Getenv("SOA_ESB_URL"), token)
	if err != nil {
		return err
	}
	port := os.Getenv("PORT")
	if port == "" {
		port = soaPorts["orquestador"]
	}
	addr, err := soaListenAddress(port)
	if err != nil {
		return err
	}
	log.Printf("Orquestador de negocio en %s; dependencias vía ESB", addr)
	server := &http.Server{Addr: addr, Handler: newSOAOrchestratorHandler(token, services), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 15 * time.Second, WriteTimeout: 20 * time.Second, IdleTimeout: 60 * time.Second}
	return server.ListenAndServe()
}
