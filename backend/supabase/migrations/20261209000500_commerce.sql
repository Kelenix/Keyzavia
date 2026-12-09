-- Commerce: verified purchases, subscriptions, ad rewards, entitlements and downloads
-- (INTAKE §12–§14, §16; plan §2.5). Clients only read their own rows: every write goes through
-- the Edge Functions (service role), including for administrators (§15.5).

create type public.purchase_state as enum ('pending', 'purchased', 'cancelled', 'refunded', 'revoked');
create type public.subscription_state as enum (
  'pending', 'active', 'grace_period', 'on_hold', 'paused', 'canceled', 'expired', 'revoked'
);
create type public.entitlement_scope as enum ('plus', 'remove_ads', 'content');
create type public.entitlement_source as enum ('purchase', 'subscription', 'reward');

create table public.purchases (
  id uuid primary key default gen_random_uuid(),
  -- Kept (unlinked) when an account is deleted: verified transactions are accounting records.
  user_id uuid references auth.users (id) on delete set null,
  product_id uuid not null references public.products (id),
  -- SHA-256 of the Google Play purchase token: makes verification idempotent, never stores the token.
  purchase_token_hash text not null unique check (purchase_token_hash ~ '^[0-9a-f]{64}$'),
  order_id text unique check (length(order_id) <= 100),
  state public.purchase_state not null,
  acknowledged boolean not null default false,
  quantity int not null default 1 check (quantity between 1 and 10),
  price_micros bigint check (price_micros >= 0),
  currency char(3),
  price_source text check (price_source in ('play', 'reference', 'mock')),
  purchased_at timestamptz not null,
  refunded_at timestamptz,
  revoked_at timestamptz,
  environment public.billing_environment not null,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index purchases_user_id_idx on public.purchases (user_id);
create index purchases_product_id_idx on public.purchases (product_id);
create index purchases_purchased_at_idx on public.purchases (purchased_at desc);

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete set null,
  product_id uuid not null references public.products (id),
  purchase_token_hash text not null unique check (purchase_token_hash ~ '^[0-9a-f]{64}$'),
  latest_order_id text check (length(latest_order_id) <= 100),
  state public.subscription_state not null,
  auto_renewing boolean not null default true,
  started_at timestamptz not null,
  expires_at timestamptz not null,
  canceled_at timestamptz,
  last_event text,
  last_event_at timestamptz,
  environment public.billing_environment not null,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index subscriptions_user_id_idx on public.subscriptions (user_id);
create index subscriptions_product_id_idx on public.subscriptions (product_id);
create index subscriptions_expires_at_idx on public.subscriptions (expires_at);

-- History of subscription orders and Google Play notifications (justified addition: renewals
-- are transactions of their own, and the unique notification id makes RTDN processing idempotent).
create table public.subscription_events (
  id uuid primary key default gen_random_uuid(),
  subscription_id uuid not null references public.subscriptions (id) on delete cascade,
  event_type text not null check (event_type in (
    'purchased', 'renewed', 'recovered', 'grace_period', 'on_hold', 'paused', 'canceled',
    'restarted', 'expired', 'revoked', 'pending_purchase_canceled'
  )),
  order_id text unique check (length(order_id) <= 100),
  price_micros bigint check (price_micros >= 0),
  currency char(3),
  price_source text check (price_source in ('play', 'reference', 'mock')),
  notification_id text unique check (length(notification_id) <= 200),
  occurred_at timestamptz not null,
  environment public.billing_environment not null,
  is_demo boolean not null default false,
  created_at timestamptz not null default now()
);
create index subscription_events_subscription_id_idx on public.subscription_events (subscription_id, occurred_at desc);
create index subscription_events_occurred_at_idx on public.subscription_events (occurred_at desc);

-- Rewarded videos, verified by AdMob server-side verification (SSV): one row per transaction id.
create table public.ad_rewards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  transaction_id text not null unique check (length(transaction_id) <= 200),
  theme_id uuid not null references public.themes (id),
  verified_at timestamptz not null,
  expires_at timestamptz not null,
  environment public.billing_environment not null,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  constraint ad_rewards_period check (expires_at > verified_at)
);
create index ad_rewards_user_id_idx on public.ad_rewards (user_id, verified_at desc);
create index ad_rewards_theme_id_idx on public.ad_rewards (theme_id);

create table public.entitlements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  scope public.entitlement_scope not null,
  theme_id uuid references public.themes (id),
  sticker_pack_id uuid references public.sticker_packs (id),
  font_id uuid references public.fonts (id),
  sound_id uuid references public.sounds (id),
  source public.entitlement_source not null,
  purchase_id uuid references public.purchases (id) on delete cascade,
  subscription_id uuid references public.subscriptions (id) on delete cascade,
  ad_reward_id uuid references public.ad_rewards (id) on delete cascade,
  starts_at timestamptz not null default now(),
  -- null = permanent (one-time purchase); set for subscriptions and rewards.
  ends_at timestamptz,
  revoked_at timestamptz,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint entitlements_content_target check (
    (scope = 'content') = (num_nonnulls(theme_id, sticker_pack_id, font_id, sound_id) = 1)
    and num_nonnulls(theme_id, sticker_pack_id, font_id, sound_id) <= 1
  ),
  constraint entitlements_origin check (
    num_nonnulls(purchase_id, subscription_id, ad_reward_id) = 1
    and (source = 'purchase') = (purchase_id is not null)
    and (source = 'subscription') = (subscription_id is not null)
    and (source = 'reward') = (ad_reward_id is not null)
  ),
  constraint entitlements_temporary check (source = 'purchase' or ends_at is not null),
  constraint entitlements_period check (ends_at is null or ends_at > starts_at)
);
create index entitlements_user_id_idx on public.entitlements (user_id);
create index entitlements_theme_id_idx on public.entitlements (theme_id);
create index entitlements_sticker_pack_id_idx on public.entitlements (sticker_pack_id);
create index entitlements_font_id_idx on public.entitlements (font_id);
create index entitlements_sound_id_idx on public.entitlements (sound_id);
-- Idempotency: a purchase, subscription or reward grants each right once.
create unique index entitlements_purchase_uniq on public.entitlements
  (purchase_id, scope, theme_id, sticker_pack_id, font_id, sound_id) nulls not distinct
  where purchase_id is not null;
create unique index entitlements_subscription_uniq on public.entitlements (subscription_id)
  where subscription_id is not null;
create unique index entitlements_ad_reward_uniq on public.entitlements (ad_reward_id)
  where ad_reward_id is not null;

create function private.is_active_entitlement(e public.entitlements)
returns boolean
language sql
stable
as $$
  select e.revoked_at is null and e.starts_at <= now() and (e.ends_at is null or e.ends_at > now());
$$;

-- Authorized downloads (trace kept for statistics); counted on the theme for popularity.
create table public.downloads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete set null,
  theme_id uuid references public.themes (id) on delete cascade,
  sticker_pack_id uuid references public.sticker_packs (id) on delete cascade,
  font_id uuid references public.fonts (id) on delete cascade,
  sound_id uuid references public.sounds (id) on delete cascade,
  version int not null default 1 check (version > 0),
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  constraint downloads_one_target check (num_nonnulls(theme_id, sticker_pack_id, font_id, sound_id) = 1)
);
create index downloads_user_id_idx on public.downloads (user_id);
create index downloads_theme_id_idx on public.downloads (theme_id, created_at desc);
create index downloads_sticker_pack_id_idx on public.downloads (sticker_pack_id);
create index downloads_font_id_idx on public.downloads (font_id);
create index downloads_sound_id_idx on public.downloads (sound_id);
create index downloads_created_at_idx on public.downloads (created_at desc);

create function private.count_theme_download()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' and new.theme_id is not null then
    update public.themes set download_count = download_count + 1 where id = new.theme_id;
  elsif tg_op = 'DELETE' and old.theme_id is not null then
    update public.themes set download_count = greatest(download_count - 1, 0) where id = old.theme_id;
  end if;
  return null;
end;
$$;
create trigger downloads_count after insert or delete on public.downloads
  for each row execute function private.count_theme_download();

do $$
declare
  t text;
begin
  foreach t in array array['purchases', 'subscriptions', 'entitlements'] loop
    execute format('create trigger %1$s_updated_at before update on public.%1$I
      for each row execute function private.set_updated_at()', t);
  end loop;
  foreach t in array array['purchases', 'subscriptions', 'entitlements', 'ad_rewards', 'downloads'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "Users read their %1$s" on public.%1$I for select to authenticated
      using (user_id = (select auth.uid()) or private.is_admin_aal2())', t);
    execute format('revoke insert, update, delete, truncate on public.%I from anon, authenticated', t);
  end loop;
end;
$$;

alter table public.subscription_events enable row level security;
revoke insert, update, delete, truncate on public.subscription_events from anon, authenticated;
create policy "Users read their subscription events" on public.subscription_events
  for select to authenticated using (
    exists (select 1 from public.subscriptions s where s.id = subscription_id)
  );
