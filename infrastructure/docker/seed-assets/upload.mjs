// Uploads the demo files listed in assets/demo-manifest.json to Storage. Skips everything when the
// manifest already stored matches, so restarts are instant. No dependency: Node 20 fetch only.
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';

const STORAGE = process.env.STORAGE_URL ?? 'http://storage:5000';
const KEY = process.env.SERVICE_ROLE_KEY;
const ASSETS = process.env.ASSETS_DIR ?? '/assets';
const MARKER = 'catalog/demo/manifest.json';
const headers = { Authorization: `Bearer ${KEY}`, apikey: KEY };

if (process.env.DEMO_DATA !== 'true') {
  console.log('seed-assets: DEMO_DATA is not enabled, nothing to upload');
  process.exit(0);
}

const manifestBytes = await readFile(`${ASSETS}/demo-manifest.json`);
const current = await fetch(`${STORAGE}/object/${MARKER}`, { headers });
if (current.ok && Buffer.from(await current.arrayBuffer()).equals(manifestBytes)) {
  console.log('seed-assets: demo files already up to date');
  process.exit(0);
}

/** Uploads (or replaces) one object; retries transient failures of a busy machine. */
async function upload(bucket, path, contentType, body, attempt = 1) {
  const res = await fetch(`${STORAGE}/object/${bucket}/${path}`, {
    method: 'POST',
    headers: { ...headers, 'Content-Type': contentType, 'x-upsert': 'true', 'Cache-Control': 'max-age=86400' },
    body,
  }).catch((error) => ({ ok: false, status: 0, text: async () => String(error) }));
  if (res.ok) return;
  if (attempt < 4 && (res.status === 0 || res.status === 408 || res.status >= 500)) {
    await new Promise((resolve) => setTimeout(resolve, attempt * 2000));
    return upload(bucket, path, contentType, body, attempt + 1);
  }
  throw new Error(`${bucket}/${path}: ${res.status} ${await res.text()}`);
}

const manifest = JSON.parse(manifestBytes.toString('utf8'));
const queue = [...manifest];
let done = 0;
async function worker() {
  for (let entry = queue.shift(); entry; entry = queue.shift()) {
    const data = await readFile(`${ASSETS}/${entry.file.replace(/^assets\//, '')}`);
    if (createHash('sha256').update(data).digest('hex') !== entry.sha256) {
      throw new Error(`${entry.file} does not match the manifest: run "npm run demo"`);
    }
    await upload(entry.bucket, entry.path, entry.contentType, data);
    done += 1;
  }
}
await Promise.all(Array.from({ length: 6 }, worker));
await upload('catalog', 'demo/manifest.json', 'application/json', manifestBytes);
console.log(`seed-assets: ${done} demo files uploaded`);
