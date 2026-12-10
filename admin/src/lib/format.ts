import type { Access, I18n, Status } from './types';

/** The French text, else the English one (always present). */
export const fr = (text: I18n | null | undefined) => (text ? text.fr || text.en : '');

const dateTime = new Intl.DateTimeFormat('fr-FR', { dateStyle: 'medium', timeStyle: 'short' });
const date = new Intl.DateTimeFormat('fr-FR', { dateStyle: 'medium' });
const number = new Intl.NumberFormat('fr-FR');

export const formatDateTime = (value: string | null | undefined) => (value ? dateTime.format(new Date(value)) : '—');
export const formatDate = (value: string | null | undefined) => (value ? date.format(new Date(value)) : '—');
export const formatNumber = (value: number) => number.format(value);
export const formatPercent = (value: number) =>
  new Intl.NumberFormat('fr-FR', { style: 'percent', maximumFractionDigits: 1 }).format(value);

/** An amount in micros (Google Play's unit), with its currency when known. */
export function formatMoney(micros: number | null, currency: string | null): string {
  if (micros == null) return '—';
  return currency
    ? new Intl.NumberFormat('fr-FR', { style: 'currency', currency }).format(micros / 1e6)
    : number.format(micros / 1e6);
}

export function formatBytes(bytes: number | null | undefined): string {
  if (!bytes) return '—';
  return bytes < 1024 * 1024 ? `${Math.round(bytes / 1024)} Ko` : `${(bytes / 1024 / 1024).toFixed(1)} Mo`;
}

export const STATUS_LABELS: Record<Status, string> = {
  draft: 'Brouillon',
  scheduled: 'Programmé',
  published: 'Publié',
  archived: 'Archivé',
};
export const STATUS_COLORS: Record<Status, string> = {
  draft: 'gray',
  scheduled: 'grape',
  published: 'mint',
  archived: 'dark',
};

export const ACCESS_LABELS: Record<Access, string> = {
  free: 'Gratuit',
  premium: 'Premium (Keyzavia Plus)',
  purchase: 'Achat seul',
};

/** A slug as the database accepts it (`private.is_slug`): lower-case words joined by dashes. */
export function slugify(text: string): string {
  return text
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 64)
    .replace(/-+$/, '');
}
export const SLUG_PATTERN = /^[a-z0-9]+(-[a-z0-9]+)*$/;
