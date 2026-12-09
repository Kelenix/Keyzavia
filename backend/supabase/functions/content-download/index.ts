// Gives the app the files of one catalog item (ADR-027, ADR-032): checks the caller's right to it,
// counts the download once per user and version, and returns short-lived signed URLs to the
// private files. A theme comes with its background, key sound and font; a sticker pack with its
// stickers; a font or a key sound alone with its single file. Everything the keyboard needs,
// nothing more.
//
// POST /functions/v1/content-download  {"kind": "theme" | "sticker_pack" | "font" | "sound", "slug": "..."}
// with the user's access token (anonymous too).
// 200 {kind, slug, version, config, files: [{name, url, sha256, size}]}; `url` is relative to the
// API; `config` is the theme's configuration (null for the other kinds).

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const ANON_KEY = Deno.env.get('SUPABASE_ANON_KEY')!;
const URL_LIFETIME_SECONDS = 600;
const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const BUNDLED_FONT = 'inter';

type Kind = 'theme' | 'sticker_pack' | 'font' | 'sound';
type Access = 'free' | 'premium' | 'purchase';
type Item = { id: string; slug: string; version?: number; access_type: Access; published_at: string | null };
type Theme = Item & {
  config: { background: { type: string; image?: string }; text?: { font?: string }; sound?: { id?: string } };
  theme_assets: { kind: string; path: string; sha256: string; size_bytes: number; version: number }[];
};
type StoredFile = { file_path: string; sha256: string; size_bytes: number };
type Right = { scope: string; starts_at: string; ends_at: string | null } & Record<`${Kind}_id`, string | null>;
type PackageFile = { name: string; path: string; sha256: string; size: number };

/** Table, columns read and the files of each kind (names as the keyboard expects them, docs/keyboard.md). */
const KINDS: Record<Kind, { table: string; select: string; files: (item: any) => Promise<PackageFile[]> | PackageFile[] }> = {
  theme: {
    table: 'themes',
    select: 'version,config,theme_assets(kind,path,sha256,size_bytes,version)',
    files: themeFiles,
  },
  sticker_pack: {
    table: 'sticker_packs',
    select: 'stickers(slug,file_path,sha256,size_bytes,position)',
    files: (pack: { stickers: (StoredFile & { slug: string; position: number })[] }) =>
      pack.stickers
        .sort((a, b) => a.position - b.position || a.slug.localeCompare(b.slug))
        .map((s) => file(`${s.slug}.png`, s)),
  },
  font: {
    table: 'fonts',
    select: 'file_path,sha256,size_bytes,is_bundled',
    // The bundled font ships with the app: nothing to download.
    files: (font: StoredFile & Item & { is_bundled: boolean }) => (font.is_bundled ? [] : [file(`${font.slug}.ttf`, font)]),
  },
  sound: {
    table: 'sounds',
    select: 'file_path,sha256,size_bytes',
    files: (sound: StoredFile & Item) => [file(`${sound.slug}.wav`, sound)],
  },
};

const fail = (status: number, error: string) => Response.json({ error }, { status });

const file = (name: string, stored: StoredFile): PackageFile =>
  ({ name, path: stored.file_path, sha256: stored.sha256, size: stored.size_bytes });

/** PostgREST as the service role (bypasses RLS: every check is done here). */
async function rest<T>(path: string, init: RequestInit = {}): Promise<T> {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: { apikey: SERVICE_KEY, Authorization: `Bearer ${SERVICE_KEY}`, 'Content-Type': 'application/json', ...init.headers },
  });
  if (!res.ok) throw new Error(`rest ${path.split('?')[0]} ${res.status}`);
  return (res.status === 201 ? undefined : await res.json()) as T;
}

/** The user behind the access token, as the auth service sees it (expired or revoked: none). */
async function callerId(req: Request): Promise<string | null> {
  const authorization = req.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) return null;
  const res = await fetch(`${SUPABASE_URL}/auth/v1/user`, { headers: { apikey: ANON_KEY, Authorization: authorization } });
  return res.ok ? ((await res.json()).id ?? null) : null;
}

/** Free for everyone; premium with Keyzavia Plus or its own right; purchase with its own right (H4). */
function isAllowed(kind: Kind, item: Item, rights: Right[]): boolean {
  if (item.access_type === 'free') return true;
  const now = Date.now();
  return rights.some((right) =>
    Date.parse(right.starts_at) <= now && (right.ends_at === null || Date.parse(right.ends_at) > now) &&
    ((right.scope === 'plus' && item.access_type === 'premium') || (right.scope === 'content' && right[`${kind}_id`] === item.id))
  );
}

async function storedFile(table: 'sounds' | 'fonts', slug: string, extra = ''): Promise<StoredFile> {
  const [found] = await rest<StoredFile[]>(`${table}?slug=eq.${slug}${extra}&select=file_path,sha256,size_bytes`);
  if (!found) throw new Error(`${table} ${slug} missing`);
  return found;
}

/** A theme's background, key sound and font. The sound and font follow the theme's own rights. */
async function themeFiles(theme: Theme): Promise<PackageFile[]> {
  const files: PackageFile[] = [];
  const { background, text, sound } = theme.config;
  if (background.type === 'image') {
    const asset = theme.theme_assets.find((a) => a.kind === 'background' && a.version === theme.version);
    if (!asset || !background.image) throw new Error(`theme ${theme.slug} has no background`);
    files.push({ name: background.image, path: asset.path, sha256: asset.sha256, size: asset.size_bytes });
  }
  if (sound?.id) files.push(file(`sounds/${sound.id}.wav`, await storedFile('sounds', sound.id)));
  if (text?.font && text.font !== BUNDLED_FONT) {
    files.push(file(`fonts/${text.font}.ttf`, await storedFile('fonts', text.font, '&is_bundled=eq.false')));
  }
  return files;
}

async function signedUrl(path: string): Promise<string> {
  const res = await fetch(`${SUPABASE_URL}/storage/v1/object/sign/content/${path}`, {
    method: 'POST',
    headers: { apikey: SERVICE_KEY, Authorization: `Bearer ${SERVICE_KEY}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ expiresIn: URL_LIFETIME_SECONDS }),
  });
  if (!res.ok) throw new Error(`sign ${res.status}`);
  return `/storage/v1${(await res.json()).signedURL}`;
}

/** Popularity counts people, not retries: one row per user, item and version. */
async function countDownload(userId: string, kind: Kind, item: Item, version: number): Promise<void> {
  const target = `${kind}_id`;
  const seen = await rest<unknown[]>(
    `downloads?user_id=eq.${userId}&${target}=eq.${item.id}&version=eq.${version}&select=id&limit=1`,
  );
  if (seen.length === 0) {
    await rest('downloads', {
      method: 'POST',
      headers: { Prefer: 'return=minimal' },
      body: JSON.stringify({ user_id: userId, [target]: item.id, version }),
    });
  }
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  const body = await req.json().catch(() => null);
  const kind: unknown = body?.kind ?? 'theme';
  const slug: unknown = body?.slug;
  if (typeof kind !== 'string' || !(kind in KINDS)) return fail(400, 'invalid_kind');
  if (typeof slug !== 'string' || !SLUG.test(slug)) return fail(400, 'invalid_slug');
  const { table, select, files } = KINDS[kind as Kind];
  try {
    const [item] = await rest<Item[]>(`${table}?slug=eq.${slug}&status=eq.published&select=id,slug,access_type,published_at,${select}`);
    if (!item || (item.published_at !== null && Date.parse(item.published_at) > Date.now())) {
      return fail(404, 'not_found');
    }
    if (item.access_type !== 'free') {
      const rights = await rest<Right[]>(
        `entitlements?user_id=eq.${userId}&revoked_at=is.null&select=scope,starts_at,ends_at,` +
          'theme_id,sticker_pack_id,font_id,sound_id',
      );
      if (!isAllowed(kind as Kind, item, rights)) return fail(403, 'entitlement_required');
    }
    const listed = await files(item);
    if (listed.length === 0) return fail(404, 'not_found');
    const signed = await Promise.all(listed.map(async ({ name, path, sha256, size }) => ({ name, url: await signedUrl(path), sha256, size })));
    const version = item.version ?? 1;
    await countDownload(userId, kind as Kind, item, version);
    const config = kind === 'theme' ? (item as Theme).config : null;
    return Response.json({ kind, slug: item.slug, version, config, files: signed });
  } catch (error) {
    // No user data in the logs: only which step failed.
    console.error('content-download failed', String(error));
    return fail(500, 'internal_error');
  }
});
