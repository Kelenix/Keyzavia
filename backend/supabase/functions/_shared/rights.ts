// A user's current rights and the signed copy the app hands to the keyboard (ADR-044). Pure
// functions, tested with `npm run test:functions`.
import { signJws } from './crypto.ts';

export type Kind = 'theme' | 'sticker_pack' | 'font' | 'sound';
export const KINDS: Kind[] = ['theme', 'sticker_pack', 'font', 'sound'];

/** A row of `entitlements` with the slug of its item and the state of its subscription, as read
 * by [RIGHTS_SELECT]. */
export type RightRow = {
  scope: 'plus' | 'remove_ads' | 'content';
  source: 'purchase' | 'subscription' | 'reward';
  starts_at: string;
  ends_at: string | null;
  subscription?: { state: string; auto_renewing: boolean } | null;
} & Record<Kind, { slug: string } | null>;

export const RIGHTS_SELECT = 'scope,source,starts_at,ends_at,subscription:subscriptions(state,auto_renewing),' +
  KINDS.map((kind) => `${kind}:${kind}s(slug)`).join(',');

/** `until`: end of the right in seconds since 1970, null for ever. */
export type Right = {
  scope: RightRow['scope'];
  kind?: Kind;
  slug?: string;
  source: RightRow['source'];
  until: number | null;
};

/** Offline rights stay valid this long without the network; the app refreshes them every day. */
export const TOKEN_LIFETIME_SECONDS = 30 * 24 * 3600;
export const TOKEN_KEY_ID = 'rights-1';

const seconds = (iso: string) => Math.floor(Date.parse(iso) / 1000);

/** The rights in force at [now] (seconds), one per item: the longest wins. An active subscription
 * that renews itself lasts as long as the signed copy: the keyboard is used without the app being
 * opened at each renewal (ADR-048). */
export function activeRights(rows: RightRow[], now: number): Right[] {
  const best = new Map<string, Right>();
  for (const row of rows) {
    const renewing = row.subscription?.state === 'active' && row.subscription.auto_renewing;
    const until = row.ends_at === null
      ? null
      : Math.max(seconds(row.ends_at), renewing ? now + TOKEN_LIFETIME_SECONDS : 0);
    if (seconds(row.starts_at) > now || (until !== null && until <= now)) continue;
    const kind = KINDS.find((k) => row[k] !== null);
    const right: Right = kind
      ? { scope: row.scope, kind, slug: row[kind]!.slug, source: row.source, until }
      : { scope: row.scope, source: row.source, until };
    const key = `${right.scope}:${kind ?? ''}:${right.slug ?? ''}`;
    const known = best.get(key);
    if (!known || (known.until !== null && (until === null || until > known.until))) best.set(key, right);
  }
  return [...best.values()].sort((a, b) =>
    `${a.scope}${a.kind ?? ''}${a.slug ?? ''}`.localeCompare(`${b.scope}${b.kind ?? ''}${b.slug ?? ''}`)
  );
}

/** The signed rights (compact JWS, ES256) the keyboard checks without the network. */
export function rightsToken(rights: Right[], key: CryptoKey, now: number): Promise<string> {
  return signJws({ v: 1, iat: now, exp: now + TOKEN_LIFETIME_SECONDS, rights }, key, TOKEN_KEY_ID);
}
