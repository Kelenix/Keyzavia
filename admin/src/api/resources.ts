import { useQuery } from '@tanstack/react-query';
import { errorMessage } from '../lib/errors';
import { encode, FileRejected, fitIn, readImage, sha256, sniffFile } from '../lib/files';
import { readFontInfo, type FontInfo } from '../lib/fonts';
import { slugify } from '../lib/format';
import { fontPreview } from '../lib/render';
import { download, must, removeFiles, supabase, upload } from '../lib/supabase';
import type { Access, I18n, StickerPack } from '../lib/types';

// Fonts (§15.4) ------------------------------------------------------------------------------

const MAX_FONT_BYTES = 5 * 1024 * 1024;

/** Checks a font file and reads its names. Fonts that forbid being shipped in an app are refused. */
export async function inspectFont(file: File): Promise<FontInfo & { kind: 'ttf' | 'otf' }> {
  if (file.size > MAX_FONT_BYTES) throw new FileRejected('Police trop lourde (5 Mo au plus).');
  const kind = await sniffFile(file);
  if (kind !== 'ttf' && kind !== 'otf') throw new FileRejected('Ce fichier n’est pas une police TrueType (.ttf) ou OpenType (.otf).');
  const info = readFontInfo(await file.arrayBuffer());
  if (!info.embeddable) {
    throw new FileRejected('La licence de cette police interdit de la distribuer dans une application.');
  }
  return { ...info, kind };
}

export interface FontImport {
  file: File;
  slug: string;
  family: string;
  license: string;
  access_type: Access;
}

/** Uploads the font as is (ADR-018) and its catalog preview, then adds it as a draft. */
export async function importFont(input: FontImport): Promise<void> {
  const { kind } = await inspectFont(input.file);
  const filePath = `fonts/${input.slug}/${input.slug}.${kind}`;
  const previewPath = `fonts/${input.slug}/preview.png`;
  const preview = await fontPreview(input.file, input.family);
  await upload('content', filePath, input.file, kind === 'otf' ? 'font/otf' : 'font/ttf');
  await upload('catalog', previewPath, preview, 'image/png');
  must(
    await supabase
      .from('fonts')
      .insert({
        slug: input.slug,
        family: input.family,
        license: input.license,
        access_type: input.access_type,
        is_bundled: false,
        file_path: filePath,
        sha256: await sha256(input.file),
        size_bytes: input.file.size,
        preview_path: previewPath,
        status: 'draft',
      })
      .select('id')
      .single(),
  );
}

export async function updateFont(id: string, patch: { access_type: Access; license: string }): Promise<void> {
  must(await supabase.from('fonts').update(patch).eq('id', id).select('id').single());
}

// Sticker packs (§15.4) ------------------------------------------------------------------------

const PACK_COLUMNS = 'id,slug,name,description,access_type,cover_path,status,published_at,stickers(id,slug,file_path,position)';

const sortStickers = (pack: StickerPack): StickerPack => ({
  ...pack,
  stickers: [...pack.stickers].sort((a, b) => a.position - b.position || a.slug.localeCompare(b.slug)),
});

export const usePacks = () =>
  useQuery({
    queryKey: ['packs'],
    queryFn: async () =>
      (must(await supabase.from('sticker_packs').select(PACK_COLUMNS).order('position').order('slug')) as StickerPack[]).map(sortStickers),
  });

export const usePack = (id: string) =>
  useQuery({
    queryKey: ['pack', id],
    queryFn: async () => sortStickers(must(await supabase.from('sticker_packs').select(PACK_COLUMNS).eq('id', id).single()) as StickerPack),
  });

export interface PackInput {
  slug: string;
  name: I18n;
  description: I18n | null;
  access_type: Access;
}

export async function savePack(id: string | null, input: PackInput): Promise<string> {
  const query = id ? supabase.from('sticker_packs').update(input).eq('id', id) : supabase.from('sticker_packs').insert(input);
  return (must(await query.select('id').single()) as { id: string }).id;
}

/**
 * Adds stickers: each picture is checked, fitted in 512 × 512 and saved again as PNG (the format
 * of the keyboard, ADR-017). Refused files are listed; the others are kept.
 */
export async function addStickers(pack: StickerPack, files: File[]): Promise<{ added: number; rejected: string[] }> {
  const taken = new Set(pack.stickers.map((s) => s.slug));
  let position = Math.max(-1, ...pack.stickers.map((s) => s.position)) + 1;
  const rejected: string[] = [];
  let added = 0;
  for (const file of files) {
    try {
      const image = await readImage(file, { maxBytes: 5 * 1024 * 1024, minSide: 96 });
      const size = fitIn(image.width, image.height, 512);
      const png = await encode(image, size, 'image/png');
      image.close();
      const base = slugify(file.name.replace(/\.[^.]+$/, '')).slice(0, 56) || 'sticker';
      let slug = base;
      for (let n = 2; taken.has(slug); n++) slug = `${base}-${n}`;
      const path = `stickers/${pack.slug}/${slug}.png`;
      await upload('content', path, png, 'image/png');
      must(
        await supabase.from('stickers').insert({
          pack_id: pack.id, slug, file_path: path, sha256: await sha256(png), size_bytes: png.size,
          width: size.width, height: size.height, position: position++,
        }),
      );
      taken.add(slug);
      added++;
    } catch (e) {
      rejected.push(e instanceof FileRejected ? e.message : `${file.name} : ${errorMessage(e)}`);
    }
  }
  if (added) await refreshCover(pack.id);
  return { added, rejected };
}

export async function removeSticker(pack: StickerPack, stickerId: string): Promise<void> {
  const sticker = pack.stickers.find((s) => s.id === stickerId)!;
  if (pack.status === 'published' && pack.stickers.length === 1) {
    throw new FileRejected('Un pack publié garde au moins un sticker : archivez-le d’abord.');
  }
  must(await supabase.from('stickers').delete().eq('id', sticker.id));
  await removeFiles('content', [sticker.file_path]);
  await refreshCover(pack.id);
}

/**
 * The cover is the first sticker, 256 px, in the public bucket. Its name follows its content, so
 * that phones never keep showing an old cover from their cache.
 */
async function refreshCover(packId: string): Promise<void> {
  const pack = sortStickers(must(await supabase.from('sticker_packs').select(PACK_COLUMNS).eq('id', packId).single()) as StickerPack);
  const first = pack.stickers[0];
  if (!first) {
    if (pack.cover_path) {
      must(await supabase.from('sticker_packs').update({ cover_path: null }).eq('id', packId));
      await removeFiles('catalog', [pack.cover_path]);
    }
    return;
  }
  const image = await createImageBitmap(await download(first.file_path));
  const cover = await encode(image, fitIn(image.width, image.height, 256), 'image/png');
  image.close();
  const path = `sticker-packs/${pack.slug}/cover-${(await sha256(cover)).slice(0, 12)}.png`;
  if (path === pack.cover_path) return;
  await upload('catalog', path, cover, 'image/png');
  must(await supabase.from('sticker_packs').update({ cover_path: path }).eq('id', packId));
  if (pack.cover_path) await removeFiles('catalog', [pack.cover_path]);
}
