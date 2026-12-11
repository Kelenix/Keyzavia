// The optional account (INTAKE §5, §19, §23, ADR-052 to ADR-054), replayed end to end on the local
// stack: an anonymous user keeps everything when adding an e-mail, signs in again with a code,
// keeps its favorites, settings and choices for itself, sends statistics only with consent, and
// deletes the account from the web page as from the app.
// Codes are read in the local mail catcher (Mailpit). Needs the stack (`npm run up`); run with
// `npm run test:accounts`. Throwaway users, deleted at the end.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, test } from 'node:test';

import { call, env, newUser, SERVICE, URL_BASE, users } from './stack.mjs';

const MAILPIT = `http://localhost:${env.MAILPIT_PORT || 8025}/api/v1`;
const WEB = env.WEB_URL || 'http://localhost:3002';
const address = (name) => `${name}-${randomUUID().slice(0, 8)}@keyzavia.test`;

/** The last e-mail sent to [to], waited for a few seconds; null if none comes. */
async function mail(to, tries = 20) {
  for (let i = 0; i < tries; i++) {
    const { messages } = await (await fetch(`${MAILPIT}/search?query=${encodeURIComponent(`to:"${to}"`)}`)).json();
    if (messages?.length) return (await fetch(`${MAILPIT}/message/${messages[0].ID}`)).json();
    await new Promise((resolve) => setTimeout(resolve, 250));
  }
  return null;
}
const codeOf = (message) => message.Text.match(/\b(\d{6})\b/)[1];

/** An account with an e-mail, as if made earlier on another phone. */
async function account(locale) {
  const email = address('account');
  const { json } = await call('/auth/v1/admin/users', {
    headers: SERVICE,
    body: { email, email_confirm: true, user_metadata: { locale } },
  });
  users.push(json.id);
  return { id: json.id, email };
}

/** Signs in with the code sent by e-mail, as the app and the deletion page do. */
async function signIn(email) {
  assert.equal((await call('/auth/v1/otp', { body: { email, create_user: false } })).status, 200);
  const message = await mail(email);
  const { status, json } = await call('/auth/v1/verify', { body: { type: 'email', email, token: codeOf(message) } });
  assert.equal(status, 200);
  return { id: json.user.id, token: json.access_token, message };
}

const rpc = (user, name, args) => call(`/rest/v1/rpc/${name}`, { token: user.token, body: args });
/** Installations the tests declared: their statistics, kept apart from users, are deleted at the end. */
const installations = [];
const recordActivity = (user, installation) => installations.push(installation) && rpc(user, 'record_activity', {
  p_installation: installation, p_app_version: '1.0.0', p_os_version: '15', p_locale: 'fr', p_keyboard_enabled: true,
});
const recordEvents = (user, installation, events) =>
  rpc(user, 'record_events', { p_installation: installation, p_app_version: '1.0.0', p_events: events });

async function viewed() {
  const { json } = await call('/rest/v1/themes?select=id&status=eq.published&limit=1', { method: 'GET' });
  return { name: 'theme_viewed', properties: { theme_id: json[0].id }, occurredAt: new Date().toISOString() };
}

/** An adult who turned statistics on, as in Profile › Privacy. */
async function consent(user) {
  await call(`/rest/v1/profiles?id=eq.${user.id}`, { method: 'PATCH', token: user.token, body: { age_range: 'adult' } });
  const given = await call('/rest/v1/consents', {
    token: user.token,
    body: { purpose: 'analytics', granted: true, policy_version: '2026-12-10' },
  });
  assert.equal(given.status, 201);
}

test('an anonymous user adds an e-mail with a code and keeps the same account', async () => {
  const user = await newUser();
  const email = address('link');
  const asked = await call('/auth/v1/user', { method: 'PUT', token: user.token, body: { email, data: { locale: 'fr' } } });
  assert.equal(asked.status, 200);
  const message = await mail(email);
  assert.match(message.Subject, /^Ton code Keyzavia : \d{6}$/);
  assert.match(message.Text, /Voici ton code Keyzavia/);

  const { status, json } = await call('/auth/v1/verify', { body: { type: 'email_change', email, token: codeOf(message) } });
  assert.equal(status, 200);
  assert.deepEqual([json.user.id, json.user.is_anonymous, json.user.email], [user.id, false, email]);
});

test('an account signs in again on another phone with a code in its language', async () => {
  const { id, email } = await account('it');
  assert.equal((await call('/auth/v1/otp', { body: { email, create_user: false } })).status, 200);
  const message = await mail(email);
  assert.match(message.Subject, /^Il tuo codice Keyzavia: \d{6}$/);
  const wrong = codeOf(message) === '000000' ? '111111' : '000000';
  assert.notEqual((await call('/auth/v1/verify', { body: { type: 'email', email, token: wrong } })).status, 200,
    'a wrong code opens nothing');

  const { status, json } = await call('/auth/v1/verify', { body: { type: 'email', email, token: codeOf(message) } });
  assert.deepEqual([status, json.user.id], [200, id]);
  const again = await call('/auth/v1/verify', { body: { type: 'email', email, token: codeOf(message) } });
  assert.notEqual(again.status, 200, 'a code works once');
});

test('an unknown address gets no e-mail and no account', async () => {
  const email = address('nobody');
  const res = await call('/auth/v1/otp', { body: { email, create_user: false } });
  assert.equal(res.status, 422);
  assert.equal(await mail(email, 8), null);
});

test('favorites, keyboard settings and choices follow the session, each user only their own', async () => {
  const [mine, other] = [await newUser(), await newUser()];
  const { json: themes } = await call('/rest/v1/themes?select=id&status=eq.published&limit=2', { method: 'GET' });
  const favorites = (user) => call('/rest/v1/favorites?select=theme_id&theme_id=not.is.null', { method: 'GET', token: user.token });

  // As the app sends them (account_api.dart): rows added, then one removed.
  const added = await call('/rest/v1/favorites', { token: mine.token, body: themes.map((t) => ({ theme_id: t.id })) });
  assert.equal(added.status, 201);
  const removed = await call(`/rest/v1/favorites?theme_id=in.(${themes[1].id})`, { method: 'DELETE', token: mine.token });
  assert.equal(removed.status, 204);
  assert.deepEqual((await favorites(mine)).json, [{ theme_id: themes[0].id }]);

  // Another user sees none of them and removes none.
  assert.deepEqual((await favorites(other)).json, []);
  await call(`/rest/v1/favorites?theme_id=eq.${themes[0].id}`, { method: 'DELETE', token: other.token });
  assert.equal((await favorites(mine)).json.length, 1);

  // Settings: the document written for the keyboard, saved again on each change.
  const save = (settings) => call('/rest/v1/user_preferences', {
    token: mine.token,
    headers: { Prefer: 'resolution=merge-duplicates' },
    body: { settings },
  });
  assert.ok((await save({ languages: ['fr'], heightScale: 1 })).status < 300);
  assert.ok((await save({ languages: ['it'], sound: { enabled: true, volume: 0.5 } })).status < 300);
  const { json: [row] } = await call('/rest/v1/user_preferences?select=settings', { method: 'GET', token: mine.token });
  assert.deepEqual(row.settings, { languages: ['it'], sound: { enabled: true, volume: 0.5 } });
  assert.equal((await save({ languages: ['it'], note: 'hello' })).status, 400, 'no free text');

  // Choices: one's own profile and consents only.
  await call(`/rest/v1/profiles?id=eq.${mine.id}`, { method: 'PATCH', token: other.token, body: { age_range: 'under_18' } });
  const { json: [profile] } = await call(`/rest/v1/profiles?id=eq.${mine.id}&select=age_range`, { method: 'GET', headers: SERVICE });
  assert.equal(profile.age_range, null);
  const forged = await call('/rest/v1/consents', {
    token: other.token,
    body: { user_id: mine.id, purpose: 'analytics', granted: true, policy_version: '2026-12-10' },
  });
  assert.equal(forged.status, 403);
});

test('usage statistics are sent only by an adult who said yes', async () => {
  const user = await newUser();
  const installation = randomUUID();
  assert.ok((await recordActivity(user, installation)).status < 300);
  assert.equal((await recordEvents(user, installation, [await viewed()])).status, 403);

  await consent(user);
  const sent = await recordEvents(user, installation, [await viewed(), await viewed()]);
  assert.deepEqual([sent.status, sent.json], [200, 2]);
  const typed = { name: 'theme_viewed', properties: { text: 'hello' }, occurredAt: new Date().toISOString() };
  assert.equal((await recordEvents(user, installation, [typed])).status, 400, 'no other property, no text');
  assert.equal((await recordEvents(user, randomUUID(), [await viewed()])).status, 403, 'only for their own phone');
});

test('deleting an account from the web page erases it and its data', async () => {
  const { id, email } = await account('fr');
  const session = await signIn(email);
  const installation = randomUUID();
  await recordActivity(session, installation);
  await consent(session);
  assert.equal((await recordEvents(session, installation, [await viewed()])).status, 200);

  const deleted = await call('/functions/v1/account-delete', { token: session.token, body: {} });
  assert.deepEqual([deleted.status, deleted.json], [200, { deleted: true }]);
  assert.equal((await call(`/auth/v1/admin/users/${id}`, { method: 'GET', headers: SERVICE })).status, 404);
  for (const table of ['devices', 'analytics_events']) {
    const { json } = await call(`/rest/v1/${table}?installation_id=eq.${installation}&select=installation_id`, {
      method: 'GET',
      headers: SERVICE,
    });
    assert.deepEqual(json, [], `${table} left behind`);
  }
  const again = await call('/functions/v1/account-delete', { token: session.token, body: {} });
  assert.equal(again.status, 401, 'its session no longer opens anything');
});

test('an administrator account cannot be deleted from the app', async () => {
  const user = await newUser();
  const [role] = (await call('/rest/v1/roles?slug=eq.admin&select=id', { method: 'GET', headers: SERVICE })).json;
  const made = await call('/rest/v1/administrators', {
    headers: SERVICE,
    body: { user_id: user.id, role_id: role.id, display_name: 'E2E' },
  });
  assert.equal(made.status, 201);
  const refused = await call('/functions/v1/account-delete', { token: user.token, body: {} });
  assert.deepEqual([refused.status, refused.json], [403, { error: 'administrator_account' }]);
});

test('a store reviewer signs in with the fixed code and holds every paid content (ADR-062)', async () => {
  const phone = await newUser();
  const access = (code) =>
    call('/functions/v1/review-access', { token: phone.token, body: { email: env.REVIEW_ACCESS_EMAIL, code } });
  assert.equal((await call('/functions/v1/review-access', { body: {} })).status, 401);
  assert.deepEqual((await access('000000')).json, { error: 'wrong_code' });

  const { status, json } = await access(env.REVIEW_ACCESS_CODE);
  assert.equal(status, 200);
  const session = await call('/auth/v1/verify', { body: { type: 'magiclink', token_hash: json.tokenHash } });
  assert.equal(session.status, 200);
  assert.equal(session.json.user.email, env.REVIEW_ACCESS_EMAIL);
  users.push(session.json.user.id);

  const { json: held } = await call('/functions/v1/entitlements', { token: session.json.access_token, body: {} });
  const scopes = new Set(held.rights.map((right) => right.scope));
  assert.deepEqual([...scopes].sort(), ['content', 'plus', 'remove_ads']);
  const { json: sales } = await call(
    `/rest/v1/purchases?user_id=eq.${session.json.user.id}&environment=neq.test&select=id`,
    { method: 'GET', headers: SERVICE },
  );
  assert.deepEqual(sales, []);
});

test('the privacy policy and the deletion page are public', async () => {
  assert.equal((await fetch(`${WEB}/`)).status, 200);
  const privacy = await fetch(`${WEB}/privacy.html`);
  assert.equal(privacy.status, 200);
  assert.match(await privacy.text(), /Kelenix/);
  const page = await fetch(`${WEB}/delete-account.html`);
  assert.equal(page.status, 200);
  assert.match(page.headers.get('content-security-policy'), /frame-ancestors 'none'/);
  assert.ok((await (await fetch(`${WEB}/config.js`)).text()).includes(URL_BASE));
});

after(async () => {
  await call(`/rest/v1/analytics_events?installation_id=in.(${installations.join(',')})`, {
    method: 'DELETE',
    headers: SERVICE,
  });
  for (const id of users) {
    await fetch(`${URL_BASE}/auth/v1/admin/users/${id}`, { method: 'DELETE', headers: SERVICE });
  }
});
