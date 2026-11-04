'use client';

import * as DropdownMenu from '@radix-ui/react-dropdown-menu';
import {useTranslations} from 'next-intl';
import {useEffect, useState} from 'react';
import {LogOut, UserRound} from 'lucide-react';
import {LoginModal} from '@/components/account/login-modal';
import {CompleteProfileModal,type CustomerProfile} from '@/components/account/complete-profile-modal';
import {SocialEmailModal} from '@/components/account/social-email-modal';
import {backendBrowserURL} from '@/lib/backend';

type Session = {authenticated:boolean; csrf:string; customer?:CustomerProfile;socialVerification?:{provider:string;email:string}; providers?:{google?:boolean;github?:boolean;facebook?:boolean}};

function shortName(name?: string) {
  if (!name) return '';
  const parts = name.trim().split(/\s+/);
  const first = parts[0] ?? '';
  const last = parts.length > 1 ? parts[parts.length - 1] : '';
  if (!first) return '';
  return (first.charAt(0).toUpperCase() + last).trim();
}

export function AccountTrigger() {
  const t = useTranslations('Navigation');
  const [session,setSession] = useState<Session|null>(null);
  const [modalOpen,setModalOpen] = useState(() => typeof window !== 'undefined' && new URLSearchParams(window.location.search).has('social_error'));

  useEffect(() => {
    let active = true;
    fetch(backendBrowserURL('/session'), {credentials:'include'}).then(response => response.json()).then(data => { if (active) setSession(data); }).catch(() => { if (active) setSession({authenticated:false,csrf:''}); });
    return () => { active = false; };
  }, []);

  useEffect(() => {
    const url = new URL(window.location.href);
    if (url.hash === '#_=_') url.hash = '';
    if (url.searchParams.has('social_error')) url.searchParams.delete('social_error');
    const clean = url.pathname + url.search + url.hash;
    if (clean !== window.location.pathname + window.location.search + window.location.hash) {
      history.replaceState(null, '', clean);
    }
  }, []);

  async function logout() {
    if (session?.csrf) {
      await fetch(backendBrowserURL('/auth/logout'), {method:'POST', credentials:'include', headers:{'X-CSRF-Token':session.csrf}});
    }
    setSession({authenticated:false,csrf:session?.csrf ?? ''});
  }

  function handleClick() {
    if (!session?.authenticated) setModalOpen(true);
  }

  const name = session?.authenticated ? shortName(session.customer?.name) : '';

  return (
    <>
      <DropdownMenu.Root>
        <DropdownMenu.Trigger asChild>
          <button className="account-trigger" type="button" aria-label={t('account')} onClick={handleClick}>
            <UserRound size={22} strokeWidth={1.35}/>
            {name ? <span className="account-trigger-name">{name}</span> : null}
          </button>
        </DropdownMenu.Trigger>
        {session?.authenticated ? (
          <DropdownMenu.Portal>
            <DropdownMenu.Content className="account-menu" sideOffset={12} align="end" onCloseAutoFocus={event => event.preventDefault()}>
              <DropdownMenu.Item className="account-menu-item account-menu-item--danger" onSelect={logout}>
                <LogOut size={15}/> Cerrar sesión
              </DropdownMenu.Item>
            </DropdownMenu.Content>
          </DropdownMenu.Portal>
        ) : null}
      </DropdownMenu.Root>

      <LoginModal
        isOpen={modalOpen}
        onClose={() => setModalOpen(false)}
        logoSrc="/brand/ascencio-horizontal.png"
        providers={session?.providers}
        onSuccess={() => {
          fetch(backendBrowserURL('/session'), {credentials:'include'}).then(response => response.json()).then(setSession).catch(() => {});
          setModalOpen(false);
        }}
      />
      {session?.authenticated && session.customer && !session.customer.profileComplete ? <CompleteProfileModal key={session.customer.email} customer={session.customer} csrf={session.csrf} onComplete={()=>{fetch(backendBrowserURL('/session'),{credentials:'include'}).then(r=>r.json()).then(setSession).catch(()=>{});}}/> : null}
      {!session?.authenticated && session?.socialVerification ? <SocialEmailModal key={session.socialVerification.provider} initialEmail={session.socialVerification.email} csrf={session.csrf} onComplete={()=>{fetch(backendBrowserURL('/session'),{credentials:'include'}).then(r=>r.json()).then(setSession).catch(()=>{});}}/> : null}
    </>
  );
}
