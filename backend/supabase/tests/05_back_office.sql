-- Back-office: sign-in lockout, publication checks and administrators' statistics (Inc-8).
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(18);

create temporary table ids on commit drop as select
  md5('keyzavia-demo:user:1')::uuid as admin,
  md5('keyzavia-demo:user:6')::uuid as user_a,
  md5('keyzavia-demo:user:7')::uuid as user_b;
grant select on ids to anon, authenticated;

create function pg_temp.login(who uuid, aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', who, 'role', 'authenticated', 'aal', aal)::text, true);
$$;
create function pg_temp.attempt(who uuid, step text, valid boolean) returns text language sql as $$
  select (case step
    when 'password' then private.password_attempt_hook(jsonb_build_object('user_id', who, 'valid', valid))
    else private.totp_attempt_hook(jsonb_build_object('user_id', who, 'factor_id', gen_random_uuid(), 'valid', valid))
  end) ->> 'decision';
$$;

-- Sign-in lockout ------------------------------------------------------------------------------
select is(
  (select array_agg(pg_temp.attempt((select user_a from ids), 'password', false)) from generate_series(1, 5)),
  array['continue', 'continue', 'continue', 'continue', 'continue'],
  'the first five wrong passwords are only refused by the auth service'
);
select is(pg_temp.attempt((select user_a from ids), 'password', true), 'reject',
  'after five failures even the right password is refused');
select is(pg_temp.attempt((select user_b from ids), 'password', true), 'continue',
  'the lockout only concerns the attacked account');
select is(pg_temp.attempt((select user_a from ids), 'totp', true), 'continue',
  'password and code failures are counted apart');
select is(
  (select array_agg(pg_temp.attempt((select user_b from ids), 'totp', v))
   from unnest(array[false, false, false, false, true, false, false, false, false]) as v),
  array['continue', 'continue', 'continue', 'continue', 'continue', 'continue', 'continue', 'continue', 'continue'],
  'a right code clears the earlier failures'
);
update private.sign_in_failures set failed_at = now() - interval '16 minutes'
where user_id = (select user_a from ids);
select is(pg_temp.attempt((select user_a from ids), 'password', true), 'continue',
  'the lockout ends after 15 minutes');

set local role authenticated;
select throws_ok($$ select private.password_attempt_hook('{}') $$, '42501', null,
  'users cannot call the sign-in hooks');
reset role;

-- Publication checks ---------------------------------------------------------------------------
insert into themes (slug, name, description, category_id, config, status)
select 'no-pictures', '{"en": "No pictures"}', '{"en": "No pictures"}', category_id, config, 'draft'
from themes where slug = 'pure-white';

select pg_temp.login((select admin from ids), 'aal2');
set local role authenticated;
select throws_ok($$ update themes set status = 'published', published_at = now() where slug = 'no-pictures' $$,
  '23514', null, 'a theme without pictures cannot be published');
select throws_ok(
  $$ update themes set status = 'scheduled', published_at = now() + interval '1 day' where slug = 'no-pictures' $$,
  '23514', null, 'nor scheduled');
select lives_ok($$ update themes set status = 'published' where slug = 'pure-white' $$,
  'a theme with its pictures can be published');
select throws_ok($$ update themes set slug = 'renamed' where slug = 'pure-white' $$,
  '23514', null, 'the slug of a published theme never changes');
select lives_ok($$ update themes set slug = 'still-a-draft' where slug = 'no-pictures' $$,
  'the slug of a draft can change');
select throws_ok(
  $$ insert into fonts (slug, family, license, is_bundled, status, published_at)
     values ('no-preview', 'No preview', 'OFL', true, 'published', now()) $$,
  '23514', null, 'a font without preview cannot be published');
reset role;

-- Statistics -----------------------------------------------------------------------------------
select pg_temp.login((select admin from ids), 'aal1');
set local role authenticated;
select throws_ok($$ select admin_dashboard(30) $$, '42501', null,
  'the dashboard needs the second factor');
reset role;

set local role anon;
select throws_ok($$ select admin_dashboard(30) $$, '42501', null, 'visitors cannot read the dashboard');
reset role;

select pg_temp.login((select admin from ids), 'aal2');
set local role authenticated;
select is(jsonb_array_length(admin_dashboard(30) -> 'daily'), 30, 'the dashboard has one point per day');
select ok((admin_dashboard(90) ->> 'purchases')::int > 0, 'the dashboard counts the demo purchases');
select ok(
  (admin_theme_stats((select id from themes where slug = 'pure-white')) ?& array['downloads', 'favorites', 'daily']),
  'a theme has its statistics'
);
reset role;

select * from finish();
rollback;
