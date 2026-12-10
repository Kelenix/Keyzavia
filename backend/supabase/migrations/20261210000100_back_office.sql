-- Back-office (INTAKE §15, Inc-8): sign-in lockout, publication checks and the statistics read by
-- the administrators. Everything else the back-office does goes through the RLS policies above.

-- Sign-in lockout (§15.1) -----------------------------------------------------------------------
-- The auth service calls these hooks after each password and TOTP check. Five failures within
-- 15 minutes lock that step of the account for 15 minutes, whatever the IP address (the auth
-- service also limits requests per IP). A successful check clears the failures of its step.
create table private.sign_in_failures (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  step text not null check (step in ('password', 'totp')),
  failed_at timestamptz not null default now()
);
create index sign_in_failures_user_idx on private.sign_in_failures (user_id, step, failed_at desc);
alter table private.sign_in_failures enable row level security;

create function private.check_sign_in(account uuid, sign_in_step text, valid boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from private.sign_in_failures where failed_at < now() - interval '1 day';
  if (
    select count(*) from private.sign_in_failures
    where user_id = account and step = sign_in_step and failed_at > now() - interval '15 minutes'
  ) >= 5 then
    return jsonb_build_object('decision', 'reject', 'message', 'Too many failed attempts: try again in 15 minutes.');
  end if;
  if valid then
    delete from private.sign_in_failures where user_id = account and step = sign_in_step;
  else
    insert into private.sign_in_failures (user_id, step) values (account, sign_in_step);
  end if;
  return jsonb_build_object('decision', 'continue');
end;
$$;

create function private.password_attempt_hook(event jsonb)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select private.check_sign_in((event ->> 'user_id')::uuid, 'password', (event ->> 'valid')::boolean);
$$;

create function private.totp_attempt_hook(event jsonb)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select private.check_sign_in((event ->> 'user_id')::uuid, 'totp', (event ->> 'valid')::boolean);
$$;

revoke all on function private.check_sign_in(uuid, text, boolean), private.password_attempt_hook(jsonb),
  private.totp_attempt_hook(jsonb) from public, anon, authenticated, service_role;
grant usage on schema private to supabase_auth_admin;
grant execute on function private.password_attempt_hook(jsonb), private.totp_attempt_hook(jsonb)
  to supabase_auth_admin;

-- Publication checks (§15.3) --------------------------------------------------------------------
-- An administrator can only publish or schedule a theme with the pictures of its current version
-- (and its background when it has one). Seeds insert the themes before their pictures: they are
-- not administrative actions and are not checked.
create function private.check_theme_pictures()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  kinds text[];
begin
  if new.status in ('published', 'scheduled') and private.is_admin() then
    select array_agg(kind::text) into kinds from public.theme_assets
    where theme_id = new.id and version = new.version;
    if not coalesce(kinds @> array['thumbnail', 'preview'], false)
       or (new.config #>> '{background,type}' = 'image' and not 'background' = any (kinds)) then
      raise exception 'theme % has no pictures for version %', new.slug, new.version
        using errcode = 'check_violation';
    end if;
  end if;
  return new;
end;
$$;
create trigger themes_pictures before insert or update of status, version, config on public.themes
  for each row execute function private.check_theme_pictures();

alter table public.fonts add constraint fonts_live_has_preview
  check (status in ('draft', 'archived') or preview_path is not null);
alter table public.sticker_packs add constraint sticker_packs_live_has_cover
  check (status in ('draft', 'archived') or cover_path is not null);

-- Once published, a slug names files on the phones (themes, fonts, packs, sounds): it never changes.
create function private.keep_published_slug()
returns trigger
language plpgsql
as $$
begin
  if new.slug <> old.slug and old.published_at is not null then
    raise exception '% % was published: its slug cannot change', tg_table_name, old.slug
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
do $$
declare
  t text;
begin
  foreach t in array array['themes', 'fonts', 'sticker_packs', 'sounds'] loop
    execute format('create trigger %1$s_keep_slug before update of slug on public.%1$I
      for each row execute function private.keep_published_slug()', t);
  end loop;
end;
$$;

-- Statistics (§15.2, §15.3) ---------------------------------------------------------------------
-- Days are UTC days. Demo and simulated (mock) rows are counted like the others: production never
-- contains any (ADR-008, ADR-019).
create function public.admin_dashboard(days int default 30)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  first_day timestamptz := date_trunc('day', now()) - make_interval(days => least(greatest(days, 1), 366) - 1);
  active bigint;
  buyers bigint;
begin
  if not private.is_admin_aal2() then
    raise exception 'administrators only' using errcode = 'insufficient_privilege';
  end if;
  select count(distinct user_id) into active from public.devices where last_seen_at >= first_day;
  select count(distinct user_id) into buyers from (
    select user_id from public.purchases where state = 'purchased' and purchased_at >= first_day
    union
    select user_id from public.subscriptions where started_at >= first_day
  ) as b where user_id is not null;

  return jsonb_build_object(
    'since', first_day,
    'installations', (select count(*) from public.devices where first_seen_at >= first_day),
    'activeToday', (select count(distinct user_id) from public.devices where last_seen_at >= now() - interval '1 day'),
    'activeMonth', (select count(distinct user_id) from public.devices where last_seen_at >= now() - interval '30 days'),
    'activeInPeriod', active,
    'keyboardsEnabled', (select count(*) from public.devices where keyboard_enabled_at >= first_day),
    'liveThemes', (select count(*) from public.themes where private.is_live(status, published_at)),
    'downloads', (select count(*) from public.downloads where created_at >= first_day),
    'purchases', (select count(*) from public.purchases where state = 'purchased' and purchased_at >= first_day),
    'activeSubscriptions', (
      select count(*) from public.subscriptions
      where state in ('active', 'grace_period', 'canceled') and expires_at > now()
    ),
    'buyers', buyers,
    'conversionRate', case when active > 0 then round(buyers::numeric / active, 4) else 0 end,
    'daily', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'day', d.day::date,
        'installations', coalesce(i.n, 0),
        'downloads', coalesce(dl.n, 0),
        'purchases', coalesce(p.n, 0)
      ) order by d.day), '[]')
      from generate_series(first_day, date_trunc('day', now()), interval '1 day') as d (day)
      left join (
        select date_trunc('day', first_seen_at) as day, count(*) as n from public.devices
        where first_seen_at >= first_day group by 1
      ) as i using (day)
      left join (
        select date_trunc('day', created_at) as day, count(*) as n from public.downloads
        where created_at >= first_day group by 1
      ) as dl using (day)
      left join (
        select date_trunc('day', purchased_at) as day, count(*) as n from public.purchases
        where state = 'purchased' and purchased_at >= first_day group by 1
      ) as p using (day)
    ),
    'popularThemes', (
      select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'slug', t.slug, 'name', t.name, 'downloads', top.n)
        order by top.n desc, t.slug), '[]')
      from (
        select theme_id, count(*) as n from public.downloads
        where theme_id is not null and created_at >= first_day
        group by theme_id order by n desc limit 10
      ) as top
      join public.themes t on t.id = top.theme_id
    )
  );
end;
$$;

-- Favorites are private rows: only their total leaves the base (security definer).
create function public.admin_theme_stats(theme uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_admin_aal2() then
    raise exception 'administrators only' using errcode = 'insufficient_privilege';
  end if;
  return (
    select jsonb_build_object(
      'downloads', t.download_count,
      'applies', t.apply_count,
      'recentDownloads', (
        select count(*) from public.downloads d
        where d.theme_id = t.id and d.created_at > now() - interval '30 days'
      ),
      'favorites', (select count(*) from public.favorites f where f.theme_id = t.id),
      'purchases', (
        select count(*) from public.purchases p
        join public.product_items pi on pi.product_id = p.product_id
        where pi.theme_id = t.id and p.state = 'purchased'
      ),
      'daily', (
        select coalesce(jsonb_agg(jsonb_build_object('day', d.day::date, 'downloads', coalesce(n.n, 0)) order by d.day), '[]')
        from generate_series(date_trunc('day', now()) - interval '29 days', date_trunc('day', now()), interval '1 day') as d (day)
        left join (
          select date_trunc('day', created_at) as day, count(*) as n from public.downloads
          where theme_id = t.id and created_at > now() - interval '30 days' group by 1
        ) as n using (day)
      )
    )
    from public.themes t where t.id = theme
  );
end;
$$;

revoke all on function public.admin_dashboard(int), public.admin_theme_stats(uuid) from public, anon;
grant execute on function public.admin_dashboard(int), public.admin_theme_stats(uuid) to authenticated;
