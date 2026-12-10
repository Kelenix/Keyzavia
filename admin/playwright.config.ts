import { defineConfig } from '@playwright/test';

/**
 * End-to-end tests against the running stack (`docker compose up -d`): the back-office on
 * http://localhost:3001 and the API. They use the Edge installed on the machine (no browser
 * download) and run one after another, as they share the database.
 */
export default defineConfig({
  testDir: 'e2e',
  workers: 1,
  timeout: 90_000,
  expect: { timeout: 15_000 },
  reporter: 'list',
  use: {
    baseURL: process.env.ADMIN_URL ?? 'http://localhost:3001',
    channel: 'msedge',
    locale: 'fr-FR',
    viewport: { width: 1440, height: 900 },
    trace: 'retain-on-failure',
  },
});
