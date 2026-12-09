/**
 * Builds the emoji data shared by the app and the keyboard (H14) from Unicode sources pinned to one
 * version, so the output is reproducible: the list and its groups from emoji-test.txt, names and
 * keywords in French, English and Italian from CLDR. Emojis are drawn with the phone's own font:
 * nothing but this text is bundled. Unicode License v3, see LICENSE.txt.
 *
 * Output: mobile/assets/emoji/
 *   emoji.txt     `@group` lines, then one line per emoji: the emoji, then its skin tone variants
 *                 (one tone for the whole emoji, at most 5), separated by spaces.
 *   <lang>.txt    `emoji<TAB>name<TAB>keyword|keyword...` for every emoji of emoji.txt.
 *
 * Usage: npm run emoji
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const EMOJI_VERSION = '17.0.0';
const CLDR_VERSION = '49.0.0';
const EMOJI_TEST = `https://unicode.org/Public/${EMOJI_VERSION}/emoji/emoji-test.txt`;
const CLDR = `https://raw.githubusercontent.com/unicode-org/cldr-json/${CLDR_VERSION}`;
const LANGUAGES = ['fr', 'en', 'it'];
const GROUPS = {
  'Smileys & Emotion': 'smileys',
  'People & Body': 'people',
  'Animals & Nature': 'animals',
  'Food & Drink': 'food',
  'Travel & Places': 'travel',
  Activities: 'activities',
  Objects: 'objects',
  Symbols: 'symbols',
  Flags: 'flags',
};
const TONES = /[\u{1F3FB}-\u{1F3FF}]/gu;

const root = join(dirname(fileURLToPath(import.meta.url)), '../../..');
const cache = join(root, 'infrastructure/scripts/.cache', `emoji-${EMOJI_VERSION}-cldr-${CLDR_VERSION}`);
const out = join(root, 'mobile/assets/emoji');
mkdirSync(cache, { recursive: true });
mkdirSync(out, { recursive: true });

async function download(url, name) {
  const file = join(cache, name);
  if (!existsSync(file)) {
    const res = await fetch(url);
    if (!res.ok) throw new Error(`${url}: HTTP ${res.status}`);
    writeFileSync(file, Buffer.from(await res.arrayBuffer()));
  }
  return readFileSync(file, 'utf8');
}

/** Same emoji with or without its variation selector and skin tones. */
const keyOf = (emoji) => emoji.replaceAll('️', '').replace(TONES, '');

/** Groups in Unicode order; each emoji keeps its uniform skin tone variants. */
function parseList(text) {
  const groups = new Map(Object.values(GROUPS).map((id) => [id, []]));
  const byKey = new Map();
  let group = null;
  for (const line of text.split('\n')) {
    const heading = /^# group: (.+)$/.exec(line);
    if (heading) {
      group = GROUPS[heading[1].trim()] ?? null;
      continue;
    }
    const m = /^[0-9A-F ]+;\s*fully-qualified\s*#\s*(\S+)/.exec(line);
    if (!m || !group) continue;
    const emoji = m[1];
    const tones = new Set(emoji.match(TONES) ?? []);
    if (tones.size === 0) {
      const entry = { emoji, variants: [] };
      groups.get(group).push(entry);
      byKey.set(keyOf(emoji), entry);
    } else if (tones.size === 1) {
      byKey.get(keyOf(emoji))?.variants.push(emoji);
    }
  }
  return groups;
}

/** CLDR names (`tts`) and keywords (`default`) of one language, keyed like [keyOf]. */
function parseNames(...documents) {
  const names = new Map();
  for (const doc of documents) {
    const json = JSON.parse(doc);
    const annotations = (json.annotations ?? json.annotationsDerived).annotations;
    for (const [emoji, { tts, default: keywords = [] }] of Object.entries(annotations)) {
      const key = keyOf(emoji);
      if (!names.has(key) && tts?.[0]) names.set(key, { name: tts[0], keywords });
    }
  }
  return names;
}

const clean = (value) => value.replace(/[\t|\n]/g, ' ').trim();

const groups = parseList(await download(EMOJI_TEST, 'emoji-test.txt'));
const header = `# Unicode emoji ${EMOJI_VERSION}, CLDR ${CLDR_VERSION} (Unicode License v3, see LICENSE.txt)\n`;
const lines = [...groups].flatMap(([id, entries]) => [`@${id}`, ...entries.map((e) => [e.emoji, ...e.variants].join(' '))]);
writeFileSync(join(out, 'emoji.txt'), header + lines.join('\n') + '\n');
writeFileSync(join(out, 'LICENSE.txt'), await download(`${CLDR}/LICENSE`, 'LICENSE'));

const all = [...groups.values()].flat();
for (const lang of LANGUAGES) {
  const names = parseNames(
    await download(`${CLDR}/cldr-json/cldr-annotations-full/annotations/${lang}/annotations.json`, `annotations-${lang}.json`),
    await download(
      `${CLDR}/cldr-json/cldr-annotations-derived-full/annotationsDerived/${lang}/annotations.json`,
      `derived-${lang}.json`,
    ),
  );
  const rows = [];
  let missing = 0;
  for (const { emoji } of all) {
    const entry = names.get(keyOf(emoji));
    if (!entry) {
      missing++;
      continue;
    }
    const keywords = [...new Set(entry.keywords.map((k) => clean(k).toLowerCase()))].filter((k) => k && k !== entry.name.toLowerCase());
    rows.push(`${emoji}\t${clean(entry.name)}\t${keywords.join('|')}`);
  }
  writeFileSync(join(out, `${lang}.txt`), header + rows.join('\n') + '\n');
  console.log(`${lang}: ${rows.length} names, ${missing} emojis without a name`);
}
console.log(`${all.length} emojis, ${all.reduce((n, e) => n + e.variants.length, 0)} skin tone variants`);
