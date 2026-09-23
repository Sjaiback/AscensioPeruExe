package handlers

import "net/http"

// Exported wrappers so cmd/api can register the internal handlers.

func (a *App) DollarCtx(w http.ResponseWriter, r *http.Request) *Ctx {
	return a.dollarCtx(w, r)
}

func (a *App) HandleAPIProducts(c *Ctx)        { a.handleAPIProducts(c) }
func (a *App) HandleAPIProduct(c *Ctx)         { a.handleAPIProduct(c, c.R.PathValue("slug")) }
func (a *App) HandleAPISession(c *Ctx)         { a.handleAPISession(c) }
func (a *App) HandleAPILogin(c *Ctx)           { a.handleAPILogin(c) }
func (a *App) HandleAPILogout(c *Ctx)          { a.handleAPILogout(c) }
func (a *App) HandleAPICart(c *Ctx)            { a.handleAPICart(c) }
func (a *App) HandleAPIForgotPassword(c *Ctx)  { a.handleAPIForgotPassword(c) }
func (a *App) HandleAPIVerifyResetCode(c *Ctx) { a.handleAPIVerifyResetCode(c) }
func (a *App) HandleAPIResetPassword(c *Ctx)   { a.handleAPIResetPassword(c) }