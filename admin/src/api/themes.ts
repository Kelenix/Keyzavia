import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { fitIn, readImage, encode, sha256, sniffFile } from '../lib/files';
import { PREVIEW_WIDTH, svgToPng, themeSvg, THUMBNAIL_WIDTH } from '../lib/render';
import { download, must, removeFiles, supabase, upload, type Bucket } from '../lib/supabase';
import type { Font, I18n, Sound, Status, Theme, ThemeAsset, ThemeConfig } from '../lib/types';

export const PAGE_SIZE = 20;

const THEME_COLUMNS =
  'id,slug,name,description,category_id,tags,config,access_type,reward_eligible,version,license,status,' +
  'published_at,updated_at,download_count,theme_assets(kind,path,version,size_bytes),product_items(product_id)';

/** Text safe inside a PostgREST filter (no wildcard, separator or bracket). */
export const searchTerm = (text: string) => text.trim().toLowerCase().replace(/[%_,()*\\:."']/g, ' ').trim();

export interface ThemeListParams {
  search: string;
  status: Status | null;
  categoryId: string | null;
  page: number;
}

export type ThemeListItem = Pick<
  Theme,
  'id' | 'slug' | 'name' | 'status' | 'access_type' | 'published_at' | 'updated_at' | 'download_count' | 'version' | 'theme_assets'
> & { category: { name: I18n } | null };

export const useThemeList = (params: ThemeListParams) =>
  useQuery({
    queryKey: ['themes', params],
    placeholderData: keepPreviousData,
    queryFn: async () => {
      let query = supabase
        .from('themes')
        .select('id,slug,name,status,access_type,published_at,updated_at,download_count,version,category:categories(name),theme_assets(kind,path,version)', { count: 'exact' });
      const term = searchTerm(params.search);
      if (term) query = query.or(`search_text.ilike.%${term}%,slug.ilike.%${term}%`);
      if (params.status) query = query.eq('status', params.status);
      if (params.categoryId) query = query.eq('category_id', params.categoryId);
      const from = (params.page - 1) * PAGE_SIZE;
      const { data, error, count } = await query.order('updated_at', { ascending: false }).range(from, from + PAGE_SIZE - 1);
      if (error) throw error;
      return { rows: data as unknown as ThemeListItem[], total: count ?? 0 };
    },
  });

export const useTheme = (id: string | null) =>
  useQuery({
    queryKey: ['theme', id],
    enabled: Boolean(id),
    queryFn: async () => must(await supabase.from('themes').select(THEME_COLUMNS).eq('id', id!).single()) as unknown as Theme,
  });

/** The background picture of the theme's current version (private file). */
export const useThemeBackground = (theme: Theme | undefined) => {
  const asset = theme?.theme_assets.find((a) => a.kind === 'background' && a.version === theme.version);
  return useQuery({
    queryKey: ['theme-background', asset?.path],
    enabled: Boolean(asset),
    staleTime: Infinity,
    queryFn: () => download(asset!.path),
  });
};

export interface ThemeStats {
  downloads: number;
  applies: number;
  recentDownloads: number;
  favorites: number;
  purchases: number;
  daily: { day: string; downloads: number }[];
}

export const useThemeStats = (id: string | null) =>
  useQuery({
    queryKey: ['theme-stats', id],
    enabled: Boolean(id),
    queryFn: async () => must(await supabase.rpc('admin_theme_stats', { theme: id })) as ThemeStats,
  });

// Saving ---------------------------------------------------------------------------------------

export const NEW_BACKGROUND = 'background.jpg';

/**
 * A background picture checked and made ready for the keyboard: JPEG, at most 1440 px on each
 * side, nothing but its pixels.
 */
export async function prepareBackground(file: File): Promise<Blob> {
  const image = await readImage(file, { maxBytes: 15 * 1024 * 1024, minSide: 480 });
  try {
    return await encode(image, fitIn(image.width, image.height, 1440), 'image/jpeg', '#000000');
  } finally {
    image.close();
  }
}

/**
 * The version that receives new pictures. Once a theme has reached the phones (published or
 * archived), a change of look makes a new version: the app then sees an update, and the pictures
 * already downloaded stay valid.
 */
export function pictureVersion(theme: Pick<Theme, 'status' | 'version'> | null): number {
  if (!theme) return 1;
  return theme.status === 'published' || theme.status === 'archived' ? theme.version + 1 : theme.version;
}

export interface ThemeInput {
  slug: string;
  name: I18n;
  description: I18n;
  category_id: string;
  tags: string[];
  access_type: Theme['access_type'];
  reward_eligible: boolean;
  license: string;
  config: ThemeConfig;
  productId: string | null;
}

export interface SaveThemeArgs {
  existing: Theme | null;
  input: ThemeInput;
  /** The background picture (new or current), for an image background. */
  background: Blob | null;
  /** The look (configuration or background) changed: the pictures are made again. */
  lookChanged: boolean;
  fonts: Font[];
  sounds: Sound[];
  /** The products this theme can be sold as alone (see isOwnProduct). */
  ownProducts: string[];
  /** Called as soon as a new theme exists, before its pictures are made. */
  onCreated?: (id: string) => void;
}

const MIME = { png: 'image/png', jpeg: 'image/jpeg', webp: 'image/webp' } as const;

/**
 * Saves a theme. Its pictures (preview, thumbnail, background) are made in this browser from the
 * shared renderer, then uploaded; the theme row is updated last, so that it never points to a
 * version whose files are missing.
 */
export async function saveTheme(args: SaveThemeArgs): Promise<string> {
  const { existing, input, background, lookChanged, fonts, sounds } = args;
  const { productId, config, ...fields } = input;
  const row = { ...fields, reward_eligible: fields.access_type === 'premium' && fields.reward_eligible };
  const theme = existing ??
    (must(await supabase.from('themes').insert({ ...row, config, status: 'draft' }).select('id,version,status').single()) as Pick<
      Theme,
      'id' | 'version' | 'status'
    >);
  if (!existing) args.onCreated?.(theme.id);

  let look: Record<string, unknown> = {};
  if (!existing || lookChanged || existing.slug !== row.slug) {
    const version = pictureVersion(existing);
    const assets = await makePictures(theme.id, version, row.slug, config, background, fonts);
    must(await supabase.from('theme_assets').upsert(assets, { onConflict: 'theme_id,version,kind' }));
    const previous = existing?.theme_assets.filter((a) => a.version === version && !assets.some((n) => n.path === a.path)) ?? [];
    if (config.background.type !== 'image') {
      must(await supabase.from('theme_assets').delete().eq('theme_id', theme.id).eq('version', version).eq('kind', 'background'));
    }
    await removeOld(previous);
    // The download holds the background, the key sound and the font (function content-download).
    const sizeOf = (list: { slug: string; size_bytes: number | null }[], slug?: string) =>
      list.find((item) => item.slug === slug)?.size_bytes ?? 0;
    const backgroundSize = assets.find((a) => a.kind === 'background')?.size_bytes ?? 0;
    look = {
      config,
      version,
      size_bytes: backgroundSize + sizeOf(sounds, config.sound?.id) + sizeOf(fonts, config.text.font),
    };
  }
  must(await supabase.from('themes').update({ ...row, ...look }).eq('id', theme.id).select('id').single());
  const current = existing?.product_items.map((p) => p.product_id).filter((id) => args.ownProducts.includes(id)) ?? [];
  await linkProduct(theme.id, current, row.access_type === 'free' ? null : productId);
  return theme.id;
}

async function makePictures(themeId: string, version: number, slug: string, config: ThemeConfig, background: Blob | null, fonts: Font[]) {
  const folder = `themes/${slug}/v${version}`;
  const svg = await themeSvg(config, fonts, background ?? undefined);
  const height = Number(/height="(\d+)"/.exec(svg)?.[1] ?? 0);
  const [preview, thumbnail] = await Promise.all([svgToPng(svg, PREVIEW_WIDTH), svgToPng(svg, THUMBNAIL_WIDTH)]);
  const files: { kind: ThemeAsset['kind']; bucket: Bucket; blob: Blob; name: string; type: string; width?: number; height?: number }[] = [
    { kind: 'preview', bucket: 'catalog', blob: preview, name: 'preview.png', type: 'image/png', width: PREVIEW_WIDTH, height },
    {
      kind: 'thumbnail', bucket: 'catalog', blob: thumbnail, name: 'thumbnail.png', type: 'image/png',
      width: THUMBNAIL_WIDTH, height: Math.round(height / 2),
    },
  ];
  if (config.background.type === 'image') {
    const kind = background && (await sniffFile(background));
    if (!background || !kind || kind === 'ttf' || kind === 'otf') throw new Error('Image de fond manquante.');
    files.push({ kind: 'background', bucket: 'content', blob: background, name: config.background.image!, type: MIME[kind] });
  }
  return Promise.all(
    files.map(async (f) => {
      const path = `${folder}/${f.name}`;
      await upload(f.bucket, path, f.blob, f.type);
      return {
        theme_id: themeId, version, kind: f.kind, bucket: f.bucket, path,
        sha256: await sha256(f.blob), size_bytes: f.blob.size, width: f.width ?? null, height: f.height ?? null,
      };
    }),
  );
}

async function removeOld(assets: ThemeAsset[]) {
  await removeFiles('catalog', assets.filter((a) => a.kind !== 'background').map((a) => a.path));
  await removeFiles('content', assets.filter((a) => a.kind === 'background').map((a) => a.path));
}

/** A theme sold alone is linked to its Google Play product (§15.3); its packs are left as they are. */
async function linkProduct(themeId: string, current: string[], productId: string | null): Promise<void> {
  if (current.length === (productId ? 1 : 0) && (!productId || current[0] === productId)) return;
  if (current.length) must(await supabase.from('product_items').delete().eq('theme_id', themeId).in('product_id', current));
  if (productId) must(await supabase.from('product_items').insert({ product_id: productId, theme_id: themeId }));
}
