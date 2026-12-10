-- Keyzavia Plus subscriptions and voided purchases (Inc-10, ADR-048, ADR-049): the `plus` right
-- follows the state Google Play gives, a revocation is final, and only the service role records.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(20);

create temporary table ids on commit drop as select
  md5('keyzavia-demo:user:8')::uuid as user_a,
  md5('keyzavia-demo:user:9')::uuid as user_b;

create function pg_temp.record(
  who uuid, token text, state public.subscription_state, expires timestamptz,
  linked text default null, event text default null, auto_renewing boolean default true
) returns uuid language sql as $$
  select public.billing_record_subscription(who, 'kz_plus', encode(sha256(token::bytea), 'hex'),
    case when linked is null then null else encode(sha256(linked::bytea), 'hex') end,
    'GPA.TEST-' || token, state, auto_renewing, now() - interval '1 day', expires, event, null, 'mock');
$$;
create function pg_temp.plus(sub uuid) returns public.entitlements language sql as $$
  select * from public.entitlements where subscription_id = sub;
$$;
create function pg_temp.has_plus(sub uuid) returns boolean language sql as $$
  select exists (
    select 1 from public.entitlements e where e.subscription_id = sub and private.is_active_entitlement(e)
  );
$$;

-- Only the service role records -------------------------------------------------------------------
select ok(
  not has_function_privilege('authenticated', 'public.billing_record_subscription(uuid, text, text, text, text, public.subscription_state, boolean, timestamptz, timestamptz, text, text, public.billing_environment)', 'execute')
  and has_function_privilege('service_role', 'public.billing_record_subscription(uuid, text, text, text, text, public.subscription_state, boolean, timestamptz, timestamptz, text, text, public.billing_environment)', 'execute'),
  'users cannot record a subscription themselves; the service role can'
);
select ok(
  not has_function_privilege('authenticated', 'public.billing_record_voided(text, text)', 'execute')
  and not has_function_privilege('anon', 'public.billing_record_voided(text, text)', 'execute'),
  'users cannot void a purchase'
);

-- Purchase, once ----------------------------------------------------------------------------------
create temporary table subs on commit drop as
  select pg_temp.record((select user_a from ids), 'sub-1', 'active', now() + interval '30 days') as first;
select is((select state from public.subscriptions where id = (select first from subs)), 'active'::public.subscription_state, 'a checked subscription is recorded');
select ok(pg_temp.has_plus((select first from subs)), 'it grants Keyzavia Plus');
select is((pg_temp.plus((select first from subs))).ends_at, (select expires_at from public.subscriptions where id = (select first from subs)), 'until the end of the paid month');
select results_eq(
  $$ select event_type, order_id, price_micros from public.subscription_events where subscription_id = (select first from subs) $$,
  $$ values ('purchased'::text, 'GPA.TEST-sub-1'::text, (select reference_price_micros from public.products where store_product_id = 'kz_plus')) $$,
  'its purchase is recorded with its order and the reference price'
);
select is(pg_temp.record((select user_a from ids), 'sub-1', 'active', now() + interval '30 days'), (select first from subs), 'the same token is recorded once');
select is((select count(*) from public.subscription_events where subscription_id = (select first from subs)), 1::bigint, 'checking it again records nothing more');

-- Notifications: owner known, or none ------------------------------------------------------------
select is(pg_temp.record(null, 'sub-unknown', 'active', now() + interval '30 days'), null, 'a notification about an unknown token records nothing');
create temporary table resubscribed on commit drop as
  select pg_temp.record(null, 'sub-1-again', 'active', now() + interval '30 days', 'sub-1') as id;
select is(
  (select user_id from public.subscriptions where id = (select id from resubscribed)),
  (select user_a from ids),
  'a resubscription stays with the user of the token it replaces'
);

-- Grace, hold, recovery ----------------------------------------------------------------------------
select pg_temp.record(null, 'sub-1', 'grace_period', now() + interval '3 days', event => 'grace_period');
select ok(pg_temp.has_plus((select first from subs)), 'the grace period keeps Keyzavia Plus');
select pg_temp.record(null, 'sub-1', 'on_hold', now() - interval '1 minute', event => 'on_hold');
select ok(not pg_temp.has_plus((select first from subs)), 'on hold, Keyzavia Plus stops');
select pg_temp.record(null, 'sub-1', 'active', now() + interval '30 days', event => 'recovered');
select ok(pg_temp.has_plus((select first from subs)), 'recovered, it comes back');

-- Cancellation ------------------------------------------------------------------------------------
select pg_temp.record(null, 'sub-1', 'canceled', now() + interval '10 days', event => 'canceled', auto_renewing => false);
select ok(
  pg_temp.has_plus((select first from subs))
  and (select canceled_at is not null from public.subscriptions where id = (select first from subs)),
  'cancelled: kept until the end of the paid month, cancellation date noted'
);

-- Revocation is final ------------------------------------------------------------------------------
select pg_temp.record(null, 'sub-1', 'revoked', now() + interval '10 days', event => 'revoked');
select ok((pg_temp.plus((select first from subs))).revoked_at is not null, 'a revocation revokes the right');
select pg_temp.record((select user_a from ids), 'sub-1', 'expired', now() - interval '1 minute');
select is((select state from public.subscriptions where id = (select first from subs)), 'revoked'::public.subscription_state, 'a revoked subscription stays revoked');

-- Pending payment ----------------------------------------------------------------------------------
create temporary table pending on commit drop as
  select pg_temp.record((select user_b from ids), 'sub-2', 'pending', now()) as id;
select is((select count(*) from public.entitlements where subscription_id = (select id from pending)), 0::bigint, 'a pending payment grants nothing');
select pg_temp.record(null, 'sub-2', 'active', now() + interval '30 days', event => 'purchased');
select ok(pg_temp.has_plus((select id from pending)), 'once paid, Keyzavia Plus is granted without the app');

-- Voided purchases ---------------------------------------------------------------------------------
create temporary table bought on commit drop as select public.billing_record_purchase(
  (select user_b from ids), 'kz_remove_ads', encode(sha256('one-time'::bytea), 'hex'), 'GPA.TEST-one-time',
  now(), 'mock', null, null, 'mock') as id;
select is(public.billing_record_voided(encode(sha256('one-time'::bytea), 'hex'), 'message-1'), 'purchase', 'a voided one-time purchase is found');
select ok(
  (select state = 'refunded' from public.purchases where id = (select id from bought))
  and not exists (select 1 from public.entitlements where purchase_id = (select id from bought) and revoked_at is null),
  'it is marked refunded and its rights revoked'
);

select * from finish();
rollback;
