package handlers

import (
	"encoding/json"
	"log"
	"net/http"
	"regexp"
	"strings"

	"golang.org/x/crypto/bcrypt"

	"ascencio/backend/internal/session"
	"ascencio/backend/internal/store"
)

// ---- registro (POST /api/v1/auth/register) ---------------------------------------

func (a *App) HandleAPIRegister(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	if c.Customer != nil {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Ya iniciaste sesión."})
		return
	}
	var input struct {
		FirstName      string `json:"firstName"`
		LastName       string `json:"lastName"`
		Name           string `json:"name"`
		Email          string `json:"email"`
		Country        string `json:"country"`
		DocumentType   string `json:"documentType"`
		DocumentNumber string `json:"documentNumber"`
		Phone          string `json:"phone"`
		Password       string `json:"password"`
		Password2      string `json:"password2"`
		AcceptTerms    bool   `json:"acceptTerms"`
		CSRF           string `json:"csrf"`
	}
	if err := json.NewDecoder(c.R.Body).Decode(&input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	name := strings.TrimSpace(input.Name)
	email := strings.ToLower(strings.TrimSpace(input.Email))
	country := strings.ToUpper(strings.TrimSpace(input.Country))
	password := input.Password
	document := strings.ToUpper(strings.TrimSpace(input.DocumentNumber))

	var errors []string
	profile := store.Customer{FirstName: input.FirstName, LastName: input.LastName, DocumentType: input.DocumentType, DocumentNumber: document, Country: country, Phone: input.Phone}
	if err := validateB2CProfile(&profile); err != nil {
		errors = append(errors, err.Error())
	} else {
		name = profile.Name
	}
	if utf8Len(name) < 3 || utf8Len(name) > 180 {
		errors = append(errors, "Ingresa tu nombre completo.")
	}
	if !validEmail(email) {
		errors = append(errors, "Ingresa un correo válido.")
	}
	if ok, _ := regexp.MatchString(`^[A-Z]{2}$`, country); !ok {
		errors = append(errors, "El país debe usar un código ISO de dos letras.")
	}
	if utf8Len(password) < 8 || utf8Len(password) > 72 {
		errors = append(errors, "La contraseña debe tener entre 8 y 72 caracteres.")
	} else if password != input.Password2 {
		errors = append(errors, "Las contraseñas no coinciden.")
	}
	if !input.AcceptTerms {
		errors = append(errors, "Debes aceptar los términos y la política de privacidad.")
	}
	if len(errors) > 0 {
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]any{"error": strings.Join(errors, " ")})
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No pudimos procesar tu registro. Inténtalo nuevamente."})
		return
	}
	phone := strings.TrimSpace(input.Phone)
	if phone == "" && input.DocumentType != "" {
		phone = ""
	}
	id, status, err := a.Store.CreateCustomer(c.R.Context(), store.Customer{
		FirstName:      profile.FirstName,
		LastName:       profile.LastName,
		DocumentType:   profile.DocumentType,
		Name:           name,
		Email:          email,
		Country:        country,
		Phone:          phone,
		DocumentNumber: document,
		PasswordHash:   string(hash),
		PreferredLang:  c.Locale,
		InternalNotes:  "Web: revisar acceso al catálogo en el admin.",
	})
	if err != nil {
		if status == "exists" {
			a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Ya existe una cuenta con este correo. Inicia sesión."})
			return
		}
		log.Printf("[register] %v", err)
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No pudimos registrar tu cuenta. Inténtalo nuevamente."})
		return
	}
	c.SES.SetCustomerID(id)
	c.SES.Save(c.W)
	a.writeAPI(c.W, http.StatusOK, map[string]any{
		"authenticated": true,
		"customer": map[string]any{
			"id": id, "name": name, "email": email, "country": country,
		},
		"csrf": c.SES.CSRF(),
	})
}

// ---- checkout (POST /api/v1/checkout) -------------------------------------------------

func (a *App) HandleAPICheckout(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	if c.International {
		a.writeAPI(c.W, http.StatusForbidden, map[string]string{"error": exportOnlyText(c.Locale)})
		return
	}
	if c.Customer != nil && !c.Customer.ProfileComplete() {
		a.writeAPI(c.W, 422, map[string]string{"error": "Completa tus datos personales antes de comprar."})
		return
	}
	var input struct {
		BuyerName   string `json:"buyerName"`
		CheckoutKey string `json:"checkoutKey"`
		Items       []struct {
			Slug     string `json:"slug"`
			Quantity int    `json:"quantity"`
			Color    string `json:"color"`
			Size     string `json:"size"`
		} `json:"items"`
		BuyerEmail     string                 `json:"buyerEmail"`
		BuyerPhone     string                 `json:"buyerPhone"`
		DocumentNumber string                 `json:"documentNumber"`
		DocumentType   string                 `json:"documentType"`
		Region         string                 `json:"region"`
		City           string                 `json:"city"`
		Address        string                 `json:"address"`
		ShippingAgency string                 `json:"shippingAgency"`
		DeliveryMethod string                 `json:"deliveryMethod"`
		AddressID      int64                  `json:"addressId"`
		AddressDetails *store.DeliveryAddress `json:"addressDetails"`
		RecipientType  string                 `json:"recipientType"`
		PaymentMethod  string                 `json:"paymentMethod"`
		CustomerNotes  string                 `json:"customerNotes"`
		AcceptTerms    bool                   `json:"acceptTerms"`
		CSRF           string                 `json:"csrf"`
	}
	if err := json.NewDecoder(c.R.Body).Decode(&input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	cart := c.SES.Cart()
	selections := map[string][]store.ItemSelection{}
	if input.Items != nil {
		if len(input.Items) == 0 || len(input.Items) > 40 {
			a.writeAPI(c.W, 422, map[string]string{"error": "Revisa las prendas del carrito."})
			return
		}
		cart = map[string]int{}
		for _, item := range input.Items {
			if item.Quantity < 1 || item.Quantity > 20 || item.Slug != cleanSlug(item.Slug) {
				a.writeAPI(c.W, 422, map[string]string{"error": "Cantidad o producto inválido."})
				return
			}
			p, err := a.productBySlug(c, item.Slug)
			if err != nil {
				a.writeAPI(c.W, 422, map[string]string{"error": "Una prenda ya no está disponible."})
				return
			}
			product := apiProductFrom(p)
			validColor := false
			for _, color := range product.Colors {
				if color.Name == item.Color {
					validColor = true
				}
			}
			if !validColor || !containsString(product.Sizes, item.Size) {
				a.writeAPI(c.W, 422, map[string]string{"error": "Revisa el color y la talla seleccionados."})
				return
			}
			cart[item.Slug] += item.Quantity
			if cart[item.Slug] > 20 {
				a.writeAPI(c.W, 422, map[string]string{"error": "Máximo 20 unidades por prenda."})
				return
			}
			selections[item.Slug] = append(selections[item.Slug], store.ItemSelection{Quantity: item.Quantity, Color: item.Color, Size: item.Size})
		}
	}
	if c.Customer != nil {
		input.BuyerEmail = c.Customer.Email
	}
	var errors []string
	get := func(v string) string { return strings.TrimSpace(v) }
	if input.RecipientType == "self" {
		if c.Customer == nil {
			errors = append(errors, "Inicia sesión para usar tus datos.")
		} else {
			input.BuyerName = c.Customer.Name
			input.BuyerPhone = c.Customer.Phone
			input.DocumentNumber = c.Customer.DocumentNumber
			input.DocumentType = c.Customer.DocumentType
		}
	} else if input.RecipientType != "" && input.RecipientType != "other" {
		errors = append(errors, "Selecciona quién recibe el pedido.")
	}
	switch input.DeliveryMethod {
	case "pickup":
		input.Region, input.City, input.Address = "Junín", "Huancayo", "Recojo en tienda · Taller Ascencio, Huancayo"
		input.ShippingAgency = "Recojo en tienda"
	case "delivery":
		input.ShippingAgency = "Envío a domicilio"
		var selected *store.DeliveryAddress
		if input.AddressID > 0 {
			if c.Customer == nil {
				a.writeAPI(c.W, 401, map[string]string{"error": "Inicia sesión para usar una dirección guardada."})
				return
			}
			address, err := a.Store.CustomerAddress(c.R.Context(), c.Customer.ID, input.AddressID)
			if err != nil {
				a.writeAPI(c.W, 422, map[string]string{"error": "La dirección seleccionada ya no está disponible. Elige otra."})
				return
			}
			selected = &address
		} else if input.AddressDetails != nil {
			selected = input.AddressDetails
		}
		if selected != nil {
			if err := selected.Validate(); err != nil {
				a.writeAPI(c.W, 422, map[string]string{"error": err.Error()})
				return
			}
			input.Region, input.City, input.Address = selected.Region, selected.City, selected.FullAddress()
			if selected.Reference != "" {
				input.CustomerNotes = "Referencia: " + selected.Reference + "\n" + input.CustomerNotes
			}
		}
	case "": // Compatibility with the existing server-rendered checkout.
	default:
		errors = append(errors, "Selecciona un tipo de entrega válido.")
	}

	required := []string{input.BuyerName, input.BuyerEmail, input.BuyerPhone, input.DocumentNumber, input.Region, input.City, input.Address, input.ShippingAgency, input.PaymentMethod}
	for _, field := range required {
		if get(field) == "" {
			errors = append(errors, "Completa todos los datos obligatorios.")
			break
		}
	}
	if !validEmail(get(input.BuyerEmail)) {
		errors = append(errors, "Ingresa un correo válido.")
	}
	if utf8Len(get(input.BuyerName)) < 3 || utf8Len(get(input.BuyerName)) > 180 {
		errors = append(errors, "Revisa el nombre del comprador.")
	}
	if utf8Len(get(input.BuyerPhone)) < 6 || utf8Len(get(input.BuyerPhone)) > 30 {
		errors = append(errors, "Ingresa un teléfono válido.")
	}
	if utf8Len(get(input.DocumentNumber)) < 4 || utf8Len(get(input.DocumentNumber)) > 30 {
		errors = append(errors, "Ingresa un documento válido.")
	}
	if input.DocumentType != "" {
		profile := store.Customer{FirstName: "Cliente", LastName: "Web", Country: "PE", DocumentType: input.DocumentType, DocumentNumber: input.DocumentNumber}
		if err := validateB2CProfile(&profile); err != nil {
			errors = append(errors, err.Error())
		}
	}
	if input.DeliveryMethod == "" && !containsString(a.CFG.ShippingAgencies, get(input.ShippingAgency)) {
		errors = append(errors, "Selecciona una agencia válida.")
	}
	if _, ok := a.CFG.PaymentMethods[get(input.PaymentMethod)]; !ok {
		errors = append(errors, "Selecciona un método de pago válido.")
	}
	if !input.AcceptTerms {
		errors = append(errors, "Debes aceptar los términos de compra y privacidad.")
	}
	if len(cart) == 0 {
		errors = append(errors, "Tu carrito está vacío.")
	}
	errors = dedupeStrings(errors)
	if len(errors) > 0 {
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]any{"error": strings.Join(errors, " ")})
		return
	}

	buyer := store.Buyer{
		Selections:     selections,
		CheckoutKey:    strings.TrimSpace(input.CheckoutKey),
		BuyerName:      get(input.BuyerName),
		BuyerEmail:     strings.ToLower(get(input.BuyerEmail)),
		BuyerPhone:     get(input.BuyerPhone),
		DocumentNumber: get(input.DocumentNumber),
		Region:         get(input.Region),
		City:           get(input.City),
		Address:        get(input.Address),
		ShippingAgency: get(input.ShippingAgency),
		DeliveryMethod: input.DeliveryMethod,
		PaymentMethod:  get(input.PaymentMethod),
		CustomerNotes:  strings.TrimSpace(input.CustomerNotes),
	}
	order, err := a.Store.CreateCheckoutOrder(c.R.Context(), cart, "PE", buyer, clientIP(c.R), c.R.Header.Get("User-Agent"), a.customerAuthorized(c), c.Locale)
	if err != nil {
		log.Printf("[checkout] %v", err)
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]string{"error": err.Error()})
		return
	}
	c.SES.ClearCart()
	c.SES.SetLastOrder(&session.LastOrder{
		Code:           order.OrderCode,
		Email:          buyer.BuyerEmail,
		Amount:         order.Amount,
		Payment:        payLabel(a.CFG.PaymentMethods, buyer.PaymentMethod),
		EmailSimulated: !a.CFG.BrevoConfigured() && (!a.CFG.SMTPEnabled || a.CFG.SMTPHost == "" || a.CFG.SMTPUser == "" || a.CFG.SMTPPass == ""),
	})
	go a.sendOrderMail(buyer, order)
	c.SES.Save(c.W)
	a.writeAPI(c.W, http.StatusOK, map[string]any{
		"ok": true,
		"order": map[string]any{
			"code":           order.OrderCode,
			"email":          buyer.BuyerEmail,
			"amount":         order.Amount,
			"payment":        payLabel(a.CFG.PaymentMethods, buyer.PaymentMethod),
			"emailSimulated": !a.CFG.BrevoConfigured() && (!a.CFG.SMTPEnabled || a.CFG.SMTPHost == "" || a.CFG.SMTPUser == "" || a.CFG.SMTPPass == ""),
		},
	})
}

// ---- confirmación de pedido (GET /api/v1/order-confirmation) -------------------------

func (a *App) HandleAPIOrderConfirmation(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	lo := c.SES.LastOrder()
	if lo == nil {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "Sin pedido reciente."})
		return
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{
		"code": lo.Code, "email": lo.Email, "amount": lo.Amount, "payment": lo.Payment, "emailSimulated": lo.EmailSimulated,
	})
}

// ---- cotización de exportación (POST /api/v1/export-quote) ---------------------------

func (a *App) HandleAPIExportQuote(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	var input struct {
		Slug              string `json:"slug"`
		CompanyName       string `json:"companyName"`
		ContactName       string `json:"contactName"`
		Email             string `json:"email"`
		Phone             string `json:"phone"`
		Country           string `json:"country"`
		City              string `json:"city"`
		Quantity          string `json:"quantity"`
		PreferredIncoterm string `json:"preferredIncoterm"`
		DestinationPlace  string `json:"destinationPlace"`
		Message           string `json:"message"`
		CSRF              string `json:"csrf"`
	}
	if err := json.NewDecoder(c.R.Body).Decode(&input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	get := func(v string) string { return strings.TrimSpace(v) }

	var p *store.Product
	var minQty int
	slug := cleanSlug(input.Slug)
	if slug != "" {
		var err error
		p, err = a.productBySlug(c, slug)
		if err != nil || !p.ExportEnabled {
			a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]string{"error": "Ese producto no está disponible para exportación."})
			return
		}
		minQty = p.MinimumOrderQty
	}

	company := get(input.CompanyName)
	contact := get(input.ContactName)
	email := strings.ToLower(get(input.Email))
	phone := get(input.Phone)
	country := strings.ToUpper(get(input.Country))
	city := get(input.City)
	quantity := get(input.Quantity)
	incoterm := get(input.PreferredIncoterm)
	destination := get(input.DestinationPlace)
	message := get(input.Message)

	var errors []string
	if utf8Len(company) < 2 || utf8Len(company) > 200 {
		errors = append(errors, "Ingresa el nombre de tu empresa.")
	}
	if utf8Len(contact) < 3 || utf8Len(contact) > 180 {
		errors = append(errors, "Ingresa el nombre de contacto.")
	}
	if !validEmail(email) {
		errors = append(errors, "Ingresa un correo válido.")
	}
	if utf8Len(phone) < 6 || utf8Len(phone) > 30 {
		errors = append(errors, "Ingresa un teléfono de contacto.")
	}
	if ok, _ := regexp.MatchString(`^[A-Z]{2}$`, country); !ok {
		errors = append(errors, "El país debe usar un código ISO de dos letras.")
	}
	if utf8Len(city) < 2 || utf8Len(city) > 100 {
		errors = append(errors, "Ingresa la ciudad de destino.")
	}
	if q, err := parseInt(quantity); err != nil || q < minQty || q > 1000000 {
		if minQty > 0 {
			errors = append(errors, "Cantidad inválida.")
		}
	}
	if utf8Len(destination) < 2 || utf8Len(destination) > 180 {
		errors = append(errors, "Ingresa el puerto o punto de entrega.")
	}
	if utf8Len(message) < 10 {
		errors = append(errors, "Describe brevemente tu requerimiento (mínimo 10 caracteres).")
	}
	errors = dedupeStrings(errors)
	if len(errors) > 0 {
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]any{"error": strings.Join(errors, " ")})
		return
	}

	var productID any
	if p != nil {
		productID = p.ID
	}
	_, err := a.Store.InsertExportInquiry(c.R.Context(), map[string]any{
		"inquiry_code": exportCode(),
		"product_id":   productID,
		"product_slug": func() any {
			if slug != "" {
				return slug
			}
			return nil
		}(),
		"product_name": func() any {
			if p != nil {
				return p.Name
			}
			return nil
		}(),
		"company_name":       company,
		"contact_name":       contact,
		"email":              email,
		"phone":              phone,
		"country":            country,
		"city":               city,
		"quantity":           quantity,
		"preferred_incoterm": incoterm,
		"destination_place":  destination,
		"message":            message,
		"ip_address":         clientIP(c.R),
	})
	if err != nil {
		log.Printf("[export] %v", err)
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No pudimos guardar tu solicitud. Inténtalo nuevamente."})
		return
	}
	go a.mailAdmin("Solicitud de cotización EXP", "Empresa: "+company+"<br>Contacto: "+contact+" ("+email+")<br>Cantidad: "+quantity+"<br>Incoterm: "+incoterm+"<br>Destino: "+destination+", "+country+"<br><br>"+strings.ReplaceAll(message, "\n", "<br>"))
	a.writeAPI(c.W, http.StatusOK, map[string]any{"ok": true})
}

// ---- libro de reclamaciones (POST /api/v1/claims + GET /api/v1/claim-confirmation) ---

func (a *App) HandleAPIClaims(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.R.Method != http.MethodPost {
		a.writeAPI(c.W, http.StatusMethodNotAllowed, map[string]string{"error": "Método no permitido."})
		return
	}
	var input struct {
		ConsumerName      string `json:"consumerName"`
		DocumentType      string `json:"documentType"`
		DocumentNumber    string `json:"documentNumber"`
		Email             string `json:"email"`
		Phone             string `json:"phone"`
		Address           string `json:"address"`
		OrderCode         string `json:"orderCode"`
		Amount            string `json:"amount"`
		ItemType          string `json:"itemType"`
		ItemDescription   string `json:"itemDescription"`
		MinorGuardian     string `json:"minorGuardian"`
		PreferredResponse string `json:"preferredResponse"`
		Description       string `json:"description"`
		Request           string `json:"request"`
		AcceptTerms       bool   `json:"acceptTerms"`
		CSRF              string `json:"csrf"`
	}
	if err := json.NewDecoder(c.R.Body).Decode(&input); err != nil {
		a.writeAPI(c.W, http.StatusBadRequest, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, http.StatusConflict, map[string]string{"error": "Token de seguridad inválido."})
		return
	}
	get := func(v string) string { return strings.TrimSpace(v) }

	consumer := get(input.ConsumerName)
	docType := strings.ToUpper(get(input.DocumentType))
	docNumber := strings.ToUpper(get(input.DocumentNumber))
	email := strings.ToLower(get(input.Email))
	phone := get(input.Phone)
	address := get(input.Address)
	orderCode := strings.ToUpper(get(input.OrderCode))
	amount := get(input.Amount)
	itemType := get(input.ItemType)
	itemDescription := get(input.ItemDescription)
	guardian := get(input.MinorGuardian)
	preferred := get(input.PreferredResponse)
	description := get(input.Description)
	request := get(input.Request)
	claimType := "reclamo"

	var errors []string
	if utf8Len(consumer) < 3 || utf8Len(consumer) > 180 {
		errors = append(errors, "Ingresa el nombre del consumidor.")
	}
	if !containsString([]string{"DNI", "CE", "RUC", "PASSPORT"}, docType) {
		errors = append(errors, "Selecciona un tipo de documento.")
	}
	if ok, _ := regexp.MatchString(`^[A-Z0-9-]{6,20}$`, docNumber); !ok {
		errors = append(errors, "Ingresa un número de documento válido.")
	}
	if !validEmail(email) {
		errors = append(errors, "Ingresa un correo válido.")
	}
	if utf8Len(phone) < 6 || utf8Len(phone) > 30 {
		errors = append(errors, "Ingresa un teléfono válido.")
	}
	if amount != "" {
		if _, err := parseMoney(amount); err != nil {
			errors = append(errors, "El monto reclamado no es válido.")
		}
	}
	if !containsString([]string{"producto", "servicio"}, itemType) {
		errors = append(errors, "Indica si se trata de un producto o servicio.")
	}
	if utf8Len(itemDescription) < 10 {
		errors = append(errors, "Detalla el producto o servicio (mínimo 10 caracteres).")
	}
	if utf8Len(description) < 10 {
		errors = append(errors, "Describe el problema (mínimo 10 caracteres).")
	}
	if utf8Len(request) < 10 {
		errors = append(errors, "Indica qué pides (pedido concreto, mínimo 10 caracteres).")
	}
	if !input.AcceptTerms {
		errors = append(errors, "Debes aceptar los términos del libro de reclamaciones.")
	}
	errors = dedupeStrings(errors)
	if len(errors) > 0 {
		a.writeAPI(c.W, http.StatusUnprocessableEntity, map[string]any{"error": strings.Join(errors, " ")})
		return
	}

	code := claimCode()
	var amountVal any
	if amount != "" {
		if m, perr := parseMoney(amount); perr == nil {
			amountVal = m
		}
	}
	_, err := a.Store.InsertClaim(c.R.Context(), map[string]any{
		"claim_code":         code,
		"claim_type":         claimType,
		"consumer_name":      consumer,
		"document_type":      docType,
		"document_number":    docNumber,
		"email":              email,
		"phone":              phone,
		"address":            address,
		"order_code":         orderCode,
		"amount":             amountVal,
		"item_type":          itemType,
		"item_description":   itemDescription,
		"minor_guardian":     guardian,
		"preferred_response": preferred,
		"description":        description,
		"request":            request,
		"status":             "registrado",
		"ip_address":         clientIP(c.R),
	})
	if err != nil {
		log.Printf("[claims] %v", err)
		a.writeAPI(c.W, http.StatusInternalServerError, map[string]string{"error": "No pudimos registrar tu reclamación. Inténtalo nuevamente."})
		return
	}
	c.SES.SetClaim(code, false)
	c.SES.Save(c.W)
	go a.mailAdmin("Libro de reclamaciones "+code, "Reclamación <b>"+code+"</b><br>Consumidor: "+consumer+" ("+docType+": "+docNumber+")<br>Correo: "+email+"<br><br>"+strings.ReplaceAll(description, "\n", "<br>"))
	a.writeAPI(c.W, http.StatusOK, map[string]any{"ok": true, "code": code})
}

func (a *App) HandleAPIClaimConfirmation(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	code, _ := c.SES.Claim()
	if code == "" {
		a.writeAPI(c.W, http.StatusNotFound, map[string]string{"error": "Sin reclamación reciente."})
		return
	}
	a.writeAPI(c.W, http.StatusOK, map[string]any{"code": code})
}
