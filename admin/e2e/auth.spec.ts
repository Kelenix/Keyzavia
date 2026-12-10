import { expect, test } from '@playwright/test';
import { createAccount, deleteAccount, signInFirstTime, submitPassword, totp, typeCode, type TestAccount } from './support';

const accounts: TestAccount[] = [];
test.afterAll(async () => {
  for (const account of accounts) await deleteAccount(account.id);
});

test('an administrator sets up the second factor, then signs in with it', async ({ page }) => {
  const account = await createAccount('admin');
  accounts.push(account);

  const secret = await signInFirstTime(page, account);

  await page.getByRole('button', { name: 'Compte' }).click();
  await page.getByRole('menuitem', { name: 'Se déconnecter' }).click();
  await expect(page.getByRole('button', { name: 'Se connecter' })).toBeVisible();

  await submitPassword(page, account);
  await expect(page.getByTestId('totp-secret')).toHaveCount(0);
  await typeCode(page, totp(secret));
  await expect(page.getByRole('heading', { name: 'Tableau de bord' })).toBeVisible();
});

test('a user who is not an administrator is turned away', async ({ page }) => {
  const account = await createAccount(null);
  accounts.push(account);

  await submitPassword(page, account);

  await expect(page.getByText('Ce compte n’a pas accès au back-office.')).toBeVisible();
  await page.goto('/themes');
  await expect(page.getByRole('button', { name: 'Se connecter' })).toBeVisible();
});

test('five wrong passwords block the sign-in, even with the right one', async ({ page }) => {
  const account = await createAccount('admin');
  accounts.push(account);

  for (let i = 0; i < 5; i++) {
    await submitPassword(page, account, `wrong-${i}-${account.password}`);
    await expect(page.getByText('E-mail ou mot de passe incorrect.')).toBeVisible();
  }
  await submitPassword(page, account);

  await expect(page.getByText('Trop d’essais ratés : réessayez dans 15 minutes.')).toBeVisible();
  await expect(page.getByTestId('totp-secret')).toHaveCount(0);
});
