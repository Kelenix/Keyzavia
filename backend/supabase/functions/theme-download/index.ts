// Gives the app the files of one catalog theme (ADR-027): checks the caller's right to the theme,
// counts the download once per user and version, and returns short-lived signed URLs to the
// private files (background, key sound, font). Everything the keyboard needs, nothing more.
//
// POST /functions/v1/theme-download  {"slug": "..."}  with the user's access token (anonymous too).
// 200 {slug, version, config, files: [{name, url, sha256, size}]}; `url` is relative to the API.

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const ANON_KEY = Deno.env.get('SUPABASE_ANON_KEY')!;
const URL_LIFETIME_SECONDS = 600;
const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const BUNDLED_FONT = 'inter';

type Theme = {
  id: string;
  slug: string;
  version: number;
  access_type: 'free' | 'premium' | 'purchase';
  published_at: string | null;
  config: { background: { type: string; image?: string }; text?: { font?: string }; sound?: { id?: string } };
  theme_assets: { kind: string; path: string; sha256: string; size_bytes: number; version: number }[];
};
type Right = { scope: string; theme_id: string | null; starts_at: string; ends_at: string | null };
type StoredFile = { file_path: string; sha256: string; size_bytes: number };
type PackageFile = { name: string; path: string; sha256: string; size: number };

const fail = (status: number, error: string) => Response.json({ error }, { status });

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

/** Free themes for everyone; premium with Keyzavia Plus or its own right; purchase with its own right (H4). */
function isAllowed(theme: Theme, rights: Right[]): boolean {
  if (theme.access_type === 'free') return true;
  const now = Date.now();
  return rights.some((right) =>
    Date.parse(right.starts_at) <= now && (right.ends_at === null || Date.parse(right.ends_at) > now) &&
    ((right.scope === 'plus' && theme.access_type === 'premium') || (right.scope === 'content' && right.theme_id === theme.id))
  );
}

async function storedFile(table: 'sounds' | 'fonts', slug: string, extra = ''): Promise<StoredFile> {
  const [file] = await rest<StoredFile[]>(`${table}?slug=eq.${slug}${extra}&select=file_path,sha256,size_bytes`);
  if (!file) throw new Error(`${table} ${slug} missing`);
  return file;
}

/** The private files the keyboard reads for this theme (docs/keyboard.md). */
async function packageFiles(theme: Theme): Promise<PackageFile[]> {
  const files: PackageFile[] = [];
  const { background, text, sound } = theme.config;
  if (background.type === 'image') {
    const asset = theme.theme_assets.find((a) => a.kind === 'background' && a.version === theme.version);
    if (!asset || !background.image) throw new Error(`theme ${theme.slug} has no background`);
    files.push({ name: background.image, path: asset.path, sha256: asset.sha256, size: asset.size_bytes });
  }
  if (sound?.id) {
    const file = await storedFile('sounds', sound.id);
    files.push({ name: `sounds/${sound.id}.wav`, path: file.file_path, sha256: file.sha256, size: file.size_bytes });
  }
  if (text?.font && text.font !== BUNDLED_FONT) {
    const file = await storedFile('fonts', text.font, '&is_bundled=eq.false');
    files.push({ name: `fonts/${text.font}.ttf`, path: file.file_path, sha256: file.sha256, size: file.size_bytes });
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

/** Popularity counts people, not retries: one row per user, theme and version. */
async function countDownload(userId: string, theme: Theme): Promise<void> {
  const seen = await rest<unknown[]>(
    `downloads?user_id=eq.${userId}&theme_id=eq.${theme.id}&version=eq.${theme.version}&select=id&limit=1`,
  );
  if (seen.length === 0) {
    await rest('downloads', {
      method: 'POST',
      headers: { Prefer: 'return=minimal' },
      body: JSON.stringify({ user_id: userId, theme_id: theme.id, version: theme.version }),
    });
  }
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return fail(405, 'method_not_allowed');
  const userId = await callerId(req);
  if (!userId) return fail(401, 'unauthorized');
  const slug = await req.json().then((body) => body?.slug).catch(() => null);
  if (typeof slug !== 'string' || !SLUG.test(slug)) return fail(400, 'invalid_slug');
  try {
    const [theme] = await rest<Theme[]>(
      `themes?slug=eq.${slug}&status=eq.published&select=id,slug,version,access_type,published_at,config,` +
        'theme_assets(kind,path,sha256,size_bytes,version)',
    );
    if (!theme || (theme.published_at !== null && Date.parse(theme.published_at) > Date.now())) {
      return fail(404, 'not_found');
    }
    if (theme.access_type !== 'free') {
      const rights = await rest<Right[]>(
        `entitlements?user_id=eq.${userId}&revoked_at=is.null&select=scope,theme_id,starts_at,ends_at`,
      );
      if (!isAllowed(theme, rights)) return fail(403, 'entitlement_required');
    }
    const files = await packageFiles(theme);
    const signed = await Promise.all(files.map(async ({ name, path, sha256, size }) => ({ name, url: await signedUrl(path), sha256, size })));
    await countDownload(userId, theme);
    return Response.json({ slug: theme.slug, version: theme.version, config: theme.config, files: signed });
  } catch (error) {
    // No user data in the logs: only which step failed.
    console.error('theme-download failed', String(error));
    return fail(500, 'internal_error');
  }
});
