import { expect, type Page } from '@playwright/test';
import { randomBytes, randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { TOTP } from 'otpauth';

/**
 * Helpers of the end-to-end tests. Accounts are throwaway ones (random address and password),
 * made with the local service key read from the root .env (never printed); the demo
 * administrators and their password are never used.
 */
const env: Record<string, string> = Object.fromEntries(
  readFileSync(new URL('../../.env', import.meta.url), 'utf8')
    .split(/\r?\n/)
    .filter((line) => /^[A-Z0-9_]+=/.test(line))
    .map((line) => {
      const at = line.indexOf('=');
      return [line.slice(0, at), line.slice(at + 1).trim().replace(/^(['"])(.*)\1$/, '$2')];
    }),
);

export const API_URL = env.PUBLIC_URL || 'http://localhost:8000';

export interface TestAccount {
  id: string;
  email: string;
  password: string;
}

/** A call to the API as the service (`key` absent), a user (their token) or the app (`'anon'`). */
export async function api(path: string, init: RequestInit & { as?: string } = {}): Promise<Response> {
  const { as, ...rest } = init;
  const key = as ? env.ANON_KEY : env.SERVICE_ROLE_KEY;
  const token = as && as !== 'anon' ? as : key;
  return fetch(`${API_URL}${path}`, {
    ...rest,
    headers: { apikey: key, Authorization: `Bearer ${token}`, 'Content-Type': 'application/json', ...rest.headers },
  });
}

async function ok(response: Promise<Response>): Promise<Response> {
  const r = await response;
  if (!r.ok) throw new Error(`${r.url}: ${r.status} ${await r.text()}`);
  return r;
}

/** A confirmed account; with a role, also an active administrator. */
export async function createAccount(role: 'admin' | 'super_admin' | null): Promise<TestAccount> {
  const email = `e2e-${randomUUID().slice(0, 8)}@keyzavia.test`;
  const password = randomBytes(18).toString('base64url');
  const body = JSON.stringify({ email, password, email_confirm: true });
  const user = await (await ok(api('/auth/v1/admin/users', { method: 'POST', body }))).json();
  if (role) {
    const [{ id: roleId }] = await (await ok(api(`/rest/v1/roles?slug=eq.${role}&select=id`))).json();
    await ok(
      api('/rest/v1/administrators', {
        method: 'POST',
        body: JSON.stringify({ user_id: user.id, role_id: roleId, display_name: 'Test E2E' }),
      }),
    );
  }
  return { id: user.id, email, password };
}

export async function deleteAccount(id: string): Promise<void> {
  await ok(api(`/auth/v1/admin/users/${id}`, { method: 'DELETE' }));
}

/** The current 6-digit code of an authenticator app holding this secret. */
export const totp = (secret: string) => new TOTP({ secret }).generate();

/** A session as the app's sign-in gives it, without the second factor (aal1). */
export async function passwordSession(account: TestAccount): Promise<string> {
  const body = JSON.stringify({ email: account.email, password: account.password });
  const r = await ok(api('/auth/v1/token?grant_type=password', { method: 'POST', body, as: 'anon' }));
  return (await r.json()).access_token;
}

/** Sets up the authenticator for this session and returns the session raised to aal2. */
export async function addSecondFactor(token: string): Promise<string> {
  const post = (path: string, body: object) =>
    ok(api(`/auth/v1/${path}`, { method: 'POST', body: JSON.stringify(body), as: token })).then((r) => r.json());
  const factor = await post('factors', { factor_type: 'totp' });
  const challenge = await post(`factors/${factor.id}/challenge`, {});
  const verified = await post(`factors/${factor.id}/verify`, { challenge_id: challenge.id, code: totp(factor.totp.secret) });
  return verified.access_token;
}

/** Removes a theme and its files (service key: the back-office never deletes a theme). */
export async function deleteTheme(slug: string): Promise<void> {
  const [theme] = await (await ok(api(`/rest/v1/themes?slug=eq.${slug}&select=id,theme_assets(kind,path)`))).json();
  if (!theme) return;
  const assets: { kind: string; path: string }[] = theme.theme_assets;
  // Previews and thumbnails are public (catalog); the background is paid content (content).
  for (const [bucket, background] of [['catalog', false], ['content', true]] as const) {
    const prefixes = assets.filter((a) => (a.kind === 'background') === background).map((a) => a.path);
    if (prefixes.length) {
      await ok(api(`/storage/v1/object/${bucket}`, { method: 'DELETE', body: JSON.stringify({ prefixes }) }));
    }
  }
  await ok(api(`/rest/v1/themes?id=eq.${theme.id}`, { method: 'DELETE' }));
}

/** Fills in the sign-in page; the password step only. */
export async function submitPassword(page: Page, account: TestAccount, password = account.password): Promise<void> {
  await page.goto('/login');
  await page.getByLabel('E-mail').fill(account.email);
  await page.getByLabel('Mot de passe', { exact: true }).fill(password);
  await Promise.all([
    page.waitForResponse((r) => r.url().includes('/auth/v1/token')),
    page.getByRole('button', { name: 'Se connecter' }).click(),
  ]);
}

export async function typeCode(page: Page, code: string): Promise<void> {
  await page.locator('input[autocomplete="one-time-code"]').first().click();
  await page.keyboard.type(code);
}

/** Signs in a new administrator, setting up the authenticator; returns its secret. */
export async function signInFirstTime(page: Page, account: TestAccount): Promise<string> {
  await submitPassword(page, account);
  const secret = (await page.getByTestId('totp-secret').textContent())!.trim();
  await typeCode(page, totp(secret));
  await expect(page.getByRole('heading', { name: 'Tableau de bord' })).toBeVisible();
  return secret;
}
