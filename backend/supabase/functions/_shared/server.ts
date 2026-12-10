// What every function needs to talk to the database and know its caller.
import { importPrivateKey } from './crypto.ts';
import { activeRights, type Right, RIGHTS_SELECT, type RightRow, rightsToken } from './rights.ts';

export const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const ANON_KEY = Deno.env.get('SUPABASE_ANON_KEY')!;
/** Headers of a request made as the service role (database, storage). */
export const SERVICE_HEADERS = { apikey: SERVICE_KEY, Authorization: `Bearer ${SERVICE_KEY}` };

/** The local Google Play and AdMob simulations; never in production (ADR-008, main/index.ts). */
export const MOCKS_ALLOWED = Deno.env.get('ALLOW_MOCKS') === 'true' &&
  Deno.env.get('KEYZAVIA_ENV') !== 'production';

export const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
export const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;

export const fail = (status: number, error: string) => Response.json({ error }, { status });

/** An error raised by a database function (its message, such as `unknown_product`). */
export class DatabaseError extends Error {}

/** PostgREST as the service role (bypasses RLS: every check is done by the caller). */
export async function rest<T>(path: string, init: RequestInit = {}): Promise<T> {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: { ...SERVICE_HEADERS, 'Content-Type': 'application/json', ...init.headers },
  });
  if (!res.ok) {
    const body = await res.json().catch(() => null);
    if (path.startsWith('rpc/') && body?.code?.startsWith('P0')) throw new DatabaseError(body.message);
    throw new Error(`rest ${path.split('?')[0]} ${res.status}`);
  }
  return (res.status === 201 || res.status === 204 ? undefined : await res.json()) as T;
}

export const rpc = <T>(name: string, args: Record<string, unknown>): Promise<T> =>
  rest<T>(`rpc/${name}`, { method: 'POST', body: JSON.stringify(args) });

/** The user behind the access token, as the auth service sees it (expired or revoked: none). */
export async function callerId(req: Request): Promise<string | null> {
  const authorization = req.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) return null;
  const res = await fetch(`${SUPABASE_URL}/auth/v1/user`, { headers: { apikey: ANON_KEY, Authorization: authorization } });
  return res.ok ? ((await res.json()).id ?? null) : null;
}

let signingKey: Promise<CryptoKey> | undefined;

/** The user's rights in force and their signed copy for the keyboard (ADR-044). */
export async function userRights(userId: string): Promise<{ rights: Right[]; token: string }> {
  signingKey ??= importPrivateKey(Deno.env.get('RIGHTS_SIGNING_KEY')!);
  const rows = await rest<RightRow[]>(`entitlements?user_id=eq.${userId}&revoked_at=is.null&select=${RIGHTS_SELECT}`);
  const now = Math.floor(Date.now() / 1000);
  const rights = activeRights(rows, now);
  return { rights, token: await rightsToken(rights, await signingKey, now) };
}
