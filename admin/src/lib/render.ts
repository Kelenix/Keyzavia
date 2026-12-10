import interBold from '../../../mobile/assets/fonts/Inter-Bold.ttf?url';
import interRegular from '../../../mobile/assets/fonts/Inter-Regular.ttf?url';
import { renderKeyboardSvg } from '../../../shared/theme-schema/src/render-svg.ts';
import { dataUrl } from './files';
import { download } from './supabase';
import type { Font, ThemeConfig } from './types';

/** Sizes of the catalog pictures, as made by the demo generator (ADR-037). */
export const PREVIEW_WIDTH = 1080;
export const THUMBNAIL_WIDTH = 540;
export const BUNDLED_FONT = 'inter';

const fontRules = new Map<string, Promise<string>>();
const backgrounds = new WeakMap<Blob, Promise<string>>();

async function fileDataUrl(url: string): Promise<string> {
  return dataUrl(await (await fetch(url)).blob());
}

/**
 * The @font-face rules of a theme font, inside the SVG itself: a picture drawn from an SVG only
 * sees its own fonts. Named after the slug, so that a font installed on this computer never
 * replaces it.
 */
function fontCss(slug: string, fonts: Font[]): Promise<string> {
  let rules = fontRules.get(slug);
  if (!rules) {
    const font = fonts.find((f) => f.slug === slug);
    rules = font?.file_path
      ? download(font.file_path).then(dataUrl).then((src) => `@font-face{font-family:"kz-${slug}";src:url(${src})}`)
      : Promise.all([fileDataUrl(interRegular), fileDataUrl(interBold)]).then(
          ([regular, bold]) =>
            `@font-face{font-family:"kz-${slug}";font-weight:400;src:url(${regular})}` +
            `@font-face{font-family:"kz-${slug}";font-weight:700;src:url(${bold})}`,
        );
    rules.catch(() => fontRules.delete(slug));
    fontRules.set(slug, rules);
  }
  return rules;
}

/** The keyboard drawn by the shared renderer (the one the demo generator uses), fonts included. */
export async function themeSvg(config: ThemeConfig, fonts: Font[], background?: Blob): Promise<string> {
  const known = fonts.some((f) => f.slug === config.text.font && f.file_path);
  const slug = known ? config.text.font! : BUNDLED_FONT;
  let href: Promise<string> | undefined;
  if (background && config.background.type === 'image') {
    href = backgrounds.get(background) ?? dataUrl(background);
    backgrounds.set(background, href);
  }
  const [css, backgroundHref] = await Promise.all([fontCss(slug, fonts), href]);
  return renderKeyboardSvg(config, {
    width: PREVIEW_WIDTH,
    layout: 'azerty',
    backgroundHref,
    fontFamily: `kz-${slug}`,
    fontCss: css,
  });
}

export const svgUrl = (svg: string) => URL.createObjectURL(new Blob([svg], { type: 'image/svg+xml' }));

/** The SVG as a PNG `width` pixels wide. */
export async function svgToPng(svg: string, width: number): Promise<Blob> {
  const url = svgUrl(svg);
  try {
    const image = new Image();
    image.src = url;
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = Math.round((image.naturalHeight * width) / image.naturalWidth);
    canvas.getContext('2d')!.drawImage(image, 0, 0, canvas.width, canvas.height);
    return await new Promise((resolve, reject) =>
      canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('png'))), 'image/png'),
    );
  } finally {
    URL.revokeObjectURL(url);
  }
}

/** Font preview as in the catalog (600 × 200, like the demo generator), drawn with the font file. */
export async function fontPreview(file: Blob, family: string): Promise<Blob> {
  const face = new FontFace(`kz-preview-${crypto.randomUUID()}`, await file.arrayBuffer());
  await face.load();
  document.fonts.add(face);
  try {
    const canvas = document.createElement('canvas');
    canvas.width = 600;
    canvas.height = 200;
    const c = canvas.getContext('2d')!;
    c.fillStyle = '#F5F9FF';
    c.beginPath();
    c.roundRect(0, 0, 600, 200, 24);
    c.fill();
    c.textAlign = 'center';
    c.fillStyle = '#14243B';
    c.font = `64px "${face.family}"`;
    c.fillText(family, 300, 112 + 22, 560);
    c.fillStyle = '#5B6B82';
    c.font = `28px "${face.family}"`;
    c.fillText('Aa Bb Cc 123', 300, 166 + 10);
    return await new Promise((resolve, reject) =>
      canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('png'))), 'image/png'),
    );
  } finally {
    document.fonts.delete(face);
  }
}
