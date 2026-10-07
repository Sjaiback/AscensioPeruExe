package handlers

import (
    "crypto/subtle"
    "fmt"
    "log"
    "net/http"
    "strings"
    "sync"
    "time"
    "ascencio/backend/internal/mailer"
    "ascencio/backend/internal/providers"
    "ascencio/backend/internal/session"
    "ascencio/backend/internal/store"
)

func (a *App) finishSocialLogin(c *Ctx,provider,subject,email,name,first,last string,verified bool) {
    if subject=="" { a.redirect(c,a.frontendURL("es?social_error=1"));return }
    customer,err:=a.Store.FindSocialCustomer(c.R.Context(),provider,subject)
    if err==nil { a.completeSocialLogin(c,customer);return }
    if !verified || !validEmail(email) {
        nonce,err:=providers.RandomToken(24);if err!=nil { http.Error(c.W,"No se pudo iniciar la verificación",500);return }
        c.SES.Data.PendingSocial=&session.PendingSocial{Provider:provider,Subject:subject,Email:email,Name:name,FirstName:first,LastName:last,Nonce:nonce,Expires:time.Now().Add(15*time.Minute).Unix()}
        c.SES.MarkDirty();a.redirect(c,a.frontendURL("es?social_verify=1"));return
    }
    customer,err=a.Store.ResolveSocialCustomer(c.R.Context(),provider,subject,email,name,first,last,c.Locale,true)
    if err!=nil {
        reason:="storage_error"
        if strings.Contains(err.Error(),"cuentas históricas duplicadas") { reason="duplicate_email_accounts" }
        log.Printf("[social-auth] provider=%s stage=resolve reason=%s error_type=%T",provider,reason,err)
        a.redirect(c,a.frontendURL("es?social_error=1"));return
    }
    a.completeSocialLogin(c,customer)
}

func (a *App) completeSocialLogin(c *Ctx,customer *store.Customer) {
    if customer==nil || customer.Status!="active" { a.redirect(c,a.frontendURL("es?social_error=1"));return }
    if a.Store.TouchLogin(c.R.Context(),customer.ID,c.Locale)!=nil { http.Error(c.W,"No se pudo completar el acceso",500);return }
    c.SES.Data.PendingSocial=nil;c.SES.SetCustomerID(customer.ID);a.redirect(c,a.frontendURL("es"))
}

type socialCode struct { hash,email string; expires time.Time; attempts,sends int }
var socialCodeMu sync.Mutex
var socialCodes=map[string]socialCode{}

func pendingSocial(c *Ctx) *session.PendingSocial {
    p:=c.SES.Data.PendingSocial
    if p==nil || p.Expires<time.Now().Unix() { return nil };return p
}

func (a *App) HandleAPISocialEmail(c *Ctx) {
    a.apiHeaders(c);if c.R.Method==http.MethodOptions { c.W.WriteHeader(204);return }
    var input struct { Email string `json:"email"`; CSRF string `json:"csrf"` }
    if resetJSONBody(c,&input)!=nil { a.writeAPI(c.W,400,map[string]string{"error":"Solicitud inválida."});return }
    p:=pendingSocial(c)
    if p==nil || !csrfFromBody(c,input.CSRF) { a.writeAPI(c.W,403,map[string]string{"error":"La verificación expiró. Vuelve a entrar con tu red social."});return }
    email:=strings.ToLower(strings.TrimSpace(input.Email))
    if !validEmail(email) { a.writeAPI(c.W,422,map[string]string{"error":"Ingresa tu correo electrónico."});return }
    code,err:=randomResetCode();if err!=nil { a.writeAPI(c.W,500,map[string]string{"error":"No se pudo generar el código."});return }
    socialCodeMu.Lock()
    for key,entry:=range socialCodes { if time.Now().After(entry.expires) { delete(socialCodes,key) } }
    previous:=socialCodes[p.Nonce]
    if previous.sends>=3 { socialCodeMu.Unlock();a.writeAPI(c.W,429,map[string]string{"error":"Se alcanzó el límite de envíos. Vuelve a iniciar el acceso social."});return }
    socialCodes[p.Nonce]=socialCode{hash:hashResetCode(code),email:email,expires:time.Now().Add(10*time.Minute),sends:previous.sends+1}
    socialCodeMu.Unlock()
    html:=fmt.Sprintf("<p>Tu código para acceder a Ascencio Perú es <strong>%s</strong>.</p><p>Expira en 10 minutos. Si no solicitaste este acceso, ignora este mensaje.</p>",code)
    sent:=false
    if a.CFG.BrevoConfigured() { sent=mailer.SendBrevo(a.CFG,email,"Confirma tu correo — Ascencio Perú",html) } else if a.CFG.SMTPEnabled { sent=mailer.Send(a.CFG,email,"Confirma tu correo — Ascencio Perú",html) }
    if !sent { socialCodeMu.Lock();entry:=socialCodes[p.Nonce];entry.hash="";socialCodes[p.Nonce]=entry;socialCodeMu.Unlock();a.writeAPI(c.W,503,map[string]string{"error":"No pudimos enviar el código. Inténtalo más tarde o usa tu correo y contraseña."});return }
    a.writeAPI(c.W,200,map[string]bool{"sent":true})
}

func (a *App) HandleAPISocialConfirm(c *Ctx) {
    a.apiHeaders(c);if c.R.Method==http.MethodOptions { c.W.WriteHeader(204);return }
    var input struct { Code string `json:"code"`; CSRF string `json:"csrf"` }
    if resetJSONBody(c,&input)!=nil { a.writeAPI(c.W,400,map[string]string{"error":"Solicitud inválida."});return }
    p:=pendingSocial(c)
    if p==nil || !csrfFromBody(c,input.CSRF) { a.writeAPI(c.W,403,map[string]string{"error":"La verificación expiró."});return }
    socialCodeMu.Lock();entry,ok:=socialCodes[p.Nonce]
    valid:=ok && entry.hash!="" && entry.attempts<5 && time.Now().Before(entry.expires) && subtle.ConstantTimeCompare([]byte(entry.hash),[]byte(hashResetCode(strings.TrimSpace(input.Code))))==1
    if valid { delete(socialCodes,p.Nonce) } else { entry.attempts++;socialCodes[p.Nonce]=entry };socialCodeMu.Unlock()
    if !valid { a.writeAPI(c.W,401,map[string]string{"error":"Código inválido o expirado."});return }
    customer,err:=a.Store.ResolveSocialCustomer(c.R.Context(),p.Provider,p.Subject,entry.email,p.Name,p.FirstName,p.LastName,c.Locale,true)
    if err!=nil || customer.Status!="active" { a.writeAPI(c.W,409,map[string]string{"error":"No se pudo vincular la cuenta. Usa tu correo para iniciar sesión o contacta con nosotros."});return }
    c.SES.Data.PendingSocial=nil;c.SES.SetCustomerID(customer.ID);c.SES.Save(c.W)
    a.writeAPI(c.W,200,map[string]any{"authenticated":true,"customer":apiCustomerFrom(customer),"csrf":c.SES.CSRF()})
}

func (a *App) HandleAPISocialCancel(c *Ctx) {
    a.apiHeaders(c);if c.R.Method==http.MethodOptions { c.W.WriteHeader(204);return }
    if !c.SES.VerifyCSRF(c.R.Header.Get("X-CSRF-Token")) { c.W.WriteHeader(403);return }
    if p:=c.SES.Data.PendingSocial;p!=nil { socialCodeMu.Lock();delete(socialCodes,p.Nonce);socialCodeMu.Unlock() }
    c.SES.Data.PendingSocial=nil;c.SES.MarkDirty();c.SES.Save(c.W);a.writeAPI(c.W,200,map[string]bool{"cancelled":true})
}
