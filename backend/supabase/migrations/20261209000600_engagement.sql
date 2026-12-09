-- Notifications, remote configuration and privacy-friendly statistics (INTAKE §15.6, §23; H9, H10).

create type public.notification_audience as enum ('all', 'free', 'plus');

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (private.is_slug(slug)),
  title jsonb not null check (private.is_i18n(title, 80)),
  body jsonb not null check (private.is_i18n(body, 300)),
  -- In-app route only (never an external URL).
  link text check (link ~ '^/[a-z0-9/_?=&.-]*$'),
  audience public.notification_audience not null default 'all',
  status public.content_status not null default 'draft',
  published_at timestamptz,
  ends_at timestamptz,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint notifications_period check (ends_at is null or published_at is null or ends_at > published_at)
);
create index notifications_live_idx on public.notifications (published_at desc) where status = 'published';

create table public.app_settings (
  key text primary key check (key ~ '^[a-z0-9_]{1,64}$'),
  value jsonb not null,
  -- Public settings are read by the app; the others only by administrators.
  is_public boolean not null default false,
  description text check (length(description) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Whitelist of statistics events and of their property keys. Never any typed text (§19).
create table public.analytics_event_types (
  name text primary key check (name ~ '^[a-z][a-z0-9_]{1,63}$'),
  allowed_properties text[] not null default '{}',
  description text not null
);

insert into public.analytics_event_types (name, allowed_properties, description) values
  ('app_opened', '{}', 'The app was opened'),
  ('onboarding_step_completed', '{step}', 'An onboarding step was completed'),
  ('keyboard_enabled', '{}', 'Keyzavia was enabled as a system keyboard'),
  ('keyboard_selected', '{}', 'Keyzavia was selected as the current keyboard'),
  ('theme_viewed', '{theme_id}', 'A theme page was opened'),
  ('theme_previewed', '{theme_id}', 'A theme was previewed'),
  ('theme_applied', '{theme_id,source}', 'A theme was applied to the keyboard'),
  ('studio_theme_saved', '{has_photo}', 'A personal theme was saved in Keyzavia Studio'),
  ('sticker_sent', '{pack_id,method}', 'A sticker was inserted or shared'),
  ('search_performed', '{category_id,results}', 'A catalog search was run (the query itself is never sent)'),
  ('paywall_viewed', '{source}', 'The Keyzavia Plus screen was shown'),
  ('purchase_started', '{product_id}', 'A purchase flow was started'),
  ('reward_ad_completed', '{theme_id}', 'A rewarded video was watched to the end'),
  ('settings_changed', '{setting}', 'A keyboard setting was changed');

create table public.analytics_events (
  id bigint generated always as identity primary key,
  -- Pseudonymous installation id (H3); no account id, no IP address, no text.
  installation_id uuid not null,
  name text not null references public.analytics_event_types (name),
  properties jsonb not null default '{}' check (jsonb_typeof(properties) = 'object' and pg_column_size(properties) < 1024),
  app_version text check (length(app_version) <= 32),
  occurred_at timestamptz not null,
  received_at timestamptz not null default now(),
  is_demo boolean not null default false
);
create index analytics_events_name_idx on public.analytics_events (name, occurred_at desc);
create index analytics_events_occurred_at_idx on public.analytics_events (occurred_at desc);

create function private.check_analytics_event()
returns trigger
language plpgsql
as $$
declare
  allowed text[];
begin
  select allowed_properties into allowed from public.analytics_event_types where name = new.name;
  if exists (
    select 1 from jsonb_each(new.properties) as p(key, value)
    where p.key <> all (allowed)
       or jsonb_typeof(p.value) not in ('string', 'number', 'boolean')
       or (jsonb_typeof(p.value) = 'string' and length(p.value #>> '{}') > 64)
  ) then
    raise exception 'analytics property not allowed for event %', new.name using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
create trigger analytics_events_check before insert or update on public.analytics_events
  for each row execute function private.check_analytics_event();

create trigger notifications_updated_at before update on public.notifications
  for each row execute function private.set_updated_at();
create trigger app_settings_updated_at before update on public.app_settings
  for each row execute function private.set_updated_at();
create trigger notifications_audit after insert or update or delete on public.notifications
  for each row execute function private.audit();
create trigger app_settings_audit after insert or update or delete on public.app_settings
  for each row execute function private.audit('key');

alter table public.notifications enable row level security;
alter table public.app_settings enable row level security;
alter table public.analytics_event_types enable row level security;
alter table public.analytics_events enable row level security;
revoke insert, update, delete, truncate on public.analytics_events, public.analytics_event_types from anon, authenticated;

create policy "Everyone reads live notifications" on public.notifications
  for select to anon, authenticated using (
    (private.is_live(status, published_at) and (ends_at is null or ends_at > now())) or private.is_admin()
  );
create policy "Admins manage notifications" on public.notifications
  for all to authenticated using (private.is_admin_aal2()) with check (private.is_admin_aal2());

create policy "Everyone reads public settings" on public.app_settings
  for select to anon, authenticated using (is_public or private.is_admin());
create policy "Admins manage settings" on public.app_settings
  for all to authenticated using (private.is_admin_aal2()) with check (private.is_admin_aal2());

create policy "Admins read event types" on public.analytics_event_types
  for select to authenticated using (private.is_admin());
create policy "Admins read statistics" on public.analytics_events
  for select to authenticated using (private.is_admin_aal2());
