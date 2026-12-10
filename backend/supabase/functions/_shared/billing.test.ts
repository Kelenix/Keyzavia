// Tests of the billing building blocks (ADR-043, ADR-044, ADR-046, ADR-048, ADR-049), run by Node:
// `npm run test:functions`.
import assert from 'node:assert/strict';
import { generateKeyPairSync, sign as nodeSign } from 'node:crypto';
import { test } from 'node:test';
import {
  base64url,
  derToRaw,
  importPrivateKey,
  importPublicKey,
  publicKeyOf,
  rawToDer,
  sha256Hex,
  signJws,
  verify,
  verifyJws,
} from './crypto.ts';
import { type MockMemory, mockPlay, mockSubscription, mockToken, mockTransition, nextOrderId } from './mock-play.ts';
import { googlePlay, type PlaySubscription, readSubscription } from './play.ts';
import { activeRights, type RightRow, rightsToken, TOKEN_LIFETIME_SECONDS } from './rights.ts';
import { signSsv, splitSsv, verifySsv } from './ssv.ts';

function ecKeys() {
  const pair = generateKeyPairSync('ec', { namedCurve: 'P-256' });
  return {
    node: pair.privateKey,
    pkcs8: pair.privateKey.export({ type: 'pkcs8', format: 'der' }).toString('base64'),
    spki: pair.publicKey.export({ type: 'spki', format: 'der' }).toString('base64'),
  };
}

test('a DER signature made like Google and Java do is read by Web Crypto', async () => {
  const keys = ecKeys();
  for (let i = 0; i < 20; i++) {
    const data = `payload-${i}`;
    const der = nodeSign('sha256', Buffer.from(data), { key: keys.node, dsaEncoding: 'der' });
    const raw = derToRaw(new Uint8Array(der));
    assert.ok(await verify(data, raw, await importPublicKey(keys.spki)));
    assert.deepEqual(Buffer.from(rawToDer(raw)), der);
  }
});

test('a JWS is accepted with its key only, and not once altered', async () => {
  const keys = ecKeys();
  const other = ecKeys();
  const privateKey = await importPrivateKey(keys.pkcs8);
  const token = await signJws({ hello: 'world' }, privateKey, 'k');
  assert.deepEqual(await verifyJws(token, await publicKeyOf(privateKey)), { hello: 'world' });
  assert.equal(await verifyJws(token, await importPublicKey(other.spki)), null);
  const [header, , signature] = token.split('.');
  const forged = base64url.encode(new TextEncoder().encode('{"hello":"admin"}'));
  assert.equal(await verifyJws(`${header}.${forged}.${signature}`, await publicKeyOf(privateKey)), null);
  assert.equal(await verifyJws('not.a.token', await publicKeyOf(privateKey)), null);
});

test('an AdMob callback is verified over everything before the signature', async () => {
  const keys = ecKeys();
  const privateKey = await importPrivateKey(keys.pkcs8);
  const verifiers = new Map([['7', await publicKeyOf(privateKey)]]);
  const query = await signSsv({ custom_data: 'kente-royal', transaction_id: 'abc', user_id: 'u' }, privateKey, 7);
  assert.equal(splitSsv(query)?.keyId, '7');
  assert.ok(await verifySsv(query, verifiers));
  assert.equal(await verifySsv(query.replace('kente-royal', 'rose-velvet'), verifiers), false);
  assert.equal(await verifySsv(query.replace('key_id=7', 'key_id=8'), verifiers), false);
  assert.equal(await verifySsv('custom_data=x&user_id=u', verifiers), false);
});

test('an AdMob callback signed by Node in DER, as AdMob does, passes', async () => {
  const keys = ecKeys();
  const content = 'ad_network=1&custom_data=kente-royal&transaction_id=t1&user_id=u';
  const der = nodeSign('sha256', Buffer.from(content), { key: keys.node, dsaEncoding: 'der' });
  const query = `${content}&signature=${base64url.encode(new Uint8Array(der))}&key_id=3`;
  assert.ok(await verifySsv(query, new Map([['3', await importPublicKey(keys.spki)]])));
});

const row = (overrides: Partial<RightRow>): RightRow => ({
  scope: 'content',
  source: 'purchase',
  starts_at: '2026-12-01T00:00:00Z',
  ends_at: null,
  theme: null,
  sticker_pack: null,
  font: null,
  sound: null,
  ...overrides,
});

test('rights in force: one per item, the longest wins, expired and future ones are left out', () => {
  const now = Date.parse('2026-12-10T12:00:00Z') / 1000;
  const rights = activeRights([
    row({ theme: { slug: 'kente-royal' }, source: 'reward', ends_at: '2026-12-11T00:00:00Z' }),
    row({ theme: { slug: 'kente-royal' } }),
    row({ theme: { slug: 'rose-velvet' }, source: 'reward', ends_at: '2026-12-10T11:00:00Z' }),
    row({ theme: { slug: 'cyber-arena' }, starts_at: '2026-12-11T00:00:00Z' }),
    row({ scope: 'remove_ads' }),
    row({ sticker_pack: { slug: 'hello-words' } }),
  ], now);
  assert.deepEqual(rights, [
    { scope: 'content', kind: 'sticker_pack', slug: 'hello-words', source: 'purchase', until: null },
    { scope: 'content', kind: 'theme', slug: 'kente-royal', source: 'purchase', until: null },
    { scope: 'remove_ads', source: 'purchase', until: null },
  ]);
});

test('the rights token carries the rights and expires after 30 days', async () => {
  const keys = ecKeys();
  const privateKey = await importPrivateKey(keys.pkcs8);
  const rights = [{ scope: 'remove_ads' as const, source: 'purchase' as const, until: null }];
  const payload = await verifyJws(await rightsToken(rights, privateKey, 1000), await publicKeyOf(privateKey));
  assert.deepEqual(payload, { v: 1, iat: 1000, exp: 1000 + TOKEN_LIFETIME_SECONDS, rights });
});

/** The simulation's memory, in a map. */
function memory(): MockMemory & { kept: Map<string, PlaySubscription> } {
  const kept = new Map<string, PlaySubscription>();
  return { kept, read: (key) => Promise.resolve(kept.get(key) ?? null), write: (key, sub) => Promise.resolve(void kept.set(key, sub)) };
}

test('an active subscription that renews itself lasts offline as long as the signed copy', () => {
  const now = Date.parse('2026-12-10T12:00:00Z') / 1000;
  const plus = (state: string, auto_renewing: boolean) =>
    row({ scope: 'plus', source: 'subscription', ends_at: '2026-12-20T12:00:00Z', subscription: { state, auto_renewing } });
  const until = (r: RightRow) => activeRights([r], now)[0]?.until;
  assert.equal(until(plus('active', true)), now + TOKEN_LIFETIME_SECONDS);
  assert.equal(until(plus('canceled', false)), Date.parse('2026-12-20T12:00:00Z') / 1000);
  assert.equal(until(plus('grace_period', true)), Date.parse('2026-12-20T12:00:00Z') / 1000);
  assert.equal(activeRights([{ ...plus('on_hold', true), ends_at: '2026-12-10T11:00:00Z' }], now).length, 0);
});

test('a Google Play subscription is read in the terms of the database', () => {
  const now = Date.parse('2026-12-10T12:00:00Z');
  const active = mockSubscription('kz_plus', 'GPA.1', false, now);
  assert.deepEqual(readSubscription(active, now), {
    productId: 'kz_plus',
    state: 'active',
    autoRenewing: true,
    startedAt: '2026-12-10T12:00:00.000Z',
    expiresAt: '2027-01-09T12:00:00.000Z',
    orderId: 'GPA.1',
    linkedToken: null,
    acknowledged: false,
  });
  const pending = readSubscription(mockSubscription('kz_plus', 'GPA.2', true, now), now)!;
  assert.equal(pending.state, 'pending');
  assert.equal(pending.expiresAt, pending.startedAt, 'no dates while the payment is pending');
  assert.equal(readSubscription({ ...active, subscriptionState: 'SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED' }, now)?.state, 'expired');
  assert.equal(readSubscription({ ...active, subscriptionState: 'SUBSCRIPTION_STATE_UNSPECIFIED' }, now), null);
});

test('the simulated subscription lives the way Google Play makes it live', () => {
  let now = Date.parse('2026-12-10T12:00:00Z');
  const day = 24 * 3600 * 1000;
  let sub = mockSubscription('kz_plus', 'GPA.7', false, now);
  const step = (event: Parameters<typeof mockTransition>[1], notification: number | 'voided', state: string) => {
    const next = mockTransition(sub, event, now);
    assert.ok(next, event);
    assert.equal(next.notification, notification, event);
    assert.equal(next.subscription.subscriptionState, `SUBSCRIPTION_STATE_${state}`, event);
    sub = next.subscription;
  };
  const expiry = () => Date.parse(sub.lineItems[0].expiryTime!);
  step('renew', 2, 'ACTIVE');
  assert.equal(sub.latestOrderId, 'GPA.7..0');
  assert.equal(expiry(), now + 60 * day);
  now += 60 * day;
  step('payment_declined', 6, 'IN_GRACE_PERIOD');
  assert.equal(expiry(), now + 3 * day, 'access kept during the grace period');
  step('hold', 5, 'ON_HOLD');
  assert.equal(mockTransition(sub, 'cancel', now), null, 'nothing to cancel while on hold');
  step('recover', 1, 'ACTIVE');
  assert.equal(sub.latestOrderId, 'GPA.7..1');
  step('cancel', 3, 'CANCELED');
  assert.equal(sub.lineItems[0].autoRenewingPlan?.autoRenewEnabled, false);
  step('restart', 7, 'ACTIVE');
  step('refund', 'voided', 'EXPIRED');
  assert.equal(mockTransition(sub, 'expire', now), null);

  let pending = mockSubscription('kz_plus', 'GPA.8', true, now);
  assert.equal(mockTransition(pending, 'renew', now), null);
  pending = mockTransition(pending, 'pay', now)!.subscription;
  assert.equal(pending.subscriptionState, 'SUBSCRIPTION_STATE_ACTIVE');
  assert.equal(pending.startTime, new Date(now).toISOString());
  assert.equal(mockTransition(mockSubscription('kz_plus', 'GPA.9', true, now), 'abandon', now)?.notification, 20);
  assert.equal(nextOrderId('GPA.1..9'), 'GPA.1..10');
});

test('the simulated store accepts its own tokens for the right product only', async () => {
  const keys = ecKeys();
  const privateKey = await importPrivateKey(keys.pkcs8);
  const store = mockPlay(await publicKeyOf(privateKey), memory());
  const token = await mockToken(
    { productId: 'kz_remove_ads', orderId: 'GPA.MOCK-1', purchaseTime: 5, account: await sha256Hex('u') },
    privateKey,
  );
  assert.deepEqual(await store.purchase('kz_remove_ads', token), {
    purchaseState: 0,
    acknowledgementState: 0,
    orderId: 'GPA.MOCK-1',
    purchaseTimeMillis: '5',
  });
  assert.equal(await store.purchase('kz_theme_kente_royal', token), null);
  const other = mockPlay(await importPublicKey(ecKeys().spki), memory());
  assert.equal(await other.purchase('kz_remove_ads', token), null);
  assert.equal(await store.purchase('kz_remove_ads', 'real-play-token'), null);
});

test('the simulated store reads its subscriptions from its memory and acknowledges them', async () => {
  const privateKey = await importPrivateKey(ecKeys().pkcs8);
  const kept = memory();
  const store = mockPlay(await publicKeyOf(privateKey), kept);
  const token = await mockToken({ productId: 'kz_plus', orderId: 'GPA.1', purchaseTime: 5, account: 'a' }, privateKey);
  assert.equal(await store.subscription(token), null, 'unknown until the simulation keeps it');
  await kept.write(await sha256Hex(token), mockSubscription('kz_plus', 'GPA.1', false, 5));
  assert.equal((await store.subscription(token))?.subscriptionState, 'SUBSCRIPTION_STATE_ACTIVE');
  await store.acknowledgeSubscription('kz_plus', token);
  assert.equal((await store.subscription(token))?.acknowledgementState, 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED');
  assert.equal(store.environment((await store.subscription(token))!), 'mock');
});

test('Google Play: signed OAuth grant, purchase read and acknowledged', async () => {
  const rsa = generateKeyPairSync('rsa', { modulusLength: 2048 });
  const account = {
    client_email: 'billing@keyzavia.iam.gserviceaccount.com',
    private_key: rsa.privateKey.export({ type: 'pkcs8', format: 'pem' }).toString(),
    token_uri: 'https://oauth2.googleapis.com/token',
  };
  const calls: { url: string; init?: RequestInit }[] = [];
  const fetcher = (async (url: string, init?: RequestInit) => {
    calls.push({ url, init });
    if (url === account.token_uri) return Response.json({ access_token: 'at-1' });
    if (url.endsWith(':acknowledge')) return new Response(null, { status: 204 });
    if (url.includes('/tokens/unknown')) return new Response('{}', { status: 400 });
    return Response.json({ purchaseState: 0, acknowledgementState: 0, purchaseTimeMillis: '1', purchaseType: 0 });
  }) as typeof fetch;
  const store = googlePlay(
    'com.keyzavia.app',
    Buffer.from(JSON.stringify(account)).toString('base64'),
    fetcher,
  );
  const purchase = await store.purchase('kz_remove_ads', 'tok/1');
  assert.equal(purchase?.purchaseState, 0);
  assert.equal(store.environment(purchase!), 'test');
  assert.equal(await store.purchase('kz_remove_ads', 'unknown'), null);
  await store.acknowledge('kz_remove_ads', 'tok/1');

  const grant = new URLSearchParams(String(calls[0].init?.body));
  assert.equal(grant.get('grant_type'), 'urn:ietf:params:oauth:grant-type:jwt-bearer');
  const claims = JSON.parse(Buffer.from(grant.get('assertion')!.split('.')[1], 'base64url').toString());
  assert.equal(claims.scope, 'https://www.googleapis.com/auth/androidpublisher');
  assert.equal(claims.iss, account.client_email);
  assert.equal(
    calls[1].url,
    'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.keyzavia.app/purchases/products/kz_remove_ads/tokens/tok%2F1',
  );
  assert.equal((calls[1].init?.headers as Record<string, string>).Authorization, 'Bearer at-1');
  assert.equal(calls.filter((c) => c.url === account.token_uri).length, 1, 'the access token is reused');
  assert.equal(calls.at(-1)?.init?.method, 'POST');

  await store.subscription('sub/1');
  await store.acknowledgeSubscription('kz_plus', 'sub/1');
  assert.deepEqual(calls.slice(-2).map((c) => c.url.split('/applications/com.keyzavia.app/')[1]), [
    'purchases/subscriptionsv2/tokens/sub%2F1',
    'purchases/subscriptions/kz_plus/tokens/sub%2F1:acknowledge',
  ]);
  assert.equal(store.environment({ subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE', acknowledgementState: '', lineItems: [], testPurchase: {} }), 'test');
  assert.equal(store.environment({ subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE', acknowledgementState: '', lineItems: [] }), 'production');
});
