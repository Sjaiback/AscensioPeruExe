package handlers

import (
    "testing"
    "ascencio/backend/internal/store"
)

func TestB2CProfileValidation(t *testing.T) {
    customer:=store.Customer{FirstName:" Ana ",LastName:" Ascencio ",Country:"pe",DocumentType:"dni",DocumentNumber:"12345678"}
    if err:=validateB2CProfile(&customer);err!=nil { t.Fatal(err) }
    if customer.Name!="Ana Ascencio" || !customer.ProfileComplete() { t.Fatal("Identidad incompleta") }
    customer.City="Lima"
    if err:=validateB2CProfile(&customer);err!=nil { t.Fatal("La ciudad no debe exigir dirección:",err) }
    customer.DocumentType="RUC"
    if validateB2CProfile(&customer)==nil { t.Fatal("RUC aceptado en B2C") }
    customer.DocumentType="DNI";customer.DocumentNumber="123"
    if validateB2CProfile(&customer)==nil { t.Fatal("DNI incompleto aceptado") }
    customer.DocumentNumber="12345678";customer.LastName=""
    if validateB2CProfile(&customer)==nil { t.Fatal("Apellidos vacíos aceptados") }
}
