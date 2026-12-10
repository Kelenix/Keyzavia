-- Optional account, synchronization, statistics and data deletion (Inc-11, ADR-052 to ADR-054).
-- No typed text ever reaches these tables (INTAKE §19): every value is checked here.

-- Synchronized keyboard settings: the document the app writes for the keyboard
-- (KeyboardSettings.toJson), so that a phone signing in applies it as it is. Only languages,
-- slugs, numbers and switches: no free text can be stored.
create function private.is_keyboard_settings(value jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select private.has_only_keys(value, array['languages', 'heightScale', 'sound', 'keyFont', 'vibration',
      'suggestions', 'autocorrect', 'autoCapitalize', 'doubleSpacePeriod', 'learning'])
    and private.has_only_keys(coalesce(value -> 'sound', '{}'), array['enabled', 'volume', 'id'])
    and private.has_only_keys(coalesce(value -> 'vibration', '{}'), array['enabled', 'intensity'])
    and coalesce(jsonb_typeof(value -> 'languages') = 'array' and value -> 'languages' <@ '["en", "fr", "it"]', true)
    and coalesce(private.is_slug(value ->> 'keyFont'), true)
    and coalesce(private.is_slug(value #>> '{sound,id}'), true)
    and not exists (
      select 1 from (values
        (value -> 'heightScale'), (value #> '{sound,volume}'), (value #> '{vibration,intensity}')
      ) as n (v) where v is not null and jsonb_typeof(v) <> 'number'
    )
    and not exists (
      select 1 from (values
        (value -> 'suggestions'), (value -> 'autocorrect'), (value -> 'autoCapitalize'),
        (value -> 'doubleSpacePeriod'), (value -> 'learning'), (value #> '{sound,enabled}'),
        (value #> '{vibration,enabled}')
      ) as b (v) where v is not null and jsonb_typeof(v) <> 'boolean'
    )
    and pg_column_size(value) < 2048;
$$;

alter table public.user_preferences drop constraint user_preferences_settings_check;
alter table public.user_preferences add constraint user_preferences_settings_check
  check (private.is_keyboard_settings(settings));

-- Activity of an installation (H9): first and last day seen, keyboard activation. Functional
-- counters, without consent: no event, no content, one row per installation. Runs as the caller,
-- so the row-level rules of `devices` apply.
create function public.record_activity(
  p_installation uuid,
  p_app_version text,
  p_os_version text,
  p_locale text,
  p_keyboard_enabled boolean
)
returns void
language sql
security invoker
set search_path = ''
as $$
  insert into public.devices as d (installation_id, app_version, os_version, locale, keyboard_enabled_at)
  values (p_installation, p_app_version, p_os_version, p_locale, case when p_keyboard_enabled then now() end)
  on conflict (user_id, installation_id) do update set
    app_version = excluded.app_version,
    os_version = excluded.os_version,
    locale = excluded.locale,
    last_seen_at = now(),
    keyboard_enabled_at = coalesce(d.keyboard_enabled_at, excluded.keyboard_enabled_at);
$$;

-- Usage statistics (H9, ADR-024, ADR-053): only from an adult who said yes, for one of their own
-- installations, in small batches and at most 1000 events a day. Names and properties are checked
-- against the whitelist by the trigger of analytics_events. Returns the number of events kept.
create index analytics_events_installation_idx on public.analytics_events (installation_id, received_at desc);

create function public.record_events(p_installation uuid, p_app_version text, p_events jsonb)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  kept int;
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = 'insufficient_privilege';
  end if;
  if jsonb_typeof(p_events) is distinct from 'array' or jsonb_array_length(p_events) not between 1 and 50 then
    raise exception 'invalid_batch' using errcode = 'invalid_parameter_value';
  end if;
  if not exists (select 1 from public.devices where user_id = me and installation_id = p_installation) then
    raise exception 'unknown_installation' using errcode = 'insufficient_privilege';
  end if;
  if not exists (
       select 1 from public.current_consents
       where user_id = me and purpose = 'analytics' and granted
     ) or exists (select 1 from public.profiles where id = me and age_range = 'under_18') then
    raise exception 'consent_required' using errcode = 'insufficient_privilege';
  end if;
  if (select count(*) from public.analytics_events
      where installation_id = p_installation and received_at > now() - interval '1 day')
     + jsonb_array_length(p_events) > 1000 then
    raise exception 'too_many_events' using errcode = 'program_limit_exceeded';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_events) as e
    where jsonb_typeof(e) <> 'object'
       or not private.has_only_keys(e, array['name', 'properties', 'occurredAt'])
       or e ->> 'occurredAt' is null
       or (e ->> 'occurredAt')::timestamptz not between now() - interval '3 days' and now() + interval '5 minutes'
  ) then
    raise exception 'invalid_event' using errcode = 'invalid_parameter_value';
  end if;

  insert into public.analytics_events (installation_id, name, properties, app_version, occurred_at)
  select p_installation, e ->> 'name', coalesce(e -> 'properties', '{}'), left(p_app_version, 32),
    (e ->> 'occurredAt')::timestamptz
  from jsonb_array_elements(p_events) as e;
  get diagnostics kept = row_count;

  -- Popularity of each theme (Mes thèmes, back-office), counted from the applications.
  update public.themes t set apply_count = t.apply_count + a.n
  from (
    select e #>> '{properties,theme_id}' as theme_id, count(*) as n
    from jsonb_array_elements(p_events) as e
    where e ->> 'name' = 'theme_applied'
    group by 1
  ) as a
  where t.id::text = a.theme_id;
  return kept;
end;
$$;

-- Erasure of an account (RGPD art. 17, ADR-054), called by the account-delete Edge Function
-- before it deletes the user: the statistics of their installations go first, while the
-- installations still say whose they are. Everything else follows the user (on delete cascade);
-- purchases and subscriptions are kept without anyone attached (on delete set null).
create function public.account_delete_data(p_user uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.analytics_events
  where installation_id in (select installation_id from public.devices where user_id = p_user);
$$;

-- Installations left without use (an app uninstalled, a phone signed in to another account) keep
-- an anonymous user nobody can reach any more: deleted after 13 months without activity, like the
-- statistics. Accounts with an e-mail stay until their owner deletes them.
create function private.purge_inactive_anonymous_users()
returns int
language sql
security definer
set search_path = ''
as $$
  with gone as (
    delete from auth.users u
    where u.is_anonymous
      and not exists (select 1 from public.profiles p where p.id = u.id and p.is_demo)
      and greatest(
        u.created_at,
        coalesce(u.last_sign_in_at, u.created_at),
        coalesce((select max(d.last_seen_at) from public.devices d where d.user_id = u.id), u.created_at)
      ) < now() - interval '13 months'
    returning 1
  )
  select count(*)::int from gone;
$$;

select cron.schedule('purge-inactive-anonymous-users', '45 3 * * *', $$
  select private.purge_inactive_anonymous_users();
$$);

revoke all on function public.record_activity(uuid, text, text, text, boolean),
  public.record_events(uuid, text, jsonb), public.account_delete_data(uuid),
  private.purge_inactive_anonymous_users() from public, anon, authenticated;
grant execute on function public.record_activity(uuid, text, text, text, boolean),
  public.record_events(uuid, text, jsonb) to authenticated;
grant execute on function public.account_delete_data(uuid) to service_role;

-- Dashboard (§15.2, §23, ADR-042 completed by ADR-053). New figures:
-- - activationRate: installations of the period whose keyboard was enabled ÷ installations;
-- - retention dN: installations first seen in the period moved back N days, seen again at least
--   N days after their first day ("unbounded" retention, from the functional counters);
-- - themesViewed / themesApplied / statisticsInstallations: from the consented statistics only;
-- - churnRate: subscriptions ended (expired or revoked) in the period ÷ subscriptions that gave
--   access during the period.
create or replace function public.admin_dashboard(days int default 30)
returns jsonb
language plpgsql
stable
set search_path = ''
as $$
declare
  first_day timestamptz := date_trunc('day', now()) - make_interval(days => least(greatest(days, 1), 366) - 1);
  span interval := now() - first_day;
  active bigint;
  buyers bigint;
  installed bigint;
  ended bigint;
  subscribed bigint;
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
  select count(*) into installed from public.devices where first_seen_at >= first_day;
  select count(*) filter (where state in ('expired', 'revoked') and coalesce(last_event_at, expires_at) >= first_day),
         count(*) filter (where started_at <= now() and expires_at >= first_day)
    into ended, subscribed
  from public.subscriptions;

  return jsonb_build_object(
    'since', first_day,
    'installations', installed,
    'activeToday', (select count(distinct user_id) from public.devices where last_seen_at >= now() - interval '1 day'),
    'activeMonth', (select count(distinct user_id) from public.devices where last_seen_at >= now() - interval '30 days'),
    'activeInPeriod', active,
    'keyboardsEnabled', (select count(*) from public.devices where keyboard_enabled_at >= first_day),
    'activationRate', case when installed > 0 then round((
      select count(*) from public.devices where first_seen_at >= first_day and keyboard_enabled_at is not null
    )::numeric / installed, 4) else 0 end,
    'retention', (
      select jsonb_object_agg('d' || r.n, jsonb_build_object(
        'cohort', r.cohort,
        'rate', case when r.cohort > 0 then round(r.returned::numeric / r.cohort, 4) else 0 end
      ))
      from (
        select n.n, count(d.id) as cohort,
          count(d.id) filter (where d.last_seen_at >= d.first_seen_at + make_interval(days => n.n)) as returned
        from unnest(array[1, 7, 30]) as n (n)
        left join public.devices d
          on d.first_seen_at >= now() - span - make_interval(days => n.n)
         and d.first_seen_at < now() - make_interval(days => n.n)
        group by n.n
      ) as r
    ),
    'liveThemes', (select count(*) from public.themes where private.is_live(status, published_at)),
    'downloads', (select count(*) from public.downloads where created_at >= first_day),
    'themesViewed', (select count(*) from public.analytics_events where name = 'theme_viewed' and occurred_at >= first_day),
    'themesApplied', (select count(*) from public.analytics_events where name = 'theme_applied' and occurred_at >= first_day),
    'statisticsInstallations', (select count(distinct installation_id) from public.analytics_events where occurred_at >= first_day),
    'purchases', (select count(*) from public.purchases where state = 'purchased' and purchased_at >= first_day),
    'activeSubscriptions', (
      select count(*) from public.subscriptions
      where state in ('active', 'grace_period', 'canceled') and expires_at > now()
    ),
    'churnRate', case when subscribed > 0 then round(ended::numeric / subscribed, 4) else 0 end,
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
