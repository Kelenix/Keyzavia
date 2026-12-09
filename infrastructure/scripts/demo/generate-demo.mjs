// Generates the demonstration content of INTAKE §22: theme images, stickers, sounds, font
// previews, the storage manifest and the catalog seed SQL. Deterministic: same input, same output.
//   node demo/generate-demo.mjs
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { renderKeyboardSvg } from '../../../shared/theme-schema/src/render-svg.ts';
import { ROOT, svgToPng, write } from '../lib/svg.mjs';
import {
  APP_SETTINGS, CATEGORIES, COLLECTIONS, FONTS, NOTIFICATIONS, PRODUCTS, SOUNDS, STARTER_THEMES, STICKER_PACKS, THEMES_DATA,
} from './catalog.mjs';
import { renderPattern } from './patterns.mjs';
import { buildSounds, durationMs, toWav } from './sounds.mjs';
import { buildStickers } from './stickers.mjs';

const UI_FONTS = ['Inter-Medium.ttf', 'Inter-Bold.ttf'].map((f) => resolve(ROOT, 'mobile/assets/fonts', f));
const CATALOG_FONT_DIR = resolve(ROOT, 'assets/fonts/catalog');
const ALL_FONTS = [...UI_FONTS, ...FONTS.filter((f) => f.file).map((f) => resolve(CATALOG_FONT_DIR, f.file))];

const manifest = [];
const sha256 = (buf) => createHash('sha256').update(buf).digest('hex');

/** Writes a file under assets/ and registers where it must be uploaded. */
function emit(repoPath, bucket, objectPath, contentType, data) {
  write(repoPath, data);
  const entry = { file: repoPath, bucket, path: objectPath, contentType, sha256: sha256(data), size: data.length };
  manifest.push(entry);
  return entry;
}

/** Stable UUID (v5 layout) so that seeds are idempotent and references never change. */
function uuidFor(kind, slug) {
  const h = createHash('sha1').update(`keyzavia-demo:${kind}:${slug}`).digest();
  h[6] = (h[6] & 0x0f) | 0x50;
  h[8] = (h[8] & 0x3f) | 0x80;
  const hex = h.subarray(0, 16).toString('hex');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

// --- Themes ---------------------------------------------------------------------------------
const themeRows = [];
const assetRows = [];
THEMES_DATA.forEach((theme, index) => {
  const dir = `assets/themes/${theme.slug}`;
  const store = `themes/${theme.slug}/v1`;
  let backgroundHref;
  let size = 0;
  if (theme.pattern) {
    const [pattern, colors] = theme.pattern;
    const png = svgToPng(renderPattern(pattern, theme.slug, colors), 1080);
    const bg = emit(`${dir}/background.png`, 'content', `${store}/background.png`, 'image/png', png);
    assetRows.push({ kind: 'background', bucket: 'content', entry: bg, width: 1080, height: 720 });
    backgroundHref = `data:image/png;base64,${png.toString('base64')}`;
    size += png.length;
  }
  const svg = renderKeyboardSvg(theme.config, { width: 1080, backgroundHref, layout: 'azerty' });
  const preview = emit(`${dir}/preview.png`, 'catalog', `${store}/preview.png`, 'image/png', svgToPng(svg, 1080, ALL_FONTS));
  const thumb = emit(`${dir}/thumbnail.png`, 'catalog', `${store}/thumbnail.png`, 'image/png', svgToPng(svg, 540, ALL_FONTS));
  const height = Number(/height="(\d+)"/.exec(svg)[1]);
  assetRows.push({ kind: 'preview', bucket: 'catalog', entry: preview, width: 1080, height });
  assetRows.push({ kind: 'thumbnail', bucket: 'catalog', entry: thumb, width: 540, height: Math.round(height / 2) });
  write(`${dir}/theme.json`, `${JSON.stringify(theme.config, null, 2)}\n`);
  const id = uuidFor('theme', theme.slug);
  assetRows.filter((a) => !a.themeId).forEach((a) => (a.themeId = id));
  themeRows.push({
    id,
    slug: theme.slug,
    name: theme.name,
    description: theme.description,
    category_id: uuidFor('category', theme.category),
    tags: theme.tags,
    config: theme.config,
    access_type: theme.access,
    reward_eligible: theme.rewardEligible,
    version: 1,
    size_bytes: size + Buffer.byteLength(JSON.stringify(theme.config)),
    status: 'published',
    published_at: sql(`now() - interval '${(THEMES_DATA.length - index) * 2} days'`),
    position: index,
    is_demo: true,
  });
});

// --- Fonts ----------------------------------------------------------------------------------
const fontRows = FONTS.map((font, index) => {
  const fontPath = font.file ? resolve(CATALOG_FONT_DIR, font.file) : UI_FONTS[0];
  const previewSvg =
    `<svg xmlns="http://www.w3.org/2000/svg" width="600" height="200"><rect width="600" height="200" rx="24" fill="#F5F9FF"/>` +
    `<text x="300" y="112" text-anchor="middle" font-family="${font.family}" font-size="64" fill="#14243B">${font.sample}</text>` +
    `<text x="300" y="166" text-anchor="middle" font-family="${font.family}" font-size="28" fill="#5B6B82">Aa Bb Cc 123</text></svg>`;
  const preview = emit(`assets/fonts/previews/${font.slug}.png`, 'catalog', `fonts/${font.slug}/preview.png`, 'image/png', svgToPng(previewSvg, 600, [fontPath]));
  const file = font.file
    ? emit(`assets/fonts/catalog/${font.file}`, 'content', `fonts/${font.slug}/${font.file.toLowerCase()}`, 'font/ttf', readFileSync(fontPath))
    : null;
  return {
    id: uuidFor('font', font.slug),
    slug: font.slug,
    family: font.family,
    access_type: font.access,
    is_bundled: Boolean(font.bundled),
    file_path: file?.path ?? null,
    sha256: file?.sha256 ?? null,
    size_bytes: file?.size ?? null,
    preview_path: preview.path,
    license: 'SIL Open Font License 1.1',
    status: 'published',
    published_at: sql('now()'),
    position: index,
    is_demo: true,
  };
});

// --- Sounds ---------------------------------------------------------------------------------
const synth = buildSounds();
const soundRows = SOUNDS.map((sound, index) => {
  const samples = synth[sound.slug];
  const file = emit(`assets/sounds/${sound.slug}.wav`, 'content', `sounds/${sound.slug}.wav`, 'audio/wav', toWav(samples));
  return {
    id: uuidFor('sound', sound.slug),
    slug: sound.slug,
    name: sound.name,
    access_type: sound.access,
    file_path: file.path,
    sha256: file.sha256,
    size_bytes: file.size,
    duration_ms: durationMs(samples),
    status: 'published',
    published_at: sql('now()'),
    position: index,
    is_demo: true,
  };
});

// A theme is downloaded with its sound and font (function content-download): its size counts them.
const sizeOf = (rows, slug) => rows.find((row) => row.slug === slug)?.size_bytes ?? 0;
for (const row of themeRows) {
  row.size_bytes += sizeOf(soundRows, row.config.sound?.id) + sizeOf(fontRows, row.config.text?.font);
}

// --- Starter themes bundled in the app (ADR-023) --------------------------------------------
// The keyboard's own defaults are pure-white (light) and graphite (dark).
const STARTER_DIR = 'mobile/assets/starter-themes';
const starterThemes = STARTER_THEMES.map((slug) => {
  const theme = THEMES_DATA.find((t) => t.slug === slug);
  const files = ['theme.json', 'thumbnail.png', ...(theme.pattern ? ['background.png'] : [])];
  for (const file of files) write(`${STARTER_DIR}/${slug}/${file}`, readFileSync(resolve(ROOT, `assets/themes/${slug}/${file}`)));
  const sound = theme.config.sound?.id ?? null;
  if (sound) write(`${STARTER_DIR}/sounds/${sound}.wav`, readFileSync(resolve(ROOT, `assets/sounds/${sound}.wav`)));
  return { slug, name: theme.name, files, sound };
});
write(`${STARTER_DIR}/starter-themes.json`, `${JSON.stringify(starterThemes, null, 2)}\n`);

// --- Stickers -------------------------------------------------------------------------------
const packRows = [];
const stickerRows = [];
for (const { pack, items } of buildStickers()) {
  const meta = STICKER_PACKS.find((p) => p.slug === pack);
  const packId = uuidFor('sticker_pack', pack);
  const cover = emit(`assets/stickers/${pack}/cover.png`, 'catalog', `sticker-packs/${pack}/cover.png`, 'image/png', svgToPng(items[0].svg, 256, UI_FONTS));
  packRows.push({
    id: packId, slug: pack, name: meta.name, description: meta.description, access_type: meta.access,
    cover_path: cover.path, status: 'published', published_at: sql('now()'), position: packRows.length, is_demo: true,
  });
  items.forEach((item, index) => {
    const file = emit(`assets/stickers/${pack}/${item.slug}.png`, 'content', `stickers/${pack}/${item.slug}.png`, 'image/png', svgToPng(item.svg, 512, UI_FONTS));
    stickerRows.push({
      id: uuidFor('sticker', `${pack}/${item.slug}`), pack_id: packId, slug: item.slug, file_path: file.path,
      sha256: file.sha256, size_bytes: file.size, width: 512, height: 512, emojis: item.emojis, position: index, is_demo: true,
    });
  });
}

// --- Commercial catalog, collections, notifications, settings -------------------------------
const targetColumn = { theme: 'theme_id', sticker_pack: 'sticker_pack_id', font: 'font_id', sound: 'sound_id' };
const productRows = PRODUCTS.map((p) => ({
  id: uuidFor('product', p.productId), store_product_id: p.productId, type: p.type, kind: p.kind, name: p.name,
  base_plan_id: p.type === 'subscription' ? 'monthly' : null, reference_price_micros: p.referencePriceMicros,
  reference_currency: 'USD', is_active: true, is_demo: true,
}));
const productItemRows = PRODUCTS.flatMap((p) =>
  p.items.map(([kind, slug]) => ({
    id: uuidFor('product_item', `${p.productId}/${kind}/${slug}`), product_id: uuidFor('product', p.productId),
    theme_id: null, sticker_pack_id: null, font_id: null, sound_id: null,
    [targetColumn[kind]]: uuidFor(kind, slug), is_demo: true,
  })),
);
const collectionRows = COLLECTIONS.map((c, index) => ({
  id: uuidFor('collection', c.slug), slug: c.slug, kind: c.kind, name: c.name,
  starts_at: c.startsAt ?? null, ends_at: c.endsAt ?? null, position: index, is_active: true, is_demo: true,
}));
const collectionItemRows = COLLECTIONS.flatMap((c) =>
  c.items.map((slug, position) => ({
    id: uuidFor('collection_item', `${c.slug}/${slug}`), collection_id: uuidFor('collection', c.slug),
    theme_id: uuidFor('theme', slug), position, is_demo: true,
  })),
);
const notificationRows = NOTIFICATIONS.map((n) => ({
  id: uuidFor('notification', n.slug), slug: n.slug, title: n.title, body: n.body, link: n.link,
  audience: n.audience, status: 'published', published_at: sql(`now() - interval '2 days'`), is_demo: true,
}));
const categoryRows = CATEGORIES.map((c) => ({ id: uuidFor('category', c.slug), ...c, is_active: true, is_demo: true }));
const settingRows = APP_SETTINGS.map(([key, isPublic, value]) => ({ key, value, is_public: isPublic }));

// --- SQL ------------------------------------------------------------------------------------
function sql(expression) {
  return { sql: expression };
}
function literal(value) {
  if (value === null || value === undefined) return 'null';
  if (typeof value === 'object' && 'sql' in value) return value.sql;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  if (Array.isArray(value) && value.every((v) => typeof v === 'string')) {
    return value.length ? `array[${value.map(literal).join(', ')}]` : `'{}'::text[]`;
  }
  if (typeof value === 'object') return `${literal(JSON.stringify(value))}::jsonb`;
  return `'${String(value).replaceAll("'", "''")}'`;
}
function upsert(table, rows, { key = 'id', keep = [] } = {}) {
  const columns = Object.keys(rows[0]);
  const updates = columns.filter((c) => c !== key && !keep.includes(c)).map((c) => `${c} = excluded.${c}`);
  const values = rows.map((row) => `  (${columns.map((c) => literal(row[c])).join(', ')})`).join(',\n');
  return `insert into public.${table} (${columns.join(', ')}) values\n${values}\non conflict (${key}) do ${updates.length ? `update set\n  ${updates.join(',\n  ')}` : 'nothing'};\n`;
}

const assetSqlRows = assetRows.map((a) => ({
  id: uuidFor('theme_asset', a.entry.path), theme_id: a.themeId, version: 1, kind: a.kind, bucket: a.bucket,
  path: a.entry.path, sha256: a.entry.sha256, size_bytes: a.entry.size, width: a.width, height: a.height, is_demo: true,
}));

const seed = [
  '-- Demo catalog (INTAKE §22). GENERATED by infrastructure/scripts/demo/generate-demo.mjs: do not edit.',
  '-- Idempotent: re-running restores the demo rows to their original values.',
  upsert('categories', categoryRows),
  upsert('themes', themeRows, { keep: ['download_count', 'apply_count'] }),
  upsert('theme_assets', assetSqlRows),
  upsert('fonts', fontRows),
  upsert('sounds', soundRows),
  upsert('sticker_packs', packRows),
  upsert('stickers', stickerRows),
  upsert('products', productRows),
  upsert('product_items', productItemRows),
  upsert('collections', collectionRows),
  upsert('collection_items', collectionItemRows),
  upsert('notifications', notificationRows),
].join('\n');
write('backend/supabase/seed/10_catalog.sql', seed);
write(
  'backend/supabase/seed/00_settings.sql',
  [
    '-- Default configuration (all environments). GENERATED by infrastructure/scripts/demo/generate-demo.mjs.',
    '-- Values changed by an administrator are kept.',
    upsert('app_settings', settingRows, { key: 'key', keep: ['value', 'is_public'] }),
  ].join('\n'),
);

manifest.sort((a, b) => `${a.bucket}/${a.path}`.localeCompare(`${b.bucket}/${b.path}`));
write('assets/demo-manifest.json', `${JSON.stringify(manifest, null, 2)}\n`);

const total = manifest.reduce((sum, m) => sum + m.size, 0);
console.log(`Demo content: ${themeRows.length} themes, ${stickerRows.length} stickers, ${soundRows.length} sounds, ${fontRows.length} fonts`);
console.log(`${manifest.length} files to upload, ${(total / 1024 / 1024).toFixed(1)} MB`);
