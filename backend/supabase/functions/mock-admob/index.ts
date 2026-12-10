// Local simulation of AdMob's server-side verification (development only, ADR-008, ADR-046).
// Test ads never call our server, so this plays AdMob's part: it publishes a key list like
// AdMob's and sends ad-reward a callback signed the same way.
//
// GET  /functions/v1/mock-admob/keys   → {"keys": [{"keyId", "base64"}]}
// POST /functions/v1/mock-admob/reward {"theme": "<slug>"} with the user's access token
//      → what ad-reward answered.
import { importPrivateKey, publicKeyOf, spkiOf } from '../_shared/crypto.ts';
import { callerId, fail, MOCKS_ALLOWED, SLUG, SUPABASE_URL } from '../_shared/server.ts';
import { signSsv } from '../_shared/ssv.ts';

const KEY_ID = 1;
const key = MOCKS_ALLOWED ? importPrivateKey(Deno.env.get('MOCK_SIGNING_KEY')!) : null;

Deno.serve(async (req) => {
  if (!key) return fail(404, 'not_found');
  const path = new URL(req.url).pathname;
  if (req.method === 'GET' && path.endsWith('/keys')) {
    return Response.json({ keys: [{ keyId: KEY_ID, base64: await spkiOf(await publicKeyOf(await key)) }] });
  }
  if (req.method !== 'POST' || !path.endsWith('/reward')) return fail(404, 'not_found');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  const theme: unknown = (await req.json().catch(() => null))?.theme;
  if (typeof theme !== 'string' || !SLUG.test(theme)) return fail(400, 'invalid_theme');
  const query = await signSsv({
    ad_network: '5450213213286189855',
    ad_unit: 'mock-rewarded',
    custom_data: theme,
    reward_amount: '1',
    reward_item: 'theme',
    timestamp: String(Date.now()),
    transaction_id: crypto.randomUUID().replaceAll('-', ''),
    user_id: userId,
  }, await key, KEY_ID);
  const res = await fetch(`${SUPABASE_URL}/functions/v1/ad-reward?${query}`);
  return new Response(res.body, { status: res.status, headers: { 'Content-Type': 'application/json' } });
});
