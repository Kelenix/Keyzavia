-- Demonstration data of INTAKE §22 (requires DEMO_DATA=true).
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(17);

select is((select count(*)::int from themes where is_demo and access_type = 'free'), 30, '30 free themes');
select is((select count(*)::int from themes where is_demo and access_type = 'premium'), 10, '10 premium themes');
select is((select count(*)::int from categories where is_demo), 14, '14 categories');
select is((select count(*)::int from fonts where is_demo), 5, '5 fonts');
select is((select count(*)::int from sticker_packs where is_demo), 2, '2 sticker packs');
select is((select count(*)::int from stickers where is_demo), 60, '60 stickers');
select is((select count(*)::int from products where is_demo and store_product_id like 'kz\_pack\_%'), 3, '3 commercial theme packs');
select is((select count(*)::int from products where is_demo and type = 'subscription'), 1, '1 monthly subscription');
select is((select count(*)::int from products where is_demo and kind = 'remove_ads'), 1, '1 product to remove ads');
select is((select count(*)::int from administrators where is_demo), 2, '2 test administrators');
select is(
  (select count(*)::int from profiles p where p.is_demo and not exists (select 1 from administrators a where a.user_id = p.id)),
  50, '50 fake users'
);
select is(
  (select count(*)::int from purchases where is_demo)
    + (select count(*)::int from subscription_events where is_demo and order_id is not null),
  100, '100 simulated transactions'
);
select is_empty(
  $$ select 1 from purchases where is_demo and environment <> 'mock'
     union all select 1 from subscriptions where is_demo and environment <> 'mock' $$,
  'every simulated transaction is marked mock'
);
select is_empty($$ select 1 from auth.users where email is not null and email not like '%@keyzavia.test' $$,
  'demo e-mail addresses use the reserved .test domain');
select is(
  (select count(*)::int from theme_assets a join themes t on t.id = a.theme_id where t.is_demo and a.kind = 'preview'), 40,
  'every demo theme has a preview'
);
select isnt_empty($$ select 1 from entitlements where is_demo and scope = 'plus' and ends_at > now() $$,
  'some demo users have an active Keyzavia Plus subscription');
select is(
  (select value from app_settings where key = 'default_theme') #>> '{slug}',
  'pure-white', 'the default theme setting points to an existing theme'
);

select * from finish();
rollback;
