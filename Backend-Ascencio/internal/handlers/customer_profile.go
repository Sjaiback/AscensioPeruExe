package handlers

import (
    "encoding/json"
    "fmt"
    "net/http"
    "regexp"
    "strings"

    "ascencio/backend/internal/store"
)

func validateB2CProfile(customer *store.Customer) error {
    customer.FirstName=strings.TrimSpace(customer.FirstName)
    customer.LastName=strings.TrimSpace(customer.LastName)
    customer.Country=strings.ToUpper(strings.TrimSpace(customer.Country))
    customer.DocumentType=strings.ToUpper(strings.TrimSpace(customer.DocumentType))
    customer.DocumentNumber=strings.TrimSpace(customer.DocumentNumber)
    customer.Phone=strings.TrimSpace(customer.Phone)
    customer.City=strings.TrimSpace(customer.City)
    customer.Address=strings.TrimSpace(customer.Address)
    if utf8Len(customer.FirstName)<1 || utf8Len(customer.LastName)<1 || utf8Len(customer.FirstName)+utf8Len(customer.LastName)>179 { return fmt.Errorf("Completa tus nombres y apellidos (máximo 179 caracteres).") }
    if !regexp.MustCompile(`^[A-Z]{2}$`).MatchString(customer.Country) { return fmt.Errorf("Selecciona un país válido.") }
    switch customer.DocumentType {
    case "DNI": if !regexp.MustCompile(`^[0-9]{8}$`).MatchString(customer.DocumentNumber) { return fmt.Errorf("El DNI debe tener 8 dígitos.") }
    case "CE","PASAPORTE","OTRO": if !regexp.MustCompile(`^[A-Za-z0-9-]{4,30}$`).MatchString(customer.DocumentNumber) { return fmt.Errorf("Ingresa un documento personal válido (4 a 30 caracteres).") }
    default: return fmt.Errorf("Selecciona DNI, carné de extranjería, pasaporte u otro documento personal; no RUC.")
    }
    if utf8Len(customer.Phone)>60 || utf8Len(customer.City)>120 || utf8Len(customer.Address)>500 { return fmt.Errorf("El teléfono, ciudad o dirección excede el máximo permitido.") }
    customer.Name=customer.FirstName+" "+customer.LastName
    return nil
}

func (a *App) HandleAPICompleteProfile(c *Ctx) {
    a.apiHeaders(c)
    if c.R.Method==http.MethodOptions { c.W.WriteHeader(http.StatusNoContent);return }
    if c.Customer==nil { a.writeAPI(c.W,401,map[string]string{"error":"Inicia sesión para completar tus datos."});return }
    var input struct {
        FirstName string `json:"firstName"`
        LastName string `json:"lastName"`
        DocumentType string `json:"documentType"`
        DocumentNumber string `json:"documentNumber"`
        Country string `json:"country"`
        Phone string `json:"phone"`
        City string `json:"city"`
        Address *string `json:"address"`
        CSRF string `json:"csrf"`
    }
    c.R.Body=http.MaxBytesReader(c.W,c.R.Body,8192)
    if json.NewDecoder(c.R.Body).Decode(&input)!=nil { a.writeAPI(c.W,400,map[string]string{"error":"Solicitud inválida."});return }
    if !csrfFromBody(c,input.CSRF) { a.writeAPI(c.W,403,map[string]string{"error":"La sesión caducó. Recarga la página."});return }
    customer:=*c.Customer
    customer.FirstName=input.FirstName;customer.LastName=input.LastName;customer.DocumentType=input.DocumentType;customer.DocumentNumber=input.DocumentNumber;customer.Country=input.Country;customer.Phone=input.Phone;customer.City=input.City
    if input.Address!=nil { customer.Address=*input.Address }
    if err:=validateB2CProfile(&customer);err!=nil { a.writeAPI(c.W,422,map[string]string{"error":err.Error()});return }
    if err:=a.Store.CompleteCustomerProfile(c.R.Context(),customer);err!=nil { a.writeAPI(c.W,500,map[string]string{"error":"No se pudieron guardar tus datos."});return }
    a.writeAPI(c.W,200,map[string]any{"authenticated":true,"customer":apiCustomerFrom(&customer),"csrf":c.SES.CSRF(),"crmSync":"queued"})
}
