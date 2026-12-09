// Creates the local .env (random secrets, signed API keys) and the app's dev configuration
// mobile/env/dev.json. Existing values are kept, so it is safe to run again; --force regenerates.
//   node infrastructure/scripts/env/init-env.mjs [--force]
import { createHmac, randomBytes } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');
const ENV_FILE = resolve(ROOT, '.env');
const force = process.argv.includes('--force');

const base64url = (data) => Buffer.from(data).toString('base64url');
function signJwt(payload, secret) {
  const unsigned = `${base64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }))}.${base64url(JSON.stringify(payload))}`;
  return `${unsigned}.${createHmac('sha256', secret).update(unsigned).digest('base64url')}`;
}

const parse = (text) =>
  Object.fromEntries(
    text.split(/\r?\n/).filter((l) => /^[A-Z0-9_]+=/.test(l)).map((l) => [l.slice(0, l.indexOf('=')), l.slice(l.indexOf('=') + 1)]),
  );
const existing = !force && existsSync(ENV_FILE) ? parse(readFileSync(ENV_FILE, 'utf8')) : {};
const template = readFileSync(resolve(ROOT, '.env.example'), 'utf8');
const values = { ...parse(template), ...existing };

values.POSTGRES_PASSWORD ||= randomBytes(24).toString('hex');
values.ADMIN_SEED_PASSWORD ||= `Kz-${randomBytes(12).toString('base64url')}`;
if (!values.JWT_SECRET || !values.ANON_KEY || !values.SERVICE_ROLE_KEY) {
  values.JWT_SECRET = randomBytes(32).toString('hex');
  const iat = Math.floor(Date.now() / 1000);
  const exp = iat + 10 * 365 * 24 * 3600;
  values.ANON_KEY = signJwt({ role: 'anon', iss: 'keyzavia-local', iat, exp }, values.JWT_SECRET);
  values.SERVICE_ROLE_KEY = signJwt({ role: 'service_role', iss: 'keyzavia-local', iat, exp }, values.JWT_SECRET);
}

// Same layout and comments as .env.example, with the values filled in.
const output = template.replace(/^([A-Z0-9_]+)=.*$/gm, (_, key) => `${key}=${values[key] ?? ''}`);
writeFileSync(ENV_FILE, output);

// App configuration for the dev flavor (--dart-define-from-file). The emulator reaches the
// host through 10.0.2.2. Only public values: the anon key is designed to ship in clients.
const port = values.KONG_HTTP_PORT || '8000';
const devJson = resolve(ROOT, 'mobile/env/dev.json');
mkdirSync(dirname(devJson), { recursive: true });
writeFileSync(
  devJson,
  `${JSON.stringify({ SUPABASE_URL: `http://10.0.2.2:${port}`, SUPABASE_ANON_KEY: values.ANON_KEY }, null, 2)}\n`,
);

console.log(`.env ${Object.keys(existing).length ? 'updated' : 'created'}, mobile/env/dev.json written.`);
console.log(`Admin test accounts: admin@keyzavia.test / editor@keyzavia.test (password: ADMIN_SEED_PASSWORD in .env)`);
