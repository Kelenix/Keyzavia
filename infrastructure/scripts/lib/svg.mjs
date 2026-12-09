// Shared helpers for the Keyzavia asset generators: brand palette, text-to-path, SVG → PNG.
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Resvg } from '@resvg/resvg-js';
import opentype from 'opentype.js';

export const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../../..');

export const PALETTE = {
  electricBlue: '#2563EB',
  freshMint: '#00BFA6',
  sunshine: '#FFD166',
  coralPop: '#FF6B6B',
  iceWhite: '#F5F9FF',
  deepInk: '#14243B',
  slate: '#5B6B82',
};

const fontCache = new Map();
export function loadFont(file) {
  if (!fontCache.has(file)) {
    fontCache.set(file, opentype.loadSync(resolve(ROOT, 'mobile/assets/fonts', file)));
  }
  return fontCache.get(file);
}

/**
 * Converts text into SVG path data so exported SVGs never depend on installed fonts.
 * Returns the path data and the advance width (tracking in em units, applied between glyphs).
 */
export function textPath(fontFile, text, x, baseline, size, tracking = 0) {
  const font = loadFont(fontFile);
  let cursor = x;
  let d = '';
  for (const char of text) {
    const glyph = font.charToGlyph(char);
    d += glyph.getPath(cursor, baseline, size).toPathData(2);
    cursor += (glyph.advanceWidth / font.unitsPerEm) * size + tracking * size;
  }
  const width = cursor - x - (text.length > 0 ? tracking * size : 0);
  return { d, width };
}

export function write(relativePath, content) {
  const file = resolve(ROOT, relativePath);
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, content);
  return file;
}

/** `fontFiles` makes text rendering deterministic (no system fonts). */
export function svgToPng(svg, width, fontFiles) {
  const font = fontFiles && { fontFiles, loadSystemFonts: false, defaultFontFamily: 'Inter' };
  return new Resvg(svg, { fitTo: { mode: 'width', value: width }, font }).render().asPng();
}
