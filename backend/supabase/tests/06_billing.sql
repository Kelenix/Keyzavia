-- Purchases and ad rewards (Inc-9): rights are granted once, only by the service role, within
-- the daily limit of rewards.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(17);

create temporary table ids on commit drop as select
  md5('keyzavia-demo:user:6')::uuid as user_a,
  md5('keyzavia-demo:user:7')::uuid as user_b;

create function pg_temp.buy(who uuid, product text, token text) returns uuid language sql as $$
  select public.billing_record_purchase(who, product, encode(sha256(token::bytea), 'hex'),
    'GPA.TEST-' || token, now(), 'mock', null, null, 'mock');
$$;
create function pg_temp.reward(who uuid, txn text, theme text) returns text language sql as $$
  select outcome from public.billing_record_reward(who, txn, theme, 'mock');
$$;
create function pg_temp.rights(who uuid, purchase uuid) returns bigint language sql as $$
  select count(*) from public.entitlements where user_id = who and purchase_id = purchase;
$$;

-- Only the service role grants rights ------------------------------------------------------------
select ok(
  not has_function_privilege('authenticated', 'public.billing_record_purchase(uuid, text, text, text, timestamptz, public.billing_environment, bigint, text, text)', 'execute')
  and not has_function_privilege('anon', 'public.billing_record_purchase(uuid, text, text, text, timestamptz, public.billing_environment, bigint, text, text)', 'execute'),
  'users cannot record a purchase themselves'
);
select ok(
  not has_function_privilege('authenticated', 'public.billing_record_reward(uuid, text, text, public.billing_environment)', 'execute')
  and has_function_privilege('service_role', 'public.billing_record_reward(uuid, text, text, public.billing_environment)', 'execute'),
  'users cannot grant themselves a reward; the service role can'
);

-- Purchases ----------------------------------------------------------------------------------------
create temporary table bought on commit drop as
  select pg_temp.buy((select user_a from ids), 'kz_pack_luxe', 'token-pack') as pack;
select is(
  pg_temp.rights((select user_a from ids), (select pack from bought)),
  (select count(*) from public.product_items i join public.products p on p.id = i.product_id
   where p.store_product_id = 'kz_pack_luxe'),
  'a pack grants one right per item'
);
select is(
  pg_temp.buy((select user_a from ids), 'kz_pack_luxe', 'token-pack'),
  (select pack from bought),
  'the same purchase token is recorded once'
);
select is(
  pg_temp.rights((select user_a from ids), (select pack from bought)),
  (select count(*) from public.product_items i join public.products p on p.id = i.product_id
   where p.store_product_id = 'kz_pack_luxe'),
  'checking a purchase again grants nothing more'
);
select is(
  (select price_micros from public.purchases where id = (select pack from bought)),
  (select reference_price_micros from public.products where store_product_id = 'kz_pack_luxe'),
  'without a store price, the reference price is kept'
);
select throws_ok(
  $$ select pg_temp.buy((select user_a from ids), 'kz_remove_ads', 'token-pack') $$,
  'P0001', 'product_mismatch',
  'a purchase token cannot be reused for another product'
);
select throws_ok(
  $$ select pg_temp.buy((select user_a from ids), 'kz_plus', 'token-plus') $$,
  'P0002', 'unknown_product',
  'subscriptions are not recorded as one-time purchases'
);

create temporary table no_ads on commit drop as
  select pg_temp.buy((select user_a from ids), 'kz_remove_ads', 'token-ads') as purchase;
select results_eq(
  $$ select scope::text from public.entitlements where purchase_id = (select purchase from no_ads) $$,
  array['remove_ads'],
  'removing ads grants that alone, no premium content (§12.3)'
);

select pg_temp.buy((select user_b from ids), 'kz_pack_luxe', 'token-pack');
select ok(
  (select user_id from public.purchases where id = (select pack from bought)) = (select user_b from ids)
  and pg_temp.rights((select user_a from ids), (select pack from bought)) = 0
  and pg_temp.rights((select user_b from ids), (select pack from bought)) > 0,
  'a purchase restored on another installation moves there with its rights'
);

update public.purchases set state = 'refunded', refunded_at = now() where id = (select purchase from no_ads);
select throws_ok(
  $$ select pg_temp.buy((select user_a from ids), 'kz_remove_ads', 'token-ads') $$,
  'P0001', 'purchase_revoked',
  'a refunded purchase cannot be restored'
);

-- Rewarded videos ----------------------------------------------------------------------------------
delete from public.ad_rewards where user_id = (select user_a from ids);
select is(pg_temp.reward((select user_a from ids), 'txn-1', 'black-marble'), 'granted', 'a verified video unlocks an eligible theme');
select ok(
  (select ends_at - starts_at from public.entitlements e join public.ad_rewards r on r.id = e.ad_reward_id
   where r.transaction_id = 'txn-1') = interval '24 hours',
  'for 24 hours'
);
select is(pg_temp.reward((select user_a from ids), 'txn-1', 'black-marble'), 'duplicate', 'the same AdMob transaction counts once');
select is(
  (select pg_temp.reward((select user_a from ids), 'txn-free', slug) from public.themes
   where access_type = 'free' and status = 'published' limit 1),
  'not_eligible',
  'a free or ineligible theme is not unlocked by a video'
);
select is(
  array[
    pg_temp.reward((select user_a from ids), 'txn-2', 'cyber-arena'),
    pg_temp.reward((select user_a from ids), 'txn-3', 'kente-royal'),
    pg_temp.reward((select user_a from ids), 'txn-4', 'neon-pulse')
  ],
  array['granted', 'granted', 'limit_reached'],
  'at most three videos per 24 hours (H7)'
);
select is(pg_temp.reward(gen_random_uuid(), 'txn-5', 'black-marble'), 'unknown_user', 'a reward for an unknown user grants nothing');

select * from finish();
rollback;
