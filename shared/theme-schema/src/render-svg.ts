/**
 * Renders a theme config as an SVG keyboard preview (ADR-005).
 * Used by the admin (live preview) and the demo generator (thumbnails).
 * The Kotlin keyboard follows the same geometry, so previews match the real keyboard.
 */
import { FONT_FAMILIES, SHAPE_RADIUS, type ThemeConfig } from './theme.ts';

export interface RenderOptions {
  /** Output width in px; the height follows the keyboard proportions. */
  width?: number;
  /** URL or data URI of the background image, when `background.type` is `image`. */
  backgroundHref?: string;
  layout?: 'qwerty' | 'azerty';
  /** Font family of the labels, for fonts missing from FONT_FAMILIES (fonts added in the admin). */
  fontFamily?: string;
  /** CSS put in the SVG (@font-face rules), so that the SVG draws its fonts once turned into an image. */
  fontCss?: string;
}

const DP_PER_WIDTH = 400; // the preview stands for a 400 dp wide phone keyboard
const ROWS = {
  qwerty: ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'],
  azerty: ['azertyuiop', 'qsdfghjklm', "wxcvbn'"],
};
/** The language shown on the toolbar for each layout. */
const LANGUAGE = { qwerty: 'EN', azerty: 'FR' };

interface Key {
  x: number;
  w: number;
  label?: string;
  icon?: 'shift' | 'delete' | 'enter';
  special?: boolean;
}

export function renderKeyboardSvg(theme: ThemeConfig, options: RenderOptions = {}): string {
  const width = options.width ?? 1080;
  const dp = width / DP_PER_WIDTH;
  const gapX = (theme.spacing?.horizontal ?? 3) * dp;
  const gapY = (theme.spacing?.vertical ?? 5) * dp;
  const toolbarH = 44 * dp;
  const rowH = 52 * dp;
  const pad = 4 * dp;
  const height = Math.round(toolbarH + 4 * rowH + 2 * pad);
  const unit = (width - 2 * pad) / 10;

  const layout = options.layout ?? 'qwerty';
  const rows: Key[][] = buildRows(layout, unit, pad);
  const parts: string[] = [];
  const defs: string[] = options.fontCss ? [`<style>${options.fontCss}</style>`] : [];
  const family = options.fontFamily ?? FONT_FAMILIES[theme.text.font ?? 'inter'] ?? 'Inter';

  parts.push(background(theme, width, height, options.backgroundHref, defs));
  parts.push(toolbar(theme, width, toolbarH, dp, LANGUAGE[layout], family));
  rows.forEach((row, i) => {
    const y = toolbarH + pad + i * rowH;
    for (const key of row) parts.push(renderKey(theme, key, y, rowH, gapX, gapY, dp, family));
  });

  return (
    `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">` +
    `<defs>${defs.join('')}</defs>${parts.join('')}</svg>`
  );
}

function buildRows(layout: 'qwerty' | 'azerty', unit: number, pad: number): Key[][] {
  const letters = ROWS[layout];
  const row = (chars: string, start: number): Key[] =>
    [...chars].map((c, i) => ({ x: pad + (start + i) * unit, w: unit, label: c }));
  const r3Start = (10 - letters[2].length) / 2;
  return [
    row(letters[0], 0),
    row(letters[1], (10 - letters[1].length) / 2),
    [
      { x: pad, w: r3Start * unit, icon: 'shift', special: true },
      ...row(letters[2], r3Start),
      { x: pad + (10 - r3Start) * unit, w: r3Start * unit, icon: 'delete', special: true },
    ],
    [
      { x: pad, w: 1.5 * unit, label: '?123', special: true },
      { x: pad + 1.5 * unit, w: unit, label: ',' },
      { x: pad + 2.5 * unit, w: 4.5 * unit, label: ' ' },
      { x: pad + 7 * unit, w: unit, label: '.' },
      { x: pad + 8 * unit, w: 2 * unit, icon: 'enter', special: true },
    ],
  ];
}

function background(theme: ThemeConfig, w: number, h: number, href: string | undefined, defs: string[]): string {
  const bg = theme.background;
  let fill = color(bg.color ?? '#1F2937');
  let layer = '';
  if (bg.type === 'gradient' && bg.gradient) {
    const stops = bg.gradient.colors
      .map((c, i, all) => stop(c, i / (all.length - 1)))
      .join('');
    if (bg.gradient.kind === 'radial') {
      defs.push(`<radialGradient id="bg" cx="50%" cy="40%" r="75%">${stops}</radialGradient>`);
    } else {
      const a = (((bg.gradient.angle ?? 135) - 90) * Math.PI) / 180;
      const [x, y] = [Math.cos(a) / 2, Math.sin(a) / 2];
      defs.push(
        `<linearGradient id="bg" x1="${0.5 - x}" y1="${0.5 - y}" x2="${0.5 + x}" y2="${0.5 + y}">${stops}</linearGradient>`,
      );
    }
    fill = 'url(#bg)';
  } else if (bg.type === 'image' && href) {
    layer = `<image href="${href}" x="0" y="0" width="${w}" height="${h}" preserveAspectRatio="xMidYMid slice"/>`;
  }
  const b = bg.brightness ?? 0;
  const tint = b === 0 ? '' : `<rect width="${w}" height="${h}" fill="${b < 0 ? '#000' : '#fff'}" opacity="${Math.abs(b) * 0.6}"/>`;
  return `<rect width="${w}" height="${h}" fill="${fill}"/>${layer}${tint}`;
}

/** As in the keyboard: emoji, sticker, « Aa » (styled text), themes, language, settings. */
function toolbar(theme: ThemeConfig, w: number, h: number, dp: number, language: string, family: string): string {
  const bar = theme.toolbar?.background ? `<rect width="${w}" height="${h}" fill="${color(theme.toolbar.background)}"/>` : '';
  const ink = color(theme.toolbar?.iconColor ?? theme.text.color);
  const s = 22 * dp;
  const cy = h / 2;
  const line = (width: number) => `fill="none" stroke="${ink}" stroke-width="${width * dp}" stroke-linejoin="round"`;
  const bold = (size: number, cx: number, value: string) =>
    `<text x="${cx}" y="${cy}" dy="0.35em" text-anchor="middle" font-family="${family}" font-weight="bold" font-size="${size * dp}" fill="${ink}">${value}</text>`;
  const dot = (cx: number, dx: number, dy: number) => `<circle cx="${cx + dx * s}" cy="${cy + dy * s}" r="${s * 0.09}" fill="${ink}"/>`;
  const icons = [
    (cx: number) => emojiIcon(cx, cy, s / 2, ink, dp),
    (cx: number) => `<path d="M${cx - s / 2} ${cy - s / 2}h${s * 0.62}l${s * 0.38} ${s * 0.38}v${s * 0.62}h-${s}z" ${line(2)}/>`,
    (cx: number) => bold(17, cx, 'Aa'),
    (cx: number) =>
      `<circle cx="${cx}" cy="${cy}" r="${s / 2}" ${line(2)}/>` + dot(cx, -0.18, -0.12) + dot(cx, 0.1, -0.22) + dot(cx, 0.2, 0.08),
    (cx: number) =>
      `<rect x="${cx - 14 * dp}" y="${cy - 10 * dp}" width="${28 * dp}" height="${20 * dp}" rx="${5 * dp}" ${line(1.6)}/>` + bold(11, cx, language),
    (cx: number) =>
      `<circle cx="${cx}" cy="${cy}" r="${s * 0.32}" ${line(3.5)} stroke-dasharray="${3 * dp} ${2.2 * dp}"/><circle cx="${cx}" cy="${cy}" r="${s * 0.12}" fill="${ink}"/>`,
  ];
  const step = (w - 2 * 16 * dp - s) / (icons.length - 1);
  return bar + `<g opacity="0.9">${icons.map((icon, i) => icon(16 * dp + s / 2 + i * step)).join('')}</g>`;
}

function renderKey(
  theme: ThemeConfig, key: Key, rowY: number, rowH: number, gapX: number, gapY: number, dp: number, family: string,
): string {
  const k = theme.keys;
  const x = key.x + gapX / 2;
  const y = rowY + gapY / 2;
  const w = key.w - gapX;
  const h = rowH - gapY;
  const shape = k.shape;
  const fillColor = key.special && theme.specialKeys?.color ? theme.specialKeys.color : k.color;
  const ink = color(key.special && theme.specialKeys?.textColor ? theme.specialKeys.textColor : theme.text.color);
  const opacity = k.opacity ?? 1;
  const border = k.border?.width ? ` stroke="${color(k.border.color ?? theme.text.color)}" stroke-width="${k.border.width * dp}"` : '';
  const r = Math.min((k.radius ?? SHAPE_RADIUS[shape]) * dp, h / 2);

  let body: string;
  if (shape === 'underline') {
    body = `<rect x="${x + w * 0.15}" y="${y + h - 3 * dp}" width="${w * 0.7}" height="${2 * dp}" rx="${dp}" fill="${color(fillColor)}" opacity="${opacity}"/>`;
  } else if (shape === 'outline') {
    body = `<rect x="${x + dp}" y="${y + dp}" width="${w - 2 * dp}" height="${h - 2 * dp}" rx="${r}" fill="none" stroke="${color(fillColor)}" stroke-width="${(k.border?.width || 1.5) * dp}" opacity="${opacity}"/>`;
  } else if (shape === 'circle' && !key.special && key.label !== ' ') {
    const d = Math.min(w, h);
    body = `<circle cx="${x + w / 2}" cy="${y + h / 2}" r="${d / 2}" fill="${color(fillColor)}" fill-opacity="${opacity}"${border}/>`;
  } else {
    body = `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${shape === 'circle' ? h / 2 : r}" fill="${color(fillColor)}" fill-opacity="${opacity}"${border}/>`;
    if (shape === 'bubble') {
      body += `<ellipse cx="${x + w / 2}" cy="${y + h * 0.28}" rx="${w * 0.32}" ry="${h * 0.12}" fill="#fff" opacity="0.28"/>`;
    }
  }
  const shadow = k.shadow && shape !== 'underline'
    ? `<rect x="${x}" y="${y + 2 * dp}" width="${w}" height="${h}" rx="${r}" fill="#000" opacity="0.22"/>`
    : '';

  const cx = x + w / 2;
  const cy = y + h / 2;
  let content = '';
  if (key.icon) {
    content = icon(key.icon, cx, cy, 9 * dp, ink, dp);
  } else if (key.label && key.label !== ' ') {
    const small = key.label.length > 1;
    const size = (small ? 15 : 21) * dp * (theme.text.size ?? 1);
    content = `<text x="${cx}" y="${cy}" dy="0.35em" text-anchor="middle" font-family="${family}" font-size="${size}" fill="${ink}">${key.label}</text>`;
  }
  return shadow + body + content;
}

function icon(kind: NonNullable<Key['icon']>, cx: number, cy: number, s: number, ink: string, dp: number): string {
  const stroke = `fill="none" stroke="${ink}" stroke-width="${2 * dp}" stroke-linecap="round" stroke-linejoin="round"`;
  switch (kind) {
    case 'shift':
      return `<path d="M${cx} ${cy - s}L${cx + s} ${cy}h${-s / 2}v${s}h${-s}v${-s}h${-s / 2}z" ${stroke}/>`;
    case 'delete':
      return `<path d="M${cx - s * 1.2} ${cy}l${s * 0.6} ${-s * 0.8}h${s * 1.8}v${s * 1.6}h${-s * 1.8}z M${cx} ${cy - s * 0.35}l${s * 0.7} ${s * 0.7}m0 ${-s * 0.7}l${-s * 0.7} ${s * 0.7}" ${stroke}/>`;
    case 'enter':
      return `<path d="M${cx + s} ${cy - s * 0.8}v${s * 0.8}h${-s * 2}m${s * 0.6} ${-s * 0.6}l${-s * 0.6} ${s * 0.6}l${s * 0.6} ${s * 0.6}" ${stroke}/>`;
  }
}

function emojiIcon(cx: number, cy: number, r: number, ink: string, dp: number): string {
  return (
    `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="${ink}" stroke-width="${2 * dp}"/>` +
    `<circle cx="${cx - r * 0.35}" cy="${cy - r * 0.2}" r="${r * 0.12}" fill="${ink}"/>` +
    `<circle cx="${cx + r * 0.35}" cy="${cy - r * 0.2}" r="${r * 0.12}" fill="${ink}"/>` +
    `<path d="M${cx - r * 0.45} ${cy + r * 0.25}q${r * 0.45} ${r * 0.45} ${r * 0.9} 0" fill="none" stroke="${ink}" stroke-width="${1.8 * dp}" stroke-linecap="round"/>`
  );
}

/** SVG has no #RRGGBBAA in every renderer: convert to rgba(). */
function color(hex: string): string {
  if (hex.length !== 9) return hex;
  const n = (i: number) => parseInt(hex.slice(i, i + 2), 16);
  return `rgba(${n(1)},${n(3)},${n(5)},${(n(7) / 255).toFixed(3)})`;
}

function stop(hex: string, offset: number): string {
  return `<stop offset="${offset}" stop-color="${color(hex)}"/>`;
}
