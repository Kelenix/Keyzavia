import { formatBytes } from './format';

/** A file refused by the checks below; its message is shown to the administrator as is. */
export class FileRejected extends Error {}

export type FileKind = 'png' | 'jpeg' | 'webp' | 'ttf' | 'otf';

/** The real type of a file, read from its first bytes (never from its name or declared type). */
export function sniff(bytes: Uint8Array): FileKind | null {
  const at = (start: number, ...values: number[]) => values.every((v, i) => bytes[start + i] === v);
  if (at(0, 0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a)) return 'png';
  if (at(0, 0xff, 0xd8, 0xff)) return 'jpeg';
  if (at(0, 0x52, 0x49, 0x46, 0x46) && at(8, 0x57, 0x45, 0x42, 0x50)) return 'webp'; // RIFF....WEBP
  if (at(0, 0x00, 0x01, 0x00, 0x00) || at(0, 0x74, 0x72, 0x75, 0x65)) return 'ttf'; // TrueType, 'true'
  if (at(0, 0x4f, 0x54, 0x54, 0x4f)) return 'otf'; // 'OTTO'
  return null;
}

export async function sniffFile(file: Blob): Promise<FileKind | null> {
  return sniff(new Uint8Array(await file.slice(0, 16).arrayBuffer()));
}

export async function sha256(blob: Blob): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', await blob.arrayBuffer());
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** Width and height fitting in a `max` × `max` box (never enlarged). */
export function fitIn(width: number, height: number, max: number): { width: number; height: number } {
  const scale = Math.min(1, max / width, max / height);
  return { width: Math.max(1, Math.round(width * scale)), height: Math.max(1, Math.round(height * scale)) };
}

export interface ImageRules {
  maxBytes: number;
  /** Shortest side, in pixels. */
  minSide: number;
}

/** Checks a picture (real type, weight, dimensions) and decodes it, turned upright. */
export async function readImage(file: File, rules: ImageRules): Promise<ImageBitmap> {
  if (file.size > rules.maxBytes) {
    throw new FileRejected(`${file.name} : fichier trop lourd (${formatBytes(file.size)}, maximum ${formatBytes(rules.maxBytes)}).`);
  }
  const kind = await sniffFile(file);
  if (kind !== 'png' && kind !== 'jpeg' && kind !== 'webp') {
    throw new FileRejected(`${file.name} : ce n’est pas une image PNG, JPEG ou WebP.`);
  }
  let image: ImageBitmap;
  try {
    image = await createImageBitmap(file, { imageOrientation: 'from-image' });
  } catch {
    throw new FileRejected(`${file.name} : image illisible.`);
  }
  if (Math.min(image.width, image.height) < rules.minSide) {
    throw new FileRejected(
      `${file.name} : image trop petite (${image.width} × ${image.height} px, au moins ${rules.minSide} px de côté).`,
    );
  }
  return image;
}

/**
 * Draws a picture at the given size and encodes it again. Re-encoding keeps only the pixels: no
 * hidden data (location, camera…) reaches the phones.
 */
export function encode(
  image: CanvasImageSource,
  size: { width: number; height: number },
  type: 'image/png' | 'image/jpeg',
  background?: string,
): Promise<Blob> {
  const canvas = document.createElement('canvas');
  canvas.width = size.width;
  canvas.height = size.height;
  const context = canvas.getContext('2d')!;
  if (background) {
    context.fillStyle = background;
    context.fillRect(0, 0, size.width, size.height);
  }
  context.imageSmoothingQuality = 'high';
  context.drawImage(image, 0, 0, size.width, size.height);
  return new Promise((resolve, reject) =>
    canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error('encode'))), type, 0.88),
  );
}

export function dataUrl(blob: Blob): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result as string);
    reader.onerror = () => reject(reader.error);
    reader.readAsDataURL(blob);
  });
}
