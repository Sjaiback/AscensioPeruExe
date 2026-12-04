'use client';

import * as Dialog from '@radix-ui/react-dialog';
import Image from 'next/image';
import {ChevronLeft, ChevronRight, Expand, Minus, Plus, X} from 'lucide-react';
import {useLocale} from 'next-intl';
import {useRef, useState, type PointerEvent} from 'react';

type Props = {images: string[]; name: string};

export function ProductGallery({images, name}: Props) {
  const es = useLocale() === 'es';
  const photos = Array.from(new Set(images));
  const [active, setActive] = useState(0);
  const [open, setOpen] = useState(false);
  const [expanded, setExpanded] = useState(false);
  const coverRef = useRef<HTMLButtonElement>(null);
  const modalRef = useRef<HTMLButtonElement>(null);
  const select = (index: number) => {
    setActive((index + photos.length) % photos.length);
    setExpanded(false);
    for (const ref of [coverRef, modalRef]) {
      ref.current?.style.setProperty('--zoom-x', '50%');
      ref.current?.style.setProperty('--zoom-y', '50%');
    }
  };
  const followPointer = (event: PointerEvent<HTMLButtonElement>) => {
    if (event.pointerType !== 'mouse') return;
    const rect = event.currentTarget.getBoundingClientRect();
    event.currentTarget.style.setProperty('--zoom-x', `${Math.max(0, Math.min(100, (event.clientX - rect.left) / rect.width * 100))}%`);
    event.currentTarget.style.setProperty('--zoom-y', `${Math.max(0, Math.min(100, (event.clientY - rect.top) / rect.height * 100))}%`);
  };
  const description = (index: number) => `${name} — ${es ? 'vista' : 'view'} ${index + 1}`;

  if (!photos.length) return null;

  return <div className="pd-gallery" aria-label={es ? 'Fotografías de la prenda' : 'Product photographs'}>
    {photos.length > 1 && <div className="pd-thumbnails" role="group" aria-label={es ? 'Seleccionar fotografía' : 'Choose a photograph'}>
      {photos.map((image, index) => <button key={image} type="button" className={active === index ? 'is-active' : ''} aria-label={description(index)} aria-pressed={active === index} onClick={() => select(index)}>
        <Image src={image} fill sizes="72px" alt=""/>
      </button>)}
    </div>}
    <Dialog.Root open={open} onOpenChange={value => {setOpen(value); setExpanded(false);}}>
      <Dialog.Trigger asChild>
        <button ref={coverRef} type="button" className="pd-gallery-main" onPointerMove={followPointer} aria-label={es ? `Ampliar fotografía de ${name}` : `Enlarge photograph of ${name}`}>
          <Image src={photos[active]} fill quality={90} preload={active === 0} sizes="(max-width:767px) 100vw, (max-width:1023px) 65vw, 46vw" alt={description(active)}/>
          <span className="pd-photo-count" aria-hidden="true">{active + 1} / {photos.length}</span>
          <span className="pd-expand-icon" aria-hidden="true"><Expand size={18} strokeWidth={1.5}/></span>
        </button>
      </Dialog.Trigger>
      <Dialog.Portal>
        <Dialog.Overlay className="pd-lightbox-overlay"/>
        <Dialog.Content className="pd-lightbox" onKeyDown={event => {
          if (event.key === 'ArrowLeft') {event.preventDefault(); select(active - 1);}
          if (event.key === 'ArrowRight') {event.preventDefault(); select(active + 1);}
        }}>
          <div className="pd-lightbox-header"><Dialog.Title>{name}</Dialog.Title><Dialog.Close className="pd-icon-button" aria-label={es ? 'Cerrar fotografías' : 'Close photographs'}><X size={22}/></Dialog.Close></div>
          <Dialog.Description className="sr-only">{es ? 'Usa las flechas para cambiar de foto. Pulsa Escape para cerrar.' : 'Use the arrows to change photographs. Press Escape to close.'}</Dialog.Description>
          <div className="pd-lightbox-body">
            {photos.length > 1 && <button type="button" className="pd-icon-button pd-photo-previous" aria-label={es ? 'Foto anterior' : 'Previous photograph'} onClick={() => select(active - 1)}><ChevronLeft size={24}/></button>}
            <button ref={modalRef} type="button" className={`pd-lightbox-image ${expanded ? 'is-expanded' : ''}`} onPointerMove={followPointer} onClick={() => setExpanded(value => !value)} aria-label={expanded ? (es ? 'Reducir imagen' : 'Zoom out') : (es ? 'Ampliar detalle' : 'Zoom in')} aria-pressed={expanded}>
              <Image src={photos[active]} fill quality={95} sizes="90vw" alt={description(active)}/>
            </button>
            {photos.length > 1 && <button type="button" className="pd-icon-button pd-photo-next" aria-label={es ? 'Foto siguiente' : 'Next photograph'} onClick={() => select(active + 1)}><ChevronRight size={24}/></button>}
          </div>
          <div className="pd-lightbox-footer"><span aria-live="polite">{active + 1} / {photos.length}</span><button type="button" className="pd-zoom-control" onClick={() => setExpanded(value => !value)} aria-pressed={expanded}>{expanded ? <Minus size={17}/> : <Plus size={17}/>}<span>{es ? (expanded ? 'Reducir' : 'Ampliar detalle') : (expanded ? 'Zoom out' : 'Zoom in')}</span></button></div>
        </Dialog.Content>
      </Dialog.Portal>
    </Dialog.Root>
  </div>;
}
