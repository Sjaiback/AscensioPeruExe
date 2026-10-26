package handlers

import (
	"ascencio/backend/internal/store"
	"encoding/json"
	"errors"
	"net/http"
)

func (a *App) HandleAPIAddresses(c *Ctx) {
	a.apiHeaders(c)
	if c.R.Method == http.MethodOptions {
		c.W.WriteHeader(http.StatusNoContent)
		return
	}
	if c.Customer == nil {
		a.writeAPI(c.W, 401, map[string]string{"error": "Inicia sesión para ver tus direcciones."})
		return
	}
	if c.R.Method == http.MethodGet {
		addresses, err := a.Store.CustomerAddresses(c.R.Context(), c.Customer.ID)
		if err != nil {
			a.writeAPI(c.W, 500, map[string]string{"error": "No pudimos cargar tus direcciones."})
			return
		}
		a.writeAPI(c.W, 200, map[string]any{"addresses": addresses})
		return
	}
	var input struct {
		store.DeliveryAddress
		CSRF string `json:"csrf"`
	}
	c.R.Body = http.MaxBytesReader(c.W, c.R.Body, 8192)
	if json.NewDecoder(c.R.Body).Decode(&input) != nil {
		a.writeAPI(c.W, 400, map[string]string{"error": "Solicitud inválida."})
		return
	}
	if !csrfFromBody(c, input.CSRF) {
		a.writeAPI(c.W, 403, map[string]string{"error": "La sesión caducó. Recarga la página."})
		return
	}
	if c.R.Method == http.MethodDelete {
		if err := a.Store.DeleteCustomerAddress(c.R.Context(), c.Customer.ID, input.ID); err != nil {
			status := 500
			if errors.Is(err, store.ErrNotFound) {
				status = 404
			}
			a.writeAPI(c.W, status, map[string]string{"error": "No se pudo eliminar la dirección."})
			return
		}
		a.writeAPI(c.W, 200, map[string]bool{"ok": true})
		return
	}
	if c.R.Method == http.MethodPost {
		input.ID = 0
	} else if c.R.Method != http.MethodPut {
		a.writeAPI(c.W, 405, map[string]string{"error": "Método no permitido."})
		return
	}
	if c.R.Method == http.MethodPut && input.ID <= 0 {
		a.writeAPI(c.W, 422, map[string]string{"error": "Selecciona una dirección."})
		return
	}
	if err := input.DeliveryAddress.Validate(); err != nil {
		a.writeAPI(c.W, 422, map[string]string{"error": err.Error()})
		return
	}
	address, err := a.Store.SaveCustomerAddress(c.R.Context(), c.Customer.ID, input.DeliveryAddress)
	if err != nil {
		status := 500
		message := "No pudimos guardar la dirección."
		if errors.Is(err, store.ErrNotFound) {
			status = 404
		} else if err.Error() == "Puedes guardar hasta 20 direcciones." {
			status = 422
			message = err.Error()
		}
		a.writeAPI(c.W, status, map[string]string{"error": message})
		return
	}
	a.writeAPI(c.W, 200, map[string]any{"address": address})
}
