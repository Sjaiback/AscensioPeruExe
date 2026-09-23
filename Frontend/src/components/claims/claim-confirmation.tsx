'use client';

import {useEffect, useState} from 'react';
import {CheckCircle2} from 'lucide-react';
import {Link} from '@/i18n/navigation';
import {backendBrowserURL} from '@/lib/backend';

type Claim = {code?: string; error?: string};

export function ClaimConfirmation() {
  const [claim, setClaim] = useState<Claim | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    let active = true;
    fetch(backendBrowserURL('/claim-confirmation'), {credentials: 'include'})
      .then(response => response.json())
      .then(data => { if (active) setClaim(data); })
      .catch(() => { if (active) setFailed(true); });
    return () => { active = false; };
  }, []);

  return (
    <main className="confirmation-page">
      <div className="confirmation-card">
        {failed || claim?.error ? (
          <>
            <span className="confirmation-icon confirmation-icon--warn"><CheckCircle2 size={30}/></span>
            <h1>Reclamación registrada</h1>
            <p className="confirmation-note">Tu reclamación fue enviada correctamente. Recibirás la respuesta por correo en los plazos de ley.</p>
            <Link className="outline-action" href="/catalogo">Volver al catálogo</Link>
          </>
        ) : claim?.code ? (
          <>
            <span className="confirmation-icon"><CheckCircle2 size={30}/></span>
            <h1>Reclamación registrada</h1>
            <p className="confirmation-label">Tu código de seguimiento</p>
            <p className="confirmation-code">{claim.code}</p>
            <p className="confirmation-note">Guarda este código para consultar el estado de tu reclamación. Te responderemos por correo en los plazos de ley.</p>
            <Link className="outline-action" href="/catalogo">Volver al catálogo</Link>
          </>
        ) : (
          <p className="confirmation-loading">Cargando tu reclamación…</p>
        )}
      </div>
    </main>
  );
}