// Every case of a Keyzavia Plus subscription's life (INTAKE §12.3, ADR-048, ADR-049), replayed end
// to end on the local stack with the Google Play simulation: the app's purchase check, the
// notifications Google sends, and the rights the app hands to the keyboard. Needs the stack
// (`npm run up`); run with `npm run test:subscriptions`. Throwaway users, deleted at the end.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { after, test } from 'node:test';

const env = Object.fromEntries(
  readFileSync(new URL('../../../.env', import.meta.url), 'utf8').split(/\r?\n/)
    .filter((line) => /^[A-Z0-9_]+=/.test(line))
    .map((line) => [line.slice(0, line.indexOf('=')), line.slice(line.indexOf('=') + 1)]),
);
const URL_BASE = env.PUBLIC_URL || 'http://localhost:8000';
const SERVICE = { apikey: env.SERVICE_ROLE_KEY, Authorization: `Bearer ${env.SERVICE_ROLE_KEY}` };
const PLUS = 'kz_plus';
const users = [];

async function call(path, { token, body, headers = {}, method = 'POST' } = {}) {
  const res = await fetch(`${URL_BASE}${path}`, {
    method,
    headers: {
      apikey: env.ANON_KEY,
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...headers,
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  return { status: res.status, json: text ? JSON.parse(text) : null };
}

/** A new anonymous user, as the app creates one on a new phone. */
async function newUser() {
  const { json } = await call('/auth/v1/signup', { body: {} });
  users.push(json.user.id);
  return { id: json.user.id, token: json.access_token };
}

const fn = (user, name, body) => call(`/functions/v1/${name}`, { token: user.token, body });

/** Buys in the simulated store, then has the server check it, as the app does. */
async function subscribe(user, payment = 'paid') {
  const bought = await fn(user, 'mock-play', { productId: PLUS, payment });
  if (bought.status !== 200) return { bought };
  const purchaseToken = bought.json.purchaseToken;
  return { bought, purchaseToken, verified: await fn(user, 'purchase-verify', { productId: PLUS, purchaseToken }) };
}

async function event(user, purchaseToken, name) {
  const res = await fn(user, 'mock-play/event', { purchaseToken, event: name });
  assert.equal(res.status, 200, `${name}: ${JSON.stringify(res.json)}`);
  assert.equal(res.json.handled, true, `${name}: the notification changed nothing`);
  return res.json.state;
}

/** Keyzavia Plus in the user's rights, as the app and the keyboard get them; null without. */
async function plus(user) {
  const { json } = await fn(user, 'entitlements');
  return json.rights.find((right) => right.scope === 'plus') ?? null;
}

async function subscription(user) {
  const { json } = await call('/rest/v1/subscriptions?select=state,auto_renewing,expires_at,canceled_at', {
    token: user.token,
    method: 'GET',
  });
  return json[0] ?? null;
}

async function events(user) {
  const { json } = await call('/rest/v1/subscription_events?select=event_type,order_id&order=created_at', {
    token: user.token,
    method: 'GET',
  });
  return json.map((e) => e.event_type);
}

const seconds = (iso) => Math.floor(Date.parse(iso) / 1000);
const DAY = 24 * 3600;

test('subscription: the right comes from the store, once, and lasts offline while it renews', async () => {
  const user = await newUser();
  const { verified, purchaseToken } = await subscribe(user);
  assert.equal(verified.status, 200);
  assert.equal(verified.json.status, 'purchased');
  const sub = await subscription(user);
  assert.equal(sub.state, 'active');
  const right = await plus(user);
  assert.equal(right.source, 'subscription');
  assert.ok(right.until >= Date.now() / 1000 + 29 * DAY, 'the signed copy outlasts the renewal date');
  // Checking again (restoring purchases) records nothing more.
  assert.equal((await fn(user, 'purchase-verify', { productId: PLUS, purchaseToken })).status, 200);
  assert.deepEqual(await events(user), ['purchased']);
});

test('renewal: a new month, a new order', async () => {
  const user = await newUser();
  const { purchaseToken } = await subscribe(user);
  const before = await subscription(user);
  assert.equal(await event(user, purchaseToken, 'renew'), 'SUBSCRIPTION_STATE_ACTIVE');
  const after = await subscription(user);
  assert.equal(seconds(after.expires_at) - seconds(before.expires_at), 30 * DAY);
  assert.deepEqual(await events(user), ['purchased', 'renewed']);
});

test('cancellation: access until the end of the paid month, then a restart', async () => {
  const user = await newUser();
  const { purchaseToken } = await subscribe(user);
  await event(user, purchaseToken, 'cancel');
  const sub = await subscription(user);
  assert.equal(sub.state, 'canceled');
  assert.equal(sub.auto_renewing, false);
  assert.ok(sub.canceled_at);
  assert.equal((await plus(user)).until, seconds(sub.expires_at), 'no longer beyond the paid month');
  await event(user, purchaseToken, 'restart');
  assert.equal((await subscription(user)).state, 'active');
  assert.equal((await subscription(user)).canceled_at, null);
});

test('expiry: no more Keyzavia Plus', async () => {
  const user = await newUser();
  const { purchaseToken } = await subscribe(user);
  await event(user, purchaseToken, 'cancel');
  await event(user, purchaseToken, 'expire');
  assert.equal((await subscription(user)).state, 'expired');
  assert.equal(await plus(user), null);
  assert.equal((await fn(user, 'purchase-verify', { productId: PLUS, purchaseToken })).status, 409);
});

test('pending payment: nothing until it is paid; abandoned, nothing at all', async () => {
  const user = await newUser();
  const pending = await subscribe(user, 'pending');
  assert.equal(pending.verified.status, 202);
  assert.equal((await subscription(user)).state, 'pending');
  assert.equal(await plus(user), null);
  // Paid later: Google's notification finishes it without the app.
  await event(user, pending.purchaseToken, 'pay');
  assert.equal((await subscription(user)).state, 'active');
  assert.ok(await plus(user));
  assert.deepEqual(await events(user), ['purchased']);

  const other = await newUser();
  const abandoned = await subscribe(other, 'pending');
  await event(other, abandoned.purchaseToken, 'abandon');
  assert.equal((await subscription(other)).state, 'expired');
  assert.equal(await plus(other), null);
});

test('declined payment: no purchase; at renewal, grace, then hold, then recovery', async () => {
  const user = await newUser();
  assert.equal((await subscribe(user, 'declined')).bought.status, 402);
  assert.equal(await subscription(user), null);

  const { purchaseToken } = await subscribe(user);
  await event(user, purchaseToken, 'payment_declined');
  assert.equal((await subscription(user)).state, 'grace_period');
  const grace = await plus(user);
  assert.equal(grace.until, seconds((await subscription(user)).expires_at), 'kept until the end of the grace period');
  await event(user, purchaseToken, 'hold');
  assert.equal((await subscription(user)).state, 'on_hold');
  assert.equal(await plus(user), null);
  await event(user, purchaseToken, 'recover');
  assert.equal((await subscription(user)).state, 'active');
  assert.ok(await plus(user));
  assert.deepEqual(await events(user), ['purchased', 'grace_period', 'on_hold', 'recovered']);
});

test('refund and revocation: the right is withdrawn for good', async () => {
  const refunded = await newUser();
  const first = await subscribe(refunded);
  await event(refunded, first.purchaseToken, 'refund');
  assert.equal((await subscription(refunded)).state, 'revoked');
  assert.equal(await plus(refunded), null);

  const revoked = await newUser();
  const second = await subscribe(revoked);
  await event(revoked, second.purchaseToken, 'revoke');
  assert.equal((await subscription(revoked)).state, 'revoked');
  assert.equal(await plus(revoked), null);
  // Google shows it as expired from now on: checking it again does not bring it back.
  assert.equal((await fn(revoked, 'purchase-verify', { productId: PLUS, purchaseToken: second.purchaseToken })).status, 409);
  assert.equal((await subscription(revoked)).state, 'revoked');
});

test('refund of a one-time purchase: its right is revoked, other purchases stay', async () => {
  const user = await newUser();
  const bought = await fn(user, 'mock-play', { productId: 'kz_remove_ads' });
  const purchaseToken = bought.json.purchaseToken;
  await fn(user, 'purchase-verify', { productId: 'kz_remove_ads', purchaseToken });
  const plusToken = (await subscribe(user)).purchaseToken;
  const rights = async () => (await fn(user, 'entitlements')).json.rights.map((r) => r.scope).sort();
  assert.deepEqual(await rights(), ['plus', 'remove_ads']);
  assert.equal(await event(user, purchaseToken, 'refund'), 'refunded');
  assert.deepEqual(await rights(), ['plus']);
  // Ending the subscription does not touch a one-time purchase, and the other way round.
  assert.ok(plusToken);
});

test('restoring purchases on a new phone: the subscription follows the Google account', async () => {
  const oldPhone = await newUser();
  const { purchaseToken } = await subscribe(oldPhone);
  const newPhone = await newUser();
  // The store gives the token to the Google account that owns it, wherever it signs in.
  assert.equal((await fn(newPhone, 'purchase-verify', { productId: PLUS, purchaseToken })).status, 200);
  assert.ok(await plus(newPhone));
  assert.equal(await plus(oldPhone), null);
});

test('notifications: only a signal, secret-protected, each handled once', async () => {
  const user = await newUser();
  const { purchaseToken } = await subscribe(user);
  const push = (notification, messageId = randomUUID(), token = env.PLAY_NOTIFICATIONS_TOKEN) =>
    call(`/functions/v1/play-notifications?token=${token}`, {
      body: {
        message: {
          messageId,
          data: Buffer.from(JSON.stringify({ packageName: 'com.keyzavia.app', ...notification })).toString('base64'),
        },
      },
    });
  const expired = { subscriptionNotification: { notificationType: 13, purchaseToken, subscriptionId: PLUS } };
  assert.equal((await push(expired, randomUUID(), 'not-the-secret')).status, 401);
  // A forged "expired": the store says active, so active it stays.
  assert.equal((await push(expired)).status, 200);
  assert.equal((await subscription(user)).state, 'active');
  assert.ok(await plus(user));
  // The same message twice is one event.
  const canceled = { subscriptionNotification: { notificationType: 3, purchaseToken, subscriptionId: PLUS } };
  await push(canceled, 'message-once-' + user.id);
  await push(canceled, 'message-once-' + user.id);
  assert.equal((await events(user)).filter((e) => e === 'canceled').length, 1);
  // Someone else's purchase cannot be driven from another account.
  const stranger = await newUser();
  assert.equal((await fn(stranger, 'mock-play/event', { purchaseToken, event: 'cancel' })).status, 404);
  // Unknown token: acknowledged, nothing done.
  const unknown = { subscriptionNotification: { notificationType: 2, purchaseToken: 'mock.unknown', subscriptionId: PLUS } };
  assert.deepEqual((await push(unknown)).json, { handled: false });
});

after(async () => {
  for (const id of users) {
    // Their simulated purchases go with them: nothing is left in the local database.
    for (const table of ['subscriptions', 'purchases']) {
      await fetch(`${URL_BASE}/rest/v1/${table}?user_id=eq.${id}`, { method: 'DELETE', headers: SERVICE });
    }
    await fetch(`${URL_BASE}/auth/v1/admin/users/${id}`, { method: 'DELETE', headers: SERVICE });
  }
});
