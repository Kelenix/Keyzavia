// AdMob server-side verification of a rewarded video (ADR-046): AdMob calls this URL once the
// user has watched the video. The signature is checked against AdMob's published keys, then the
// database grants the theme for 24 hours, within the daily limit, once per transaction.
//
// GET /functions/v1/ad-reward?ad_network=...&custom_data=<theme slug>&transaction_id=...
//     &user_id=<user id>&...&signature=...&key_id=...
// 200 {outcome, expires_at} · 403 bad signature. AdMob retries a callback that does not get a 200.
import { importPublicKey } from '../_shared/crypto.ts';
import { fail, rpc, SLUG, UUID } from '../_shared/server.ts';
import { GOOGLE_SSV_KEYS_URL, type SsvKeys, verifySsv } from '../_shared/ssv.ts';

const KEYS_URL = Deno.env.get('ADMOB_SSV_KEYS_URL') || GOOGLE_SSV_KEYS_URL;
if (Deno.env.get('KEYZAVIA_ENV') === 'production' && KEYS_URL !== GOOGLE_SSV_KEYS_URL) {
  // ADR-008: in production, only AdMob's own keys may vouch for a reward.
  throw new Error('ADMOB_SSV_KEYS_URL must be AdMob\'s key list in production');
}
const ENVIRONMENT = KEYS_URL === GOOGLE_SSV_KEYS_URL ? 'production' : 'mock';
const TRANSACTION = /^[A-Za-z0-9_.:-]{1,200}$/;

let keys: { list: Map<string, CryptoKey>; until: number } | null = null;

/** AdMob's keys, kept for a day; read again at once when a callback names an unknown key. */
async function verifierKeys(keyId: string | null): Promise<Map<string, CryptoKey>> {
  if (keys && keys.until > Date.now() && (keyId === null || keys.list.has(keyId))) return keys.list;
  const res = await fetch(KEYS_URL);
  if (!res.ok) throw new Error(`ssv keys ${res.status}`);
  const { keys: published } = await res.json() as SsvKeys;
  const list = new Map<string, CryptoKey>();
  for (const key of published) list.set(String(key.keyId), await importPublicKey(key.base64));
  keys = { list, until: Date.now() + 24 * 3600 * 1000 };
  return list;
}

Deno.serve(async (req) => {
  if (req.method !== 'GET') return fail(405, 'method_not_allowed');
  const query = new URL(req.url).search.slice(1);
  const params = new URLSearchParams(query);
  try {
    if (!(await verifySsv(query, await verifierKeys(params.get('key_id'))))) return fail(403, 'invalid_signature');
    const userId = params.get('user_id') ?? '';
    const theme = params.get('custom_data') ?? '';
    const transaction = params.get('transaction_id') ?? '';
    // AdMob's "verify URL" test sends a signed callback without a user: nothing to grant.
    if (!userId) return Response.json({ outcome: 'verified' });
    if (!UUID.test(userId) || !SLUG.test(theme) || !TRANSACTION.test(transaction)) {
      return fail(400, 'invalid_reward');
    }
    const [result] = await rpc<{ outcome: string; expires_at: string | null }[]>('billing_record_reward', {
      p_user: userId,
      p_transaction: transaction,
      p_theme: theme,
      p_environment: ENVIRONMENT,
    });
    return Response.json(result);
  } catch (error) {
    console.error('ad-reward failed', String(error));
    return fail(500, 'internal_error');
  }
});
