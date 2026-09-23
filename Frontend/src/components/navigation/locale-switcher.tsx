'use client';

import * as DropdownMenu from '@radix-ui/react-dropdown-menu';
import {Check, ChevronDown} from 'lucide-react';
import {useLocale, useTranslations} from 'next-intl';
import {useTransition} from 'react';
import {routing, type AppLocale} from '@/i18n/routing';
import {usePathname, useRouter} from '@/i18n/navigation';

export function LocaleSwitcher() {
  const locale = useLocale() as AppLocale;
  const t = useTranslations('Locale');
  const pathname = usePathname();
  const router = useRouter();
  const [pending, startTransition] = useTransition();

  const selectLocale = (nextLocale: AppLocale) => {
    if (nextLocale === locale) return;
    startTransition(() => router.replace(pathname, {locale: nextLocale}));
  };

  return (
    <DropdownMenu.Root>
      <DropdownMenu.Trigger
        className="locale-trigger"
        aria-label={t('label')}
        disabled={pending}
      >
        <span>{locale.toUpperCase()}</span>
        <ChevronDown aria-hidden="true" size={15} strokeWidth={1.5}/>
      </DropdownMenu.Trigger>
      <DropdownMenu.Portal>
        <DropdownMenu.Content className="locale-menu" sideOffset={10} align="end">
          <DropdownMenu.Label className="locale-label">{t('label')}</DropdownMenu.Label>
          {routing.locales.map((item) => (
            <DropdownMenu.Item
              key={item}
              className="locale-item"
              onSelect={() => selectLocale(item)}
            >
              <span>{t(item)}</span>
              {item === locale && <Check aria-hidden="true" size={14}/>} 
            </DropdownMenu.Item>
          ))}
        </DropdownMenu.Content>
      </DropdownMenu.Portal>
    </DropdownMenu.Root>
  );
}
