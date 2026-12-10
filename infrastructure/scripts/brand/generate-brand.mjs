// Generates the Keyzavia brand kit (INTAKE §2): logo variants, app icon sources and splash image.
// Usage: npm run brand  (from infrastructure/scripts)
import { PALETTE as C, svgToPng, textPath, write } from '../lib/svg.mjs';

const OUT = 'assets/branding';
const APP_OUT = 'mobile/assets/branding';

// ── Icon glyph: 3×3 rounded keys, the last one replaced by the creativity star ──────────────
const KEY = 84;
const GAP = 26;
const ORIGIN = 100;

function sparkle(cx, cy, r) {
  const k = r * 0.16;
  return `M${cx} ${cy - r}C${cx + k} ${cy - k} ${cx + k} ${cy - k} ${cx + r} ${cy}` +
    `C${cx + k} ${cy + k} ${cx + k} ${cy + k} ${cx} ${cy + r}` +
    `C${cx - k} ${cy + k} ${cx - k} ${cy + k} ${cx - r} ${cy}` +
    `C${cx - k} ${cy - k} ${cx - k} ${cy - k} ${cx} ${cy - r}Z`;
}

function glyph({ keyColor = '#FFFFFF', starColor = C.sunshine } = {}) {
  let keys = '';
  for (let row = 0; row < 3; row++) {
    for (let col = 0; col < 3; col++) {
      if (row === 2 && col === 2) continue;
      const x = ORIGIN + col * (KEY + GAP);
      const y = ORIGIN + row * (KEY + GAP);
      keys += `<rect x="${x}" y="${y}" width="${KEY}" height="${KEY}" rx="20" fill="${keyColor}"/>`;
    }
  }
  const starCenter = ORIGIN + 2 * (KEY + GAP) + KEY / 2 + 14;
  return `${keys}<path d="${sparkle(starCenter, starCenter, 78)}" fill="${starColor}"/>`;
}

const gradient = (id) =>
  `<linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1">` +
  `<stop offset="0" stop-color="${C.electricBlue}"/><stop offset="1" stop-color="${C.freshMint}"/>` +
  `</linearGradient>`;

const appIcon = (radius = 112) =>
  `<defs>${gradient('kz-bg')}</defs>` +
  `<rect width="512" height="512" rx="${radius}" fill="url(#kz-bg)"/>${glyph()}`;

const monochromeIcon = (color) =>
  `<defs><mask id="kz-holes"><rect width="512" height="512" fill="#fff"/>${glyph({ keyColor: '#000', starColor: '#000' })}</mask></defs>` +
  `<rect width="512" height="512" rx="112" fill="${color}" mask="url(#kz-holes)"/>`;

const svg = (w, h, body, background) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}">` +
  (background ? `<rect width="${w}" height="${h}" fill="${background}"/>` : '') +
  `${body}</svg>\n`;

// ── Wordmark "keyzavia." (text converted to paths) ──────────────────────────────────────────
function wordmark(x, baseline, size, inkColor, dotColor = C.freshMint) {
  const word = textPath('PlusJakartaSans-ExtraBold.ttf', 'keyzavia', x, baseline, size, -0.02);
  const dot = textPath('PlusJakartaSans-ExtraBold.ttf', '.', x + word.width - size * 0.05, baseline, size);
  return {
    body: `<path d="${word.d}" fill="${inkColor}"/><path d="${dot.d}" fill="${dotColor}"/>`,
    width: word.width - size * 0.05 + dot.width,
  };
}

function tagline(x, baseline, size, color) {
  const t = textPath('Inter-Medium.ttf', 'YOUR KEYS. YOUR STYLE.', x, baseline, size, 0.24);
  return { body: `<path d="${t.d}" fill="${color}"/>`, width: t.width };
}

function horizontal({ ink, icon, background, padding = 0 }) {
  const h = 160;
  const iconBody = `<g transform="translate(${padding} ${padding}) scale(${h / 512})">${icon}</g>`;
  const mark = wordmark(padding + h + 40, padding + 118, 132, ink);
  const w = padding * 2 + h + 40 + mark.width;
  return svg(Math.ceil(w), h + padding * 2, iconBody + mark.body, background);
}

function vertical({ ink, sub, icon }) {
  const iconSize = 260;
  const mark = wordmark(0, 0, 150, ink);
  const tag = tagline(0, 0, 30, sub);
  const w = Math.ceil(Math.max(mark.width, tag.width, iconSize) + 80);
  const markX = (w - mark.width) / 2;
  const tagX = (w - tag.width) / 2;
  return svg(w, 620,
    `<g transform="translate(${(w - iconSize) / 2} 30) scale(${iconSize / 512})">${icon}</g>` +
    wordmark(markX, 450, 150, ink).body + tagline(tagX, 560, 30, sub).body);
}

// Google Play feature graphic (1024 × 500): the icon and wordmark, centred away from the edges.
function featureGraphic() {
  const [w, h, iconSize, gap] = [1024, 500, 240, 56];
  const textWidth = Math.max(wordmark(0, 0, 120, '#FFFFFF').width, tagline(0, 0, 24, '#FFFFFF').width);
  const x = (w - iconSize - gap - textWidth) / 2;
  const textX = x + iconSize + gap;
  return svg(w, h,
    `<defs>${gradient('kz-feature')}</defs><rect width="${w}" height="${h}" fill="url(#kz-feature)"/>` +
    `<g transform="translate(${x} ${(h - iconSize) / 2}) scale(${iconSize / 512})">` +
    `<rect width="512" height="512" rx="112" fill="${C.deepInk}"/>${glyph()}</g>` +
    wordmark(textX, 262, 120, '#FFFFFF', C.deepInk).body + tagline(textX + 4, 318, 24, C.deepInk).body);
}

const files = {
  // Logo kit (INTAKE §2 « Logo »)
  [`${OUT}/keyzavia-icon.svg`]: svg(512, 512, appIcon()),
  [`${OUT}/keyzavia-logo-horizontal.svg`]: horizontal({ ink: C.deepInk, icon: appIcon() }),
  [`${OUT}/keyzavia-logo-vertical.svg`]: vertical({ ink: C.deepInk, sub: C.slate, icon: appIcon() }),
  [`${OUT}/keyzavia-logo-monochrome.svg`]: horizontal({ ink: C.deepInk, icon: monochromeIcon(C.deepInk) })
    .replace(`fill="${C.freshMint}"`, `fill="${C.deepInk}"`),
  [`${OUT}/keyzavia-logo-on-light.svg`]: horizontal({ ink: C.deepInk, icon: appIcon(), background: C.iceWhite, padding: 48 }),
  [`${OUT}/keyzavia-logo-on-dark.svg`]: horizontal({ ink: '#FFFFFF', icon: appIcon(), background: C.deepInk, padding: 48 }),
  // In-app assets (rendered with flutter_svg)
  [`${APP_OUT}/icon.svg`]: svg(512, 512, appIcon()),
  [`${APP_OUT}/wordmark-light.svg`]: (() => { const m = wordmark(0, 118, 132, C.deepInk); return svg(Math.ceil(m.width), 160, m.body); })(),
  [`${APP_OUT}/wordmark-dark.svg`]: (() => { const m = wordmark(0, 118, 132, '#FFFFFF'); return svg(Math.ceil(m.width), 160, m.body); })(),
};

for (const [path, content] of Object.entries(files)) write(path, content);

// ── Raster exports (Play Console, documentation) ─────────────────────────────────────────────
const png = (path, content, width) => write(`${OUT}/exports/${path}`, svgToPng(content, width));
const SAFE = 0.62; // adaptive icons: keep the glyph inside the 66/108 dp safe zone
const SPLASH = 0.45; // Android 12 splash: keep the icon inside the 192/288 dp circle
const centered = (body, scale) =>
  `<g transform="translate(${256 * (1 - scale)} ${256 * (1 - scale)}) scale(${scale})">${body}</g>`;

png('icon-1024.png', svg(512, 512, appIcon()), 1024);
png('play-store-icon-512.png', svg(512, 512, appIcon(0)), 512);
png('play-feature-1024x500.png', featureGraphic(), 1024);
png('logo-horizontal-1200.png', horizontal({ ink: C.deepInk, icon: appIcon() }), 1200);
png('logo-vertical-1200.png', vertical({ ink: C.deepInk, sub: C.slate, icon: appIcon() }), 1200);

// ── Android launcher icon (legacy + adaptive + themed) and native splash ─────────────────────
const RES = 'mobile/android/app/src/main/res';
const DENSITIES = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
for (const [density, scale] of Object.entries(DENSITIES)) {
  const res = (dir, name, content, dp) => write(`${RES}/${dir}-${density}/${name}`, svgToPng(content, Math.round(dp * scale)));
  res('mipmap', 'ic_launcher.png', svg(512, 512, appIcon()), 48);
  res('mipmap', 'ic_launcher_foreground.png', svg(512, 512, centered(glyph(), SAFE)), 108);
  res('mipmap', 'ic_launcher_monochrome.png', svg(512, 512, centered(glyph({ starColor: '#FFFFFF' }), SAFE)), 108);
  res('drawable', 'splash_icon.png', svg(512, 512, centered(appIcon(), SPLASH)), 288);
}

const xml = (body) => `<?xml version="1.0" encoding="utf-8"?>\n${body}\n`;
write(`${RES}/mipmap-anydpi-v26/ic_launcher.xml`, xml(
  `<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>`));
write(`${RES}/drawable/ic_launcher_background.xml`, xml(
  `<shape xmlns:android="http://schemas.android.com/apk/res/android">
    <gradient android:angle="315" android:startColor="${C.electricBlue}" android:endColor="${C.freshMint}" />
</shape>`));
write(`${RES}/drawable/launch_background.xml`, xml(
  `<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_background" />
    <item><bitmap android:gravity="center" android:src="@drawable/splash_icon" /></item>
</layer-list>`));
write(`${RES}/values/colors.xml`, xml(`<resources>\n    <color name="splash_background">${C.iceWhite}</color>\n</resources>`));
write(`${RES}/values-night/colors.xml`, xml(`<resources>\n    <color name="splash_background">${C.deepInk}</color>\n</resources>`));

const launchTheme = (parent) => xml(`<resources>
    <style name="LaunchTheme" parent="${parent}">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:windowSplashScreenBackground">@color/splash_background</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_icon</item>
    </style>
    <style name="NormalTheme" parent="${parent}">
        <item name="android:windowBackground">@color/splash_background</item>
    </style>
</resources>`);
write(`${RES}/values-v31/styles.xml`, launchTheme('@android:style/Theme.Light.NoTitleBar'));
write(`${RES}/values-night-v31/styles.xml`, launchTheme('@android:style/Theme.Black.NoTitleBar'));

console.log(`Brand kit generated: ${Object.keys(files).length} SVG, 5 exports, Android icons and splash.`);
