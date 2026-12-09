-- Catalog: categories, themes and their assets, fonts, stickers, sounds, collections, products
-- (INTAKE §8, §10, §12, §16). Published content is public; only administrators in aal2 write.

create type public.asset_kind as enum ('thumbnail', 'preview', 'background');
create type public.collection_kind as enum ('featured', 'seasonal', 'editorial');
create type public.product_type as enum ('one_time', 'subscription');
create type public.product_kind as enum ('content', 'remove_ads', 'plus');

-- Storage object path inside a bucket (no leading slash, no traversal).
create function private.is_object_path(value text)
returns boolean
language sql
immutable
as $$
  select value ~ '^[a-z0-9][a-z0-9_-]*(/[a-z0-9][a-z0-9._-]*)*$' and value !~ '\.\.' and length(value) <= 200;
$$;

create function private.search_text(name jsonb, tags text[])
returns text
language sql
immutable
as $$
  select lower(concat_ws(' ', name ->> 'fr', name ->> 'en', name ->> 'it', array_to_string(tags, ' ')));
$$;

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  name jsonb not null check (private.is_i18n(name, 60)),
  description jsonb check (description is null or private.is_i18n(description)),
  icon text check (icon ~ '^[a-z0-9_]{1,40}$'),
  position int not null default 0,
  is_active boolean not null default true,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.themes (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  name jsonb not null check (private.is_i18n(name, 60)),
  description jsonb not null check (private.is_i18n(description)),
  category_id uuid not null references public.categories (id),
  tags text[] not null default '{}' check (cardinality(tags) <= 20),
  config jsonb not null check (extensions.jsonb_matches_schema(private.keyboard_theme_schema(), config)),
  access_type public.access_type not null default 'free',
  reward_eligible boolean not null default false,
  version int not null default 1 check (version > 0),
  size_bytes bigint not null default 0 check (size_bytes >= 0),
  license text not null default 'Keyzavia original' check (length(license) <= 200),
  status public.content_status not null default 'draft',
  published_at timestamptz,
  position int not null default 0,
  download_count bigint not null default 0 check (download_count >= 0),
  apply_count bigint not null default 0 check (apply_count >= 0),
  search_text text generated always as (private.search_text(name, tags)) stored,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint themes_reward_only_premium check (not reward_eligible or access_type = 'premium'),
  constraint themes_scheduled_has_date check (status <> 'scheduled' or published_at is not null)
);
create index themes_category_id_idx on public.themes (category_id);
create index themes_live_idx on public.themes (published_at desc) where status = 'published';
create index themes_popular_idx on public.themes (download_count desc) where status = 'published';
create index themes_search_idx on public.themes using gin (search_text extensions.gin_trgm_ops);
create index themes_tags_idx on public.themes using gin (tags);

create table public.theme_assets (
  id uuid primary key default gen_random_uuid(),
  theme_id uuid not null references public.themes (id) on delete cascade,
  version int not null check (version > 0),
  kind public.asset_kind not null,
  bucket text not null check (bucket in ('catalog', 'content')),
  path text not null unique check (private.is_object_path(path)),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint not null check (size_bytes > 0),
  width int check (width > 0),
  height int check (height > 0),
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (theme_id, version, kind),
  -- Downloadable backgrounds live in the private bucket, catalog images in the public one.
  constraint theme_assets_bucket check ((kind = 'background') = (bucket = 'content'))
);

create table public.fonts (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  family text not null check (length(family) between 1 and 80),
  access_type public.access_type not null default 'free',
  is_bundled boolean not null default false,
  file_path text unique check (private.is_object_path(file_path)),
  sha256 text check (sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint check (size_bytes > 0),
  preview_path text check (private.is_object_path(preview_path)),
  license text not null check (length(license) <= 200),
  status public.content_status not null default 'draft',
  published_at timestamptz,
  position int not null default 0,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint fonts_file_or_bundled check (is_bundled or num_nonnulls(file_path, sha256, size_bytes) = 3)
);

create table public.sticker_packs (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  name jsonb not null check (private.is_i18n(name, 60)),
  description jsonb check (description is null or private.is_i18n(description)),
  access_type public.access_type not null default 'free',
  cover_path text check (private.is_object_path(cover_path)),
  status public.content_status not null default 'draft',
  published_at timestamptz,
  position int not null default 0,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.stickers (
  id uuid primary key default gen_random_uuid(),
  pack_id uuid not null references public.sticker_packs (id) on delete cascade,
  slug text not null check (private.is_slug(slug)),
  file_path text not null unique check (private.is_object_path(file_path)),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint not null check (size_bytes > 0),
  width int not null check (width > 0),
  height int not null check (height > 0),
  emojis text[] not null default '{}' check (cardinality(emojis) <= 10),
  position int not null default 0,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (pack_id, slug)
);

create table public.sounds (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  name jsonb not null check (private.is_i18n(name, 60)),
  access_type public.access_type not null default 'free',
  file_path text not null unique check (private.is_object_path(file_path)),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint not null check (size_bytes > 0),
  duration_ms int not null check (duration_ms between 1 and 2000),
  status public.content_status not null default 'draft',
  published_at timestamptz,
  position int not null default 0,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.collections (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  kind public.collection_kind not null,
  name jsonb not null check (private.is_i18n(name, 60)),
  description jsonb check (description is null or private.is_i18n(description)),
  starts_at timestamptz,
  ends_at timestamptz,
  position int not null default 0,
  is_active boolean not null default true,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint collections_period check (ends_at is null or starts_at is null or ends_at > starts_at)
);

create table public.collection_items (
  id uuid primary key default gen_random_uuid(),
  collection_id uuid not null references public.collections (id) on delete cascade,
  theme_id uuid references public.themes (id) on delete cascade,
  sticker_pack_id uuid references public.sticker_packs (id) on delete cascade,
  font_id uuid references public.fonts (id) on delete cascade,
  position int not null default 0,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint collection_items_one_target check (num_nonnulls(theme_id, sticker_pack_id, font_id) = 1),
  unique nulls not distinct (collection_id, theme_id, sticker_pack_id, font_id)
);
create index collection_items_theme_id_idx on public.collection_items (theme_id);
create index collection_items_sticker_pack_id_idx on public.collection_items (sticker_pack_id);
create index collection_items_font_id_idx on public.collection_items (font_id);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  store_product_id text not null unique check (store_product_id ~ '^[a-z][a-z0-9_.]{2,99}$'),
  type public.product_type not null,
  kind public.product_kind not null,
  name jsonb not null check (private.is_i18n(name, 80)),
  base_plan_id text check (base_plan_id ~ '^[a-z0-9-]{1,63}$'),
  -- Indicative price for the local simulation and admin estimates. The app always shows the
  -- price returned by Google Play (§12.2).
  reference_price_micros bigint check (reference_price_micros >= 0),
  reference_currency char(3) not null default 'USD',
  is_active boolean not null default true,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint products_subscription_is_plus check ((type = 'subscription') = (kind = 'plus')),
  constraint products_subscription_base_plan check ((type = 'subscription') = (base_plan_id is not null))
);

create table public.product_items (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products (id) on delete cascade,
  theme_id uuid references public.themes (id) on delete cascade,
  sticker_pack_id uuid references public.sticker_packs (id) on delete cascade,
  font_id uuid references public.fonts (id) on delete cascade,
  sound_id uuid references public.sounds (id) on delete cascade,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint product_items_one_target check (num_nonnulls(theme_id, sticker_pack_id, font_id, sound_id) = 1),
  unique nulls not distinct (product_id, theme_id, sticker_pack_id, font_id, sound_id)
);
create index product_items_theme_id_idx on public.product_items (theme_id);
create index product_items_sticker_pack_id_idx on public.product_items (sticker_pack_id);
create index product_items_font_id_idx on public.product_items (font_id);
create index product_items_sound_id_idx on public.product_items (sound_id);

-- Shared plumbing: updated_at, audit trail, RLS and the administrators' write policy.
do $$
declare
  t text;
begin
  foreach t in array array[
    'categories', 'themes', 'theme_assets', 'fonts', 'sticker_packs', 'stickers', 'sounds',
    'collections', 'collection_items', 'products', 'product_items'
  ] loop
    execute format('create trigger %1$s_updated_at before update on public.%1$I
      for each row execute function private.set_updated_at()', t);
    execute format('create trigger %1$s_audit after insert or update or delete on public.%1$I
      for each row execute function private.audit()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "Admins manage %1$s" on public.%1$I for all to authenticated
      using (private.is_admin_aal2()) with check (private.is_admin_aal2())', t);
  end loop;
end;
$$;

-- Public read policies. Child rows reuse the parent's policy through `exists`, which is itself
-- filtered by the parent's RLS.
create policy "Everyone reads active categories" on public.categories
  for select to anon, authenticated using (is_active or private.is_admin());
create policy "Everyone reads live themes" on public.themes
  for select to anon, authenticated using (private.is_live(status, published_at) or private.is_admin());
create policy "Everyone reads assets of visible themes" on public.theme_assets
  for select to anon, authenticated using (exists (select 1 from public.themes t where t.id = theme_id));
create policy "Everyone reads live fonts" on public.fonts
  for select to anon, authenticated using (private.is_live(status, published_at) or private.is_admin());
create policy "Everyone reads live sticker packs" on public.sticker_packs
  for select to anon, authenticated using (private.is_live(status, published_at) or private.is_admin());
create policy "Everyone reads stickers of visible packs" on public.stickers
  for select to anon, authenticated using (exists (select 1 from public.sticker_packs p where p.id = pack_id));
create policy "Everyone reads live sounds" on public.sounds
  for select to anon, authenticated using (private.is_live(status, published_at) or private.is_admin());
create policy "Everyone reads current collections" on public.collections
  for select to anon, authenticated using (
    (is_active and (starts_at is null or starts_at <= now()) and (ends_at is null or ends_at > now()))
    or private.is_admin()
  );
create policy "Everyone reads items of visible collections" on public.collection_items
  for select to anon, authenticated using (exists (select 1 from public.collections c where c.id = collection_id));
create policy "Everyone reads active products" on public.products
  for select to anon, authenticated using (is_active or private.is_admin());
create policy "Everyone reads items of visible products" on public.product_items
  for select to anon, authenticated using (exists (select 1 from public.products p where p.id = product_id));
