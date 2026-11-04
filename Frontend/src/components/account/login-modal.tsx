'use client';

import {FormEvent, ReactNode, useEffect, useState} from 'react';
import {createPortal} from 'react-dom';
import Image from 'next/image';
import Link from 'next/link';
import {useLocale} from 'next-intl';
import {Facebook, Github, LoaderCircle, LockKeyhole, Mail, Search, User} from 'lucide-react';
import {backendBrowserURL} from '@/lib/backend';
import {customerCountries as countries} from '@/lib/customer-countries';

export type LoginSuccessPayload = {
  authenticated: boolean;
  csrf: string;
  customer?: {name: string; email: string};
};

type LoginModalProps = {
  isOpen: boolean;
  onClose: () => void;
  logoSrc?: string;
  Logo?: ReactNode;
  companyName?: string;
  csrf?: string;
  providers?: {google?: boolean; github?: boolean; facebook?: boolean};
  onSuccess?: (payload: LoginSuccessPayload) => void;
  onRegisterClick?: () => void;
  onForgotPasswordClick?: () => void;
  termsUrl?: string;
  privacyUrl?: string;
  title?: string;
  subtitle?: string;
  emailLabel?: string;
  emailPlaceholder?: string;
  passwordLabel?: string;
  passwordPlaceholder?: string;
  signInLabel?: string;
  forgotPasswordLabel?: string;
  orText?: string;
  noAccountText?: string;
  signUpText?: string;
  termsLabel?: string;
  privacyLabel?: string;
};


export function LoginModal({
  isOpen,
  onClose,
  logoSrc,
  Logo,
  companyName = 'Ascencio Perú',
  csrf,
  providers = {google: true, github: true, facebook: true},
  onSuccess,
  onRegisterClick,
  onForgotPasswordClick,
  termsUrl,
  privacyUrl,
  title = 'Accede a la colección privada',
  subtitle,
  emailLabel = 'Correo electrónico',
  emailPlaceholder = '',
  passwordLabel = 'Contraseña',
  passwordPlaceholder = '',
  signInLabel = 'Iniciar sesión',
  forgotPasswordLabel = '¿Olvidaste tu contraseña?',
  orText = 'O',
  noAccountText = '¿No tienes una cuenta?',
  signUpText = 'Regístrate',
  termsLabel = 'Términos de servicio',
  privacyLabel = 'Política de privacidad',
}: LoginModalProps) {
  const [mode, setMode] = useState<'login' | 'register' | 'forgot'>('login');
  const [forgotStep, setForgotStep] = useState<'email' | 'code' | 'password'>('email');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [name, setName] = useState('');
  const [lastName, setLastName] = useState('');
  const [resetCode, setResetCode] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [newPassword2, setNewPassword2] = useState('');
  const [notice, setNotice] = useState('');
  const [country, setCountry] = useState('PE');
  const [docType, setDocType] = useState<'dni' | 'ce' | 'pasaporte' | 'otro'>('dni');
  const [documentNumber, setDocumentNumber] = useState('');
  const [docLoading, setDocLoading] = useState(false);
  const [acceptTerms, setAcceptTerms] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(() => {
    if (typeof window === 'undefined') return '';
    return new URLSearchParams(window.location.search).has('social_error')
      ? 'No pudimos completar el acceso social. Vuelve a intentarlo o usa tu correo y contraseña.'
      : '';
  });
  const [token, setToken] = useState('');
  const locale = useLocale();
  const termsHref = termsUrl ?? `/${locale}/terminos`;
  const privacyHref = privacyUrl ?? `/${locale}/politica-privacidad`;

  useEffect(() => {
    if (!isOpen) return;
    let active = true;
    fetch(backendBrowserURL('/session'), {credentials: 'include'})
      .then(response => response.json())
      .then(session => {
        if (active && session?.csrf) setToken(session.csrf);
      })
      .catch(() => {});
    return () => {
      active = false;
    };
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen) return;
    function onKey(event: KeyboardEvent) {
      if (event.key === 'Escape') {
        setError('');
        setPassword('');
        onClose();
      }
    }
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, onClose]);

  function switchMode(next: 'login' | 'register' | 'forgot') {
    setMode(next);
    setError('');
    setPassword('');
    setNotice('');
    if (next === 'forgot') setForgotStep('email');
  }

  function close() {
    setError('');
    setPassword('');
    setNewPassword('');
    setNewPassword2('');
    setResetCode('');
    setNotice('');
    onClose();
  }

  async function handleForgotRequest(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!email.trim()) {
      setError('Ingresa el correo registrado en tu cuenta.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/auth/forgot'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({email: email.trim(), csrf: csrf || token}),
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok) {
        throw new Error(payload.error ?? 'No se pudo procesar la solicitud.');
      }
      setForgotStep('code');
      setNotice('Si el correo está registrado, te enviamos un código único. Revisa tu bandeja de entrada.');
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No se pudo procesar la solicitud.');
    } finally {
      setLoading(false);
    }
  }

  async function handleVerifyCode(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const code = resetCode.replace(/\D/g, '');
    if (code.length < 6) {
      setError('Ingresa el código de 6 dígitos que recibiste por correo.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/auth/verify-code'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({email: email.trim(), code, csrf: csrf || token}),
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok) {
        throw new Error(payload.error ?? 'El código no es válido.');
      }
      setForgotStep('password');
      setNotice('Código verificado. Elige tu nueva contraseña.');
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'El código no es válido.');
    } finally {
      setLoading(false);
    }
  }

  async function handleResetPassword(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (newPassword.length < 8) {
      setError('La contraseña debe tener al menos 8 caracteres.');
      return;
    }
    if (newPassword !== newPassword2) {
      setError('Las contraseñas no coinciden.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/auth/reset-password'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({email: email.trim(), code: resetCode.replace(/\D/g, ''), newPassword, csrf: csrf || token}),
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok) {
        throw new Error(payload.error ?? 'No se pudo cambiar la contraseña.');
      }
      setMode('login');
      setPassword('');
      setNewPassword('');
      setNewPassword2('');
      setResetCode('');
      setNotice('Contraseña actualizada. Inicia sesión con tu nueva contraseña.');
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No se pudo cambiar la contraseña.');
    } finally {
      setLoading(false);
    }
  }

  async function lookupDocument() {
    const number = documentNumber.replace(/\D/g, '');
    const expectedLen = 8;
    if (number.length !== expectedLen) {
      setError(docType === 'dni' ? 'Ingresa un DNI de 8 dígitos.' : 'Ingresa un RUC de 11 dígitos.');
      return;
    }
    setDocLoading(true);
    setError('');
    try {
      const response = await fetch(`/backend-integrations/api/document?number=${encodeURIComponent(number)}&csrf=${encodeURIComponent(csrf || token)}`, {credentials: 'include'});
      const payload = await response.json().catch(() => ({}));
      if (!response.ok) {
        const reason = payload?.error === 'csrf' ? 'Sesión caducada. Recarga la página.' : payload?.error === 'no_configurado' ? 'La verificación de DNI/RUC no está configurada.' : payload?.message ?? 'No se pudo verificar el documento.';
        throw new Error(reason);
      }
      if (payload?.name) setNotice(`Documento encontrado: ${payload.name}. Confirma tus nombres y apellidos.`);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No se pudo verificar el documento.');
    } finally {
      setDocLoading(false);
    }
  }

  async function handleRegister(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const number = documentNumber.trim();
    if (!name.trim() || !lastName.trim() || !email || !password || !acceptTerms) {
      setError('Completa todos los campos y acepta los términos para continuar.');
      return;
    }
    if (docType === 'dni' ? !/^\d{8}$/.test(number) : !/^[A-Za-z0-9-]{4,30}$/.test(number)) {
      setError('Ingresa un documento personal válido. El DNI debe tener 8 dígitos.');
      return;
    }
    setLoading(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/auth/register'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({
          name: name.trim(),
          firstName: name.trim(),
          lastName: lastName.trim(),
          email: email.trim(),
          country,
          documentType: docType.toUpperCase(),
          documentNumber: number,
          phone: '',
          password,
          password2: password,
          acceptTerms,
          csrf: csrf || token
        })
      });
      const payload = await response.json().catch(() => ({}));
      if (!response.ok || !payload.authenticated) {
        throw new Error(payload.error ?? 'No pudimos crear tu cuenta. Intenta nuevamente o escribe a contacto@ascencioperu.com.');
      }
      onSuccess?.(payload);
      close();
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No pudimos crear tu cuenta. Inténtalo nuevamente.');
    } finally {
      setLoading(false);
    }
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setLoading(true);
    setError('');
    try {
      const response = await fetch(backendBrowserURL('/auth/login'), {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({email, password, csrf: csrf || token}),
      });
      const payload = await response.json();
      if (!response.ok || !payload.authenticated) {
        throw new Error(payload.error ?? 'No se pudo iniciar sesión.');
      }
      onSuccess?.(payload);
      close();
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'No se pudo iniciar sesión.');
    } finally {
      setLoading(false);
    }
  }

  if (!isOpen) return null;

  const brand = Logo ?? (logoSrc ? <Image className="login-modal-logo" src={logoSrc} alt={companyName} width={230} height={104} unoptimized /> : <span className="login-modal-logo login-modal-logo-fallback">{companyName.charAt(0)}</span>);
  const socialProviders = [{key:'google' as const, enabled:providers.google}, {key:'github' as const, enabled:providers.github}, {key:'facebook' as const, enabled:providers.facebook}].filter(provider => provider.enabled);
  const hasSocial = socialProviders.length > 0;

  return createPortal(
    <div className="login-modal-root" role="dialog" aria-modal="true" aria-label={mode === 'register' ? 'Crear cuenta' : title}>
      <div className="login-modal-backdrop" onClick={close} />
      <div className="login-modal-card">
        {brand}

        <h2 className="login-modal-title">{mode === 'register' ? 'Crea tu cuenta' : title}</h2>
        {subtitle ? <p className="login-modal-subtitle">{subtitle}</p> : null}

        {mode === 'login' && hasSocial ? (
          <>
            <div className={`login-modal-social login-modal-social--${socialProviders.length}`}>
              {socialProviders.map(provider => (
                <a key={provider.key} className="login-modal-social-btn login-modal-social-btn--neutral" href={`/backend-integrations/cliente-acceso/${provider.key}`}>
                  {provider.key === 'google' ? <GoogleIcon /> : provider.key === 'github' ? <Github size={17} /> : <Facebook size={17} />}
                  {provider.key.charAt(0).toUpperCase() + provider.key.slice(1)}
                </a>
              ))}
            </div>
            <div className="login-modal-divider">
              <span>{orText}</span>
            </div>
          </>
        ) : null}

        {mode === 'login' ? (
          <form onSubmit={handleSubmit} noValidate>
            <label className="login-modal-label">
              {emailLabel}
              <span className="login-modal-input">
                <Mail size={16} />
                <input
                  type="email"
                  name="email"
                  autoComplete="email"
                  placeholder={emailPlaceholder}
                  value={email}
                  onChange={event => {setEmail(event.target.value); if (error) setError('');}}
                  required
                />
              </span>
            </label>

            <label className="login-modal-label">
              {passwordLabel}
              <span className="login-modal-input">
                <LockKeyhole size={16} />
                <input
                  type="password"
                  name="password"
                  autoComplete="current-password"
                  placeholder={passwordPlaceholder}
                  value={password}
                  onChange={event => {setPassword(event.target.value); if (error) setError('');}}
                  required
                />
              </span>
            </label>

            <div className="login-modal-forgot">
              {mode === 'login' && onForgotPasswordClick ? (
                <button type="button" className="login-modal-link" onClick={onForgotPasswordClick}>
                  {forgotPasswordLabel}
                </button>
              ) : mode === 'login' ? (
                <button type="button" className="login-modal-link" onClick={() => switchMode('forgot')}>
                  {forgotPasswordLabel}
                </button>
              ) : null}
            </div>

            {notice ? (
              <p className="login-modal-notice" role="status">{notice}</p>
            ) : null}

            {error ? (
              <p className="login-modal-error" role="alert">
                {error}
              </p>
            ) : null}

            <button type="submit" className="login-modal-submit" disabled={loading || !email || !password}>
              {loading ? <LoaderCircle size={18} className="login-modal-spin" /> : signInLabel}
            </button>
          </form>
        ) : mode === 'forgot' ? (
          forgotStep === 'email' ? (
            <form onSubmit={handleForgotRequest} noValidate>
              <label className="login-modal-label">
                {emailLabel}
                <span className="login-modal-input">
                  <Mail size={16} />
                  <input
                    type="email"
                    name="email"
                    autoComplete="email"
                    placeholder={emailPlaceholder}
                    value={email}
                    onChange={event => {setEmail(event.target.value); if (error) setError('');}}
                    required
                  />
                </span>
              </label>
              <p className="login-modal-hint">
                Te enviaremos un código único a tu correo para que puedas cambiar tu contraseña.
              </p>
              {notice ? <p className="login-modal-notice" role="status">{notice}</p> : null}
              {error ? <p className="login-modal-error" role="alert">{error}</p> : null}
              <button type="submit" className="login-modal-submit" disabled={loading || !email}>
                {loading ? <LoaderCircle size={18} className="login-modal-spin" /> : 'Enviar código'}
              </button>
            </form>
          ) : forgotStep === 'code' ? (
            <form onSubmit={handleVerifyCode} noValidate>
              <label className="login-modal-label">
                Código de verificación
                <span className="login-modal-input">
                  <LockKeyhole size={16} />
                  <input
                    type="text"
                    name="code"
                    inputMode="numeric"
                    autoComplete="one-time-code"
                    placeholder="6 dígitos"
                    value={resetCode}
                    onChange={event => {setResetCode(event.target.value.replace(/\D/g, '').slice(0, 6)); if (error) setError('');}}
                    required
                  />
                </span>
              </label>
              {notice ? <p className="login-modal-notice" role="status">{notice}</p> : null}
              {error ? <p className="login-modal-error" role="alert">{error}</p> : null}
              <button type="submit" className="login-modal-submit" disabled={loading || resetCode.length < 6}>
                {loading ? <LoaderCircle size={18} className="login-modal-spin" /> : 'Verificar código'}
              </button>
            </form>
          ) : (
            <form onSubmit={handleResetPassword} noValidate>
              <label className="login-modal-label">
                {passwordLabel}
                <span className="login-modal-input">
                  <LockKeyhole size={16} />
                  <input
                    type="password"
                    name="newPassword"
                    autoComplete="new-password"
                    placeholder={passwordPlaceholder}
                    value={newPassword}
                    onChange={event => {setNewPassword(event.target.value); if (error) setError('');}}
                    minLength={8}
                    required
                  />
                </span>
              </label>
              <label className="login-modal-label">
                Confirmar contraseña
                <span className="login-modal-input">
                  <LockKeyhole size={16} />
                  <input
                    type="password"
                    name="newPassword2"
                    autoComplete="new-password"
                    placeholder="Repite tu nueva contraseña"
                    value={newPassword2}
                    onChange={event => {setNewPassword2(event.target.value); if (error) setError('');}}
                    minLength={8}
                    required
                  />
                </span>
              </label>
              {notice ? <p className="login-modal-notice" role="status">{notice}</p> : null}
              {error ? <p className="login-modal-error" role="alert">{error}</p> : null}
              <button type="submit" className="login-modal-submit" disabled={loading || !newPassword || !newPassword2}>
                {loading ? <LoaderCircle size={18} className="login-modal-spin" /> : 'Cambiar contraseña'}
              </button>
            </form>
          )
        ) : (
          <form onSubmit={handleRegister} noValidate>
            {notice ? <p className="login-modal-notice">{notice}</p> : null}
            <label className="login-modal-label">
              Documento personal
              <span className="login-modal-doc">
                <select className="login-modal-select login-modal-doc-type" value={docType} onChange={event => {setDocType(event.target.value as typeof docType); setDocumentNumber('');}}>
                  <option value="dni">DNI</option>
                  <option value="ce">Carné de extranjería</option>
                  <option value="pasaporte">Pasaporte</option>
                  <option value="otro">Otro</option>
                </select>
                <input
                  type="text"
                  name="document_number"
                  inputMode={docType === 'dni' ? 'numeric' : 'text'}
                  autoComplete="off"
                  placeholder={docType === 'dni' ? '8 dígitos' : 'Número de documento'}
                  value={documentNumber}
                  onChange={event => {setDocumentNumber((docType === 'dni' ? event.target.value.replace(/\D/g, '') : event.target.value).slice(0, docType === 'dni' ? 8 : 30)); if (error) setError('');}}
                  required
                />
                {docType === 'dni' ? <button type="button" className="login-modal-search" onClick={lookupDocument} disabled={docLoading} aria-label="Buscar documento">
                  {docLoading ? <LoaderCircle size={16} className="login-modal-spin" /> : <Search size={16} />}
                </button> : null}
              </span>
            </label>

            <label className="login-modal-label">
              Nombres
              <span className="login-modal-input">
                <User size={16} />
                <input
                  type="text"
                  name="name"
                  autoComplete="given-name"
                  value={name}
                  onChange={event => {setName(event.target.value); if (error) setError('');}}
                  required
                />
              </span>
            </label>

            <label className="login-modal-label">
              Apellidos
              <span className="login-modal-input"><User size={16}/><input autoComplete="family-name" value={lastName} onChange={event => setLastName(event.target.value)} required maxLength={100}/></span>
            </label>

            <label className="login-modal-label">
              {emailLabel}
              <span className="login-modal-input">
                <Mail size={16} />
                <input
                  type="email"
                  name="email"
                  autoComplete="email"
                  placeholder={emailPlaceholder}
                  value={email}
                  onChange={event => {setEmail(event.target.value); if (error) setError('');}}
                  required
                />
              </span>
            </label>

            <label className="login-modal-label">
              País
              <span className="login-modal-input">
                <select className="login-modal-select" name="country" value={country} onChange={event => setCountry(event.target.value)}>
                  {countries.map(([code,name]) => <option key={code} value={code}>{name}</option>)}
                </select>
              </span>
            </label>

            <label className="login-modal-label">
              {passwordLabel}
              <span className="login-modal-input">
                <LockKeyhole size={16} />
                <input
                  type="password"
                  name="password"
                  autoComplete="new-password"
                  placeholder={passwordPlaceholder}
                  value={password}
                  onChange={event => {setPassword(event.target.value); if (error) setError('');}}
                  minLength={8}
                  required
                />
              </span>
            </label>

            <label className="login-modal-check">
              <input type="checkbox" checked={acceptTerms} onChange={event => setAcceptTerms(event.target.checked)} />
              <span>Acepto los {termsLabel.toLowerCase()} y la {privacyLabel.toLowerCase()}.</span>
            </label>

            {error ? (
              <p className="login-modal-error" role="alert">
                {error}
              </p>
            ) : null}

            <button type="submit" className="login-modal-submit" disabled={loading}>
              {loading ? <LoaderCircle size={18} className="login-modal-spin" /> : 'Crear cuenta'}
            </button>
          </form>
        )}

        <p className="login-modal-signup">
          {onRegisterClick ? (
            <button type="button" className="login-modal-link" onClick={onRegisterClick}>
              {signUpText}
            </button>
          ) : mode === 'login' ? (
            <button type="button" className="login-modal-link" onClick={() => switchMode('register')}>
              {noAccountText} {signUpText}
            </button>
          ) : (
            <button type="button" className="login-modal-link" onClick={() => switchMode('login')}>
              ¿Ya tienes una cuenta? {' '}Inicia sesión
            </button>
          )}
        </p>

        <small className="login-modal-legal">
          Al continuar aceptas nuestros{' '}
          <Link className="login-modal-link" href={termsHref} target="_blank" rel="noreferrer">
            {termsLabel}
          </Link>{' '}
          y nuestra{' '}
          <Link className="login-modal-link" href={privacyHref} target="_blank" rel="noreferrer">
            {privacyLabel}
          </Link>
          .
        </small>
      </div>
    </div>,
    document.body
  );
}

function GoogleIcon() {
  return (
    <svg width="17" height="17" viewBox="0 0 24 24" aria-hidden="true">
      <path fill="#4285F4" d="M23.49 12.27c0-.79-.07-1.54-.19-2.27H12v4.51h6.47a5.57 5.57 0 0 1-2.4 3.58v3h3.86c2.26-2.09 3.56-5.17 3.56-8.82z" />
      <path fill="#34A853" d="M12 24c3.24 0 5.95-1.08 7.93-2.91l-3.86-3c-1.08.72-2.45 1.16-4.07 1.16-3.13 0-5.78-2.11-6.73-4.96H1.29v3.09C3.26 21.3 7.31 24 12 24z" />
      <path fill="#FBBC05" d="M5.27 14.29A7.13 7.13 0 0 1 4.89 12c0-.8.14-1.57.38-2.29V6.62H1.29a12 12 0 0 0 0 10.76l3.98-3.09z" />
      <path fill="#EA4335" d="M12 4.75c1.77 0 3.35.61 4.6 1.8l3.42-3.42A11.97 11.97 0 0 0 12 0 12 12 0 0 0 1.29 6.62l3.98 3.09C6.22 6.86 8.87 4.75 12 4.75z" />
    </svg>
  );
}
