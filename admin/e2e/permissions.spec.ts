import { expect, test } from '@playwright/test';
import { addSecondFactor, api, createAccount, deleteAccount, passwordSession, type TestAccount } from './support';

/**
 * The rules are enforced by the database (RLS), not by the screens: these checks call the API
 * directly, with the sessions the back-office would hold.
 */
const accounts: TestAccount[] = [];
const categories: string[] = [];
test.afterAll(async () => {
  for (const slug of categories) await api(`/rest/v1/categories?slug=eq.${slug}`, { method: 'DELETE' });
  for (const account of accounts) await deleteAccount(account.id);
});

const newCategory = () => {
  const slug = `e2e-${Date.now().toString(36)}`;
  categories.push(slug);
  return JSON.stringify({ slug, name: { en: 'E2E' } });
};

test('without the second factor an administrator can change nothing', async () => {
  const account = await createAccount('super_admin');
  accounts.push(account);
  const aal1 = await passwordSession(account);

  const own = await api(`/rest/v1/administrators?user_id=eq.${account.id}&select=user_id`, { as: aal1 });
  expect(await own.json()).toHaveLength(1);
  expect((await api('/rest/v1/categories', { method: 'POST', body: newCategory(), as: aal1 })).status).toBe(403);
  expect((await api('/rest/v1/rpc/admin_dashboard', { method: 'POST', body: '{"days":7}', as: aal1 })).status).toBe(403);
  expect(await (await api('/rest/v1/audit_logs?select=id&limit=1', { as: aal1 })).json()).toEqual([]);

  const aal2 = await addSecondFactor(aal1);
  expect((await api('/rest/v1/categories', { method: 'POST', body: newCategory(), as: aal2 })).status).toBe(201);
  expect((await api('/rest/v1/rpc/admin_dashboard', { method: 'POST', body: '{"days":7}', as: aal2 })).status).toBe(200);
});

test('only a super administrator manages administrators', async () => {
  const admin = await createAccount('admin');
  const superAdmin = await createAccount('super_admin');
  accounts.push(admin, superAdmin);
  const rename = (token: string, id: string) =>
    api(`/rest/v1/administrators?user_id=eq.${id}`, {
      method: 'PATCH',
      body: JSON.stringify({ display_name: 'Renamed E2E' }),
      headers: { Prefer: 'return=representation' },
      as: token,
    }).then((r) => r.json());

  const adminSession = await addSecondFactor(await passwordSession(admin));
  expect(await rename(adminSession, admin.id)).toEqual([]);
  expect(await rename(adminSession, superAdmin.id)).toEqual([]);

  const superSession = await addSecondFactor(await passwordSession(superAdmin));
  expect(await rename(superSession, admin.id)).toHaveLength(1);
});

test('the app (anonymous) sees no purchase, administrator or audit entry', async () => {
  for (const table of ['purchases', 'subscriptions', 'administrators', 'audit_logs']) {
    expect(await (await api(`/rest/v1/${table}?select=*&limit=1`, { as: 'anon' })).json()).toEqual([]);
  }
});
