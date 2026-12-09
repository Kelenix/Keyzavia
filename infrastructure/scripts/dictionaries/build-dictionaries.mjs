/**
 * Builds the keyboard's word lists (H13) from the AOSP LatinIME dictionaries (Apache 2.0),
 * pinned to one commit so the output is reproducible.
 *
 * Output: mobile/android/keyboard/src/main/assets/keyboard/dictionaries/<lang>.txt
 *   one `word<TAB>frequency` line per word (frequency 1-255), most frequent first.
 * Words flagged offensive or "not a word" are dropped (the app targets 13+, ADR-015).
 *
 * Usage: npm run dictionaries
 */
import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { gunzipSync } from 'node:zlib';

const COMMIT = '127336e9f29d69607eab55982324b210279ae8c5';
const REPO = 'https://android.googlesource.com/platform/packages/inputmethods/LatinIME/+';
const SOURCES = { fr: 'fr_wordlist', en: 'en_US_wordlist', it: 'it_wordlist' };
// Frequencies are 0-255 (log scale). Below 40 the lists are mostly rare or technical words.
const MIN_FREQUENCY = 40;
const MAX_WORDS = 140_000;

const root = join(dirname(fileURLToPath(import.meta.url)), '../../..');
const cache = join(root, 'infrastructure/scripts/.cache', `aosp-${COMMIT.slice(0, 12)}`);
const out = join(root, 'mobile/android/keyboard/src/main/assets/keyboard/dictionaries');
mkdirSync(cache, { recursive: true });
mkdirSync(out, { recursive: true });

/** googlesource serves raw files base64-encoded with ?format=TEXT. */
async function download(path) {
  const file = join(cache, path.replaceAll('/', '_'));
  if (!existsSync(file)) {
    const res = await fetch(`${REPO}/${COMMIT}/${path}?format=TEXT`);
    if (!res.ok) throw new Error(`${path}: HTTP ${res.status}`);
    writeFileSync(file, Buffer.from(await res.text(), 'base64'));
  }
  return readFileSync(file);
}

function parse(text) {
  const words = new Map();
  for (const line of text.split('\n')) {
    const m = /^ word=(.*?),f=(\d+)(.*)$/.exec(line);
    if (!m) continue;
    const [, word, f, rest] = m;
    const freq = Number(f);
    if (freq < MIN_FREQUENCY || /possibly_offensive=true|not_a_word=true/.test(rest)) continue;
    if (word.length > 32 || /[\d\s_@#/\\.]/.test(word)) continue;
    if (!words.has(word) || words.get(word) < freq) words.set(word, freq);
  }
  return [...words].sort((a, b) => b[1] - a[1]).slice(0, MAX_WORDS);
}

writeFileSync(join(out, 'NOTICE.txt'), await download('NOTICE'));
for (const [lang, name] of Object.entries(SOURCES)) {
  const words = parse(gunzipSync(await download(`dictionaries/${name}.combined.gz`)).toString('utf8'));
  const header = `# AOSP LatinIME ${COMMIT} dictionaries/${name}.combined.gz (Apache License 2.0, see NOTICE.txt)\n`;
  writeFileSync(join(out, `${lang}.txt`), header + words.map(([w, f]) => `${w}\t${f}`).join('\n') + '\n');
  console.log(`${lang}: ${words.length} words, lowest frequency ${words.at(-1)[1]}`);
}
