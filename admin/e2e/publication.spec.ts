import { expect, test } from '@playwright/test';
import { fileURLToPath } from 'node:url';
import { api, API_URL, createAccount, deleteAccount, deleteTheme, signInFirstTime, type TestAccount } from './support';

const BACKGROUND = fileURLToPath(new URL('../../assets/themes/black-marble/background.png', import.meta.url));

let account: TestAccount;
const slug = `e2e-${Date.now().toString(36)}`;
test.afterAll(async () => {
  await deleteTheme(slug);
  if (account) await deleteAccount(account.id);
});

/** Acceptance criterion of §15: a theme published from the back-office reaches the app, no release needed. */
test('a theme made and published in the back-office is in the app catalog', async ({ page }) => {
  account = await createAccount('admin');
  await signInFirstTime(page, account);

  await page.goto('/themes/new');
  await page.getByLabel('Nom (Anglais)').fill(slug.toUpperCase());
  await page.getByLabel('Description (Anglais)').fill('Made by the end-to-end tests.');
  await expect(page.getByLabel('Identifiant')).toHaveValue(slug);
  await page.getByRole('combobox', { name: 'Catégorie' }).click();
  await page.getByRole('option', { name: 'Kawaii' }).click();

  await page.getByRole('tab', { name: 'Apparence' }).click();
  await page.getByText('Image', { exact: true }).click();
  await page.locator('input[type="file"]').setInputFiles(BACKGROUND);
  await expect(page.getByText(/^Nouvelle image/)).toBeVisible();

  await page.getByRole('button', { name: 'Enregistrer' }).click();
  await expect(page).toHaveURL(/\/themes\/[0-9a-f-]{36}$/);
  await expect(page.getByText(`Version 1 · identifiant ${slug}`)).toBeVisible();

  await page.getByRole('button', { name: 'Publier', exact: true }).click();
  await page.getByRole('button', { name: 'Confirmer' }).click();
  await expect(page.getByRole('button', { name: 'Archiver' })).toBeVisible();

  // What the app reads, with its public key only.
  const query = `/rest/v1/themes?slug=eq.${slug}&select=status,version,config,theme_assets(kind,path)`;
  const [theme] = await (await api(query, { as: 'anon' })).json();
  expect(theme.status).toBe('published');
  expect(theme.config.background.type).toBe('image');
  expect(theme.theme_assets.map((a: { kind: string }) => a.kind).sort()).toEqual(['background', 'preview', 'thumbnail']);
  for (const { kind, path } of theme.theme_assets as { kind: string; path: string }[]) {
    if (kind === 'background') {
      // Paid content: only the download function hands it out, never a public address.
      expect((await fetch(`${API_URL}/storage/v1/object/public/content/${path}`)).ok, path).toBe(false);
      continue;
    }
    const picture = await fetch(`${API_URL}/storage/v1/object/public/catalog/${path}`);
    expect(picture.status, path).toBe(200);
    expect(picture.headers.get('content-type'), path).toBe('image/png');
  }
});
