// What the end-to-end tests share: the local stack's addresses and keys (.env), HTTP calls made as
// the app makes them, and throwaway users deleted at the end. Needs the stack (`npm run up`).
import { readFileSync } from 'node:fs';

export const env = Object.fromEntries(
  readFileSync(new URL('../../../.env', import.meta.url), 'utf8').split(/\r?\n/)
    .filter((line) => /^[A-Z0-9_]+=/.test(line))
    .map((line) => [line.slice(0, line.indexOf('=')), line.slice(line.indexOf('=') + 1)]),
);
export const URL_BASE = env.PUBLIC_URL || 'http://localhost:8000';
export const SERVICE = { apikey: env.SERVICE_ROLE_KEY, Authorization: `Bearer ${env.SERVICE_ROLE_KEY}` };
/** Users created by the test file, to delete at the end. */
export const users = [];

export async function call(path, { token, body, headers = {}, method = 'POST' } = {}) {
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
export async function newUser() {
  const { json } = await call('/auth/v1/signup', { body: {} });
  users.push(json.user.id);
  return { id: json.user.id, token: json.access_token };
}
