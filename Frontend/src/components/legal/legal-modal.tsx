'use client';

import * as Dialog from '@radix-ui/react-dialog';
import {X} from 'lucide-react';
import {useLocale} from 'next-intl';
import {useEffect, useRef, useState} from 'react';
import {legalCopy} from './legal-copy';
import {legalSections, type LegalKind} from './legal-sections';

const paths: Record<string, LegalKind> = {
  terminos: 'terms', 'politica-privacidad': 'privacy', 'politica-cookies': 'cookies'
};

export function LegalModal() {
  const locale = useLocale();
  const [kind, setKind] = useState<LegalKind | null>(null);
  const trigger = useRef<HTMLElement | null>(null);
  useEffect(() => {
    const openLegal = (event: MouseEvent) => {
      if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      const link = event.target instanceof Element ? event.target.closest('a[href]') : null;
      if (!(link instanceof HTMLAnchorElement) || link.hasAttribute('download')) return;
      const url = new URL(link.href, window.location.href);
      if (url.origin !== window.location.origin) return;
      const segments = url.pathname.replace(/\/$/, '').split('/');
      const requested = paths[segments[segments.length - 1]];
      if (!requested) return;
      event.preventDefault();
      event.stopPropagation();
      trigger.current = link;
      setKind(requested);
    };
    document.addEventListener('click', openLegal, true);
    return () => document.removeEventListener('click', openLegal, true);
  }, []);
  const copy = (legalCopy[locale] ?? legalCopy.es)[kind ?? 'terms'];
  return <Dialog.Root open={kind !== null} onOpenChange={open => { if (!open) setKind(null); }}>
    <Dialog.Portal>
      <Dialog.Overlay className="legal-modal-overlay"/>
      <Dialog.Content className="legal-modal" onCloseAutoFocus={event => {event.preventDefault(); trigger.current?.focus();}}>
        <header className="legal-modal-header">
          <Dialog.Title>{copy.title}</Dialog.Title>
          <Dialog.Close className="legal-modal-close" aria-label={locale === 'es' ? 'Cerrar documento' : 'Close document'}><X size={21}/></Dialog.Close>
        </header>
        <Dialog.Description className="legal-modal-intro">{copy.intro}</Dialog.Description>
        <div className="legal-modal-body" tabIndex={0}>
          {kind && legalSections[kind].map((section, index) => <section key={index}>
            {section.heading && <h3>{section.heading}</h3>}
            {'paragraphs' in section && section.paragraphs?.map((text, i) => <p key={i} dangerouslySetInnerHTML={{__html:text}}/>)}
            {'list' in section && section.list && <ul>{section.list.map((text, i) => <li key={i} dangerouslySetInnerHTML={{__html:text}}/>)}</ul>}
          </section>)}
        </div>
      </Dialog.Content>
    </Dialog.Portal>
  </Dialog.Root>;
}
