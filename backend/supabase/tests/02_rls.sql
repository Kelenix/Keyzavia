-- Access rules (RLS and privileges) for visitors, users and administrators.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(27);

-- Fixtures, created as the superuser: a draft theme and the identities used below.
insert into themes (slug, name, description, category_id, config, status)
select 'secret-draft', '{"en": "Draft"}', '{"en": "Draft"}', category_id, config, 'draft'
from themes where slug = 'pure-white';

create temporary table ids on commit drop as select
  md5('keyzavia-demo:user:1')::uuid as admin,
  md5('keyzavia-demo:user:6')::uuid as user_a,
  md5('keyzavia-demo:user:7')::uuid as user_b;
grant select on ids to anon, authenticated;

create function pg_temp.login(who uuid, aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', who, 'role', 'authenticated', 'aal', aal)::text, true);
$$;

-- Visitor (anon key) -------------------------------------------------------------------------
set local role anon;
select is((select count(*)::int from themes), 40, 'visitors see the 40 published themes');
select is_empty($$ select 1 from themes where slug = 'secret-draft' $$, 'visitors do not see drafts');
select is_empty($$ select 1 from app_settings where not is_public $$, 'visitors only see public settings');
select is_empty($$ select 1 from purchases $$, 'visitors see no purchase');
select is_empty($$ select 1 from profiles $$, 'visitors see no profile');
select throws_ok(
  $$ insert into categories (slug, name) values ('hack', '{"en": "Hack"}') $$,
  '42501', null, 'visitors cannot write the catalog'
);
reset role;

-- User A -------------------------------------------------------------------------------------
select pg_temp.login((select user_a from ids));
set local role authenticated;
select is((select count(*)::int from profiles), 1, 'a user only sees their own profile');
select is_empty($$ select 1 from purchases where user_id <> auth.uid() $$, 'a user only sees their own purchases');
select isnt_empty($$ select 1 from entitlements $$, 'a user sees their own rights');
select is_empty($$ select 1 from entitlements where user_id <> auth.uid() $$, 'a user sees no one else''s rights');
select is_empty($$ select 1 from subscription_events e join subscriptions s on s.id = e.subscription_id where s.user_id <> auth.uid() $$,
  'a user sees no one else''s subscription history');
select throws_ok(
  $$ insert into purchases (user_id, product_id, purchase_token_hash, state, purchased_at, environment)
     select auth.uid(), id, repeat('a', 64), 'purchased', now(), 'mock' from products limit 1 $$,
  '42501', null, 'a user cannot grant themselves a purchase'
);
select throws_ok(
  $$ insert into entitlements (user_id, scope, source, ends_at) values (auth.uid(), 'plus', 'reward', now() + interval '1 day') $$,
  '42501', null, 'a user cannot grant themselves a right'
);
select lives_ok($$ update profiles set display_name = 'Renamed' where id = auth.uid() $$, 'a user can rename themselves');
select throws_ok($$ update profiles set is_demo = false where id = auth.uid() $$, '42501', null,
  'a user cannot change protected profile fields');
select lives_ok(
  $$ insert into favorites (theme_id) select id from themes where slug = 'graphite' $$,
  'a user can add a favorite'
);
select throws_ok(
  $$ insert into favorites (user_id, theme_id) select (select user_b from ids), id from themes where slug = 'graphite' $$,
  '42501', null, 'a user cannot add a favorite for someone else'
);
select throws_ok($$ update consents set granted = true $$, '42501', null, 'consent history cannot be rewritten');
select is_empty($$ select 1 from audit_logs $$, 'users cannot read the audit log');
select is_empty($$ select 1 from analytics_events $$, 'users cannot read statistics');
select throws_ok(
  $$ insert into analytics_events (installation_id, name, occurred_at) values (gen_random_uuid(), 'app_opened', now()) $$,
  '42501', null, 'statistics are only written by the backend'
);
reset role;

-- Administrator without second factor (aal1) --------------------------------------------------
select pg_temp.login((select admin from ids), 'aal1');
set local role authenticated;
select isnt_empty($$ select 1 from themes where slug = 'secret-draft' $$, 'administrators see drafts');
-- A data-modifying WITH must be at the top level of the statement.
with u as (update themes set position = 99 where slug = 'secret-draft' returning 1)
select is(count(*)::int, 0, 'an administrator without second factor cannot edit the catalog') from u;
select is_empty($$ select 1 from purchases $$, 'an administrator without second factor cannot read sales');
reset role;

-- Administrator with second factor (aal2) -----------------------------------------------------
select pg_temp.login((select admin from ids), 'aal2');
set local role authenticated;
with u as (update themes set position = 99 where slug = 'secret-draft' returning 1)
select is(count(*)::int, 1, 'an administrator with second factor can edit the catalog') from u;
select is(
  (select count(*)::int from audit_logs where entity = 'themes' and actor_id = auth.uid() and action = 'update'), 1,
  'the edit is recorded in the audit log'
);
select isnt_empty($$ select 1 from purchases $$, 'an administrator with second factor can read sales');
reset role;

select * from finish();
rollback;
