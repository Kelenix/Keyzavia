// Signs a store reviewer in to the account kept for them (ADR-062). Google Play's reviewers can
// neither read an e-mail nor pay: the app sends here the address and code its own check refused;
// when they are the ones set on the server, the account gets every paid content as test
// purchases and a one-time sign-in comes back. Off unless both settings exist.
//
// POST /functions/v1/review-access  {"email": "...", "code": "..."}  with the caller's token.
// 200 {tokenHash} · 401 not signed in · 403 anything else, wrong or switched off alike.
import { sha256Hex } from '../_shared/crypto.ts';
import { callerId, fail, rpc, SERVICE_HEADERS, SUPABASE_URL } from '../_shared/server.ts';

const EMAIL = Deno.env.get('REVIEW_ACCESS_EMAIL')?.trim().toLowerCase();
const CODE = Deno.env.get('REVIEW_ACCESS_CODE')?.trim();
/** A fixed code is guessed by trying them all: it has to be too long for that. */
const MIN_CODE_LENGTH = 12;

const admin = (path: string, body: unknown) =>
  fetch(`${SUPABASE_URL}/auth/v1/admin/${path}`, {
    method: 'POST',
    headers: { ...SERVICE_HEADERS, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  if (!(await callerId(req))) return fail(401, 'unauthorized');
  const body = await req.json().catch(() => null);
  if (!EMAIL || !CODE || CODE.length < MIN_CODE_LENGTH) return fail(403, 'wrong_code');
  if (typeof body?.email !== 'string' || typeof body?.code !== 'string') return fail(403, 'wrong_code');
  // Compared as digests: the time taken says nothing about the code.
  const [given, expected] = await Promise.all([
    sha256Hex(`${body.email.trim().toLowerCase()}\n${body.code.trim()}`),
    sha256Hex(`${EMAIL}\n${CODE}`),
  ]);
  if (given !== expected) return fail(403, 'wrong_code');
  try {
    // The account is made again if the reviewer deleted it; 422: it exists.
    const created = await admin('users', { email: EMAIL, email_confirm: true });
    if (!created.ok && created.status !== 422) throw new Error(`auth users ${created.status}`);
    const link = await admin('generate_link', { type: 'magiclink', email: EMAIL });
    if (!link.ok) throw new Error(`auth generate_link ${link.status}`);
    const { id, hashed_token: tokenHash } = await link.json();
    await rpc('review_access_grant', { p_user: id });
    return Response.json({ tokenHash });
  } catch (error) {
    console.error('review-access failed', String(error));
    return fail(500, 'internal_error');
  }
});
