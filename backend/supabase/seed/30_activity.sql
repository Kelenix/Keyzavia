-- Demo activity (INTAKE §22): 100 simulated transactions (60 one-time purchases and 40 Keyzavia
-- Plus subscription orders), rewarded videos, rights, downloads and statistics. Everything is
-- marked is_demo and environment = 'mock'; no real payment is involved. The demo activity is
-- rebuilt on every run, relative to the current date, so dashboards always show recent data.

delete from public.entitlements where is_demo;
delete from public.subscription_events where is_demo;
delete from public.subscriptions where is_demo;
delete from public.purchases where is_demo;
delete from public.ad_rewards where is_demo;
delete from public.downloads where is_demo;
delete from public.analytics_events where is_demo;

-- Fake users are demo users 3 to 52 (see 20_users.sql).
create function pg_temp.demo_user(n bigint) returns uuid language sql immutable
  as $$ select md5('keyzavia-demo:user:' || (3 + n % 50))::uuid $$;
create function pg_temp.demo_installation(n bigint) returns uuid language sql immutable
  as $$ select md5('keyzavia-demo:installation:' || (3 + n % 50))::uuid $$;

-- One-time purchases ----------------------------------------------------------------------------
with products as (
  select id, reference_price_micros, row_number() over (order by store_product_id) as rn, count(*) over () as total
  from public.products
  where type = 'one_time' and is_demo and is_active
)
insert into public.purchases (id, user_id, product_id, purchase_token_hash, order_id, state, acknowledged,
  price_micros, currency, price_source, purchased_at, refunded_at, environment, is_demo)
select md5('keyzavia-demo:purchase:' || k)::uuid, pg_temp.demo_user(k * 7), p.id,
  encode(extensions.digest('keyzavia-demo-purchase-' || k, 'sha256'), 'hex'),
  format('GPA.DEMO-%s', lpad(k::text, 4, '0')),
  case when k % 20 = 0 then 'refunded' else 'purchased' end::public.purchase_state,
  true, p.reference_price_micros, 'USD', 'mock',
  now() - k * interval '23 hours' - (k * 37 % 60) * interval '1 minute',
  case when k % 20 = 0 then now() - k * interval '23 hours' + interval '2 days' end,
  'mock', true
from generate_series(1, 60) as k
join products p on p.rn = 1 + (k * 5) % p.total;

insert into public.entitlements (user_id, scope, source, purchase_id, starts_at, is_demo)
select pu.user_id, 'remove_ads', 'purchase', pu.id, pu.purchased_at, true
from public.purchases pu
join public.products p on p.id = pu.product_id
where pu.is_demo and pu.state = 'purchased' and p.kind = 'remove_ads';

insert into public.entitlements (user_id, scope, theme_id, sticker_pack_id, font_id, sound_id, source,
  purchase_id, starts_at, is_demo)
select pu.user_id, 'content', pi.theme_id, pi.sticker_pack_id, pi.font_id, pi.sound_id, 'purchase', pu.id,
  pu.purchased_at, true
from public.purchases pu
join public.product_items pi on pi.product_id = pu.product_id
where pu.is_demo and pu.state = 'purchased';

-- Keyzavia Plus: 16 subscribers, 1 to 4 monthly orders each (40 orders) ---------------------------
create temporary table demo_subscriptions on commit drop as
select i, months, state, started_at, started_at + months * interval '1 month' as expires_at,
  case state
    when 'expired' then started_at + months * interval '1 month' - interval '5 days'
    when 'canceled' then now() - i * interval '1 hour'
  end as canceled_at
from (
  select i, 1 + i % 4 as months,
    case when i % 5 = 0 then 'expired' when i % 7 = 0 then 'canceled' else 'active' end as state,
    now() - (i % 4) * interval '1 month' - i * interval '1 day'
      - case when i % 5 = 0 then interval '2 months' else interval '0' end as started_at
  from generate_series(1, 16) as i
) s;

insert into public.subscriptions (id, user_id, product_id, purchase_token_hash, latest_order_id, state,
  auto_renewing, started_at, expires_at, canceled_at, last_event, last_event_at, environment, is_demo)
select md5('keyzavia-demo:subscription:' || s.i)::uuid, pg_temp.demo_user(s.i * 3), p.id,
  encode(extensions.digest('keyzavia-demo-subscription-' || s.i, 'sha256'), 'hex'),
  format('GPA.DEMO-S%s', lpad(s.i::text, 3, '0')) || case when s.months > 1 then '..' || (s.months - 2) else '' end,
  s.state::public.subscription_state, s.state = 'active', s.started_at, s.expires_at,
  s.canceled_at,
  case s.state when 'active' then case when s.months > 1 then 'renewed' else 'purchased' end else s.state end,
  case s.state when 'expired' then s.expires_at when 'canceled' then s.canceled_at
       else s.started_at + (s.months - 1) * interval '1 month' end,
  'mock', true
from demo_subscriptions s
join public.products p on p.store_product_id = 'kz_plus';

insert into public.subscription_events (subscription_id, event_type, order_id, price_micros, currency,
  price_source, occurred_at, environment, is_demo)
select md5('keyzavia-demo:subscription:' || s.i)::uuid,
  case when j = 0 then 'purchased' else 'renewed' end,
  format('GPA.DEMO-S%s', lpad(s.i::text, 3, '0')) || case when j > 0 then '..' || (j - 1) else '' end,
  p.reference_price_micros, 'USD', 'mock', s.started_at + j * interval '1 month', 'mock'::public.billing_environment, true
from demo_subscriptions s
cross join lateral generate_series(0, s.months - 1) as j
join public.products p on p.store_product_id = 'kz_plus'
union all
select md5('keyzavia-demo:subscription:' || s.i)::uuid, e.event_type, null, null, null, null, e.occurred_at, 'mock'::public.billing_environment, true
from demo_subscriptions s
cross join lateral (values ('canceled', s.canceled_at), ('expired', s.expires_at)) as e(event_type, occurred_at)
where s.state <> 'active' and e.occurred_at <= now();

insert into public.entitlements (user_id, scope, source, subscription_id, starts_at, ends_at, is_demo)
select su.user_id, 'plus', 'subscription', su.id, su.started_at, su.expires_at, true
from public.subscriptions su
where su.is_demo;

-- Rewarded videos: 24 temporary unlocks of eligible premium themes (24 h, §13) ------------------
with eligible as (
  select id, row_number() over (order by slug) as rn, count(*) over () as total
  from public.themes
  where reward_eligible and is_demo
)
insert into public.ad_rewards (id, user_id, transaction_id, theme_id, verified_at, expires_at, environment, is_demo)
select md5('keyzavia-demo:reward:' || r)::uuid, pg_temp.demo_user(r * 11), 'demo-ssv-' || r, t.id,
  now() - r * interval '29 hours', now() - r * interval '29 hours' + interval '24 hours', 'mock', true
from generate_series(1, 24) as r
join eligible t on t.rn = 1 + r % t.total;

insert into public.entitlements (user_id, scope, theme_id, source, ad_reward_id, starts_at, ends_at, is_demo)
select user_id, 'content', theme_id, 'reward', id, verified_at, expires_at, true
from public.ad_rewards
where is_demo;

-- Downloads over the last 60 days, skewed towards a few popular themes --------------------------
with ranked as (
  select id, row_number() over (order by md5('popularity:' || slug)) - 1 as rank
  from public.themes
  where is_demo
)
insert into public.downloads (user_id, theme_id, version, is_demo, created_at)
select pg_temp.demo_user(d * 13), t.id, 1, true, now() - d * interval '144 minutes'
from generate_series(1, 600) as d
join ranked t on t.rank = floor(40 * power(((d * 7919) % 1000) / 1000.0, 2));

insert into public.downloads (user_id, sticker_pack_id, font_id, sound_id, is_demo, created_at)
select pg_temp.demo_user(d * 17),
  case when d % 3 = 0 then (select id from public.sticker_packs where is_demo order by slug limit 1 offset d % 2) end,
  case when d % 3 = 1 then (select id from public.fonts where is_demo and not is_bundled order by slug limit 1 offset d % 4) end,
  case when d % 3 = 2 then (select id from public.sounds where is_demo order by slug limit 1 offset d % 7) end,
  true, now() - d * interval '9 hours'
from generate_series(1, 90) as d;

-- Pseudonymous statistics (whitelisted events, no text) -----------------------------------------
insert into public.analytics_events (installation_id, name, properties, app_version, occurred_at, is_demo)
select pg_temp.demo_installation(n), 'app_opened', '{}', '1.0.0', now() - day * interval '1 day' - n * interval '7 minutes', true
from generate_series(0, 49) as n
cross join generate_series(0, 29) as day
where (n + day) % 3 = 0
union all
select pg_temp.demo_installation(n), 'onboarding_step_completed', jsonb_build_object('step', step), '1.0.0',
  now() - interval '30 days' - n * interval '13 hours' + step * interval '40 seconds', true
from generate_series(0, 49) as n
cross join generate_series(1, 7) as step
where step <= 4 + n % 4
union all
select pg_temp.demo_installation(n), 'keyboard_enabled', '{}', '1.0.0', now() - interval '30 days' - n * interval '13 hours', true
from generate_series(0, 49) as n
where (n + 3) % 5 <> 0
union all
select pg_temp.demo_installation(d * 13), 'theme_applied',
  jsonb_build_object('theme_id', theme_id, 'source', (array['catalog', 'home', 'search'])[1 + d % 3]), '1.0.0',
  created_at + interval '20 seconds', true
from (select theme_id, created_at, row_number() over (order by created_at) as d from public.downloads where is_demo and theme_id is not null) dl
union all
-- Each downloaded theme was looked at twice before.
select pg_temp.demo_installation(d * 13), 'theme_viewed', jsonb_build_object('theme_id', theme_id), '1.0.0',
  created_at - v * interval '3 minutes', true
from (select theme_id, created_at, row_number() over (order by created_at) as d from public.downloads where is_demo and theme_id is not null) dl
cross join generate_series(1, 2) as v
union all
select pg_temp.demo_installation(k * 7), 'paywall_viewed', jsonb_build_object('source', (array['theme', 'studio', 'settings'])[1 + k % 3]),
  '1.0.0', now() - k * interval '17 hours', true
from generate_series(1, 85) as k
union all
select pg_temp.demo_installation(r * 11), 'reward_ad_completed', jsonb_build_object('theme_id', theme_id), '1.0.0', verified_at, true
from (select theme_id, verified_at, row_number() over (order by verified_at desc) as r from public.ad_rewards where is_demo) ar;

-- Popularity counters (downloads are counted by trigger; applications come from statistics).
update public.themes t set apply_count = coalesce(a.total, 0)
from (
  select (properties ->> 'theme_id')::uuid as theme_id, count(*) as total
  from public.analytics_events
  where name = 'theme_applied'
  group by 1
) a
where a.theme_id = t.id and t.is_demo;
