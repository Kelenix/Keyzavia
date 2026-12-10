-- Optional account, synchronized settings, consented statistics and data erasure (Inc-11).
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(30);

create temporary table ids on commit drop as select
  gen_random_uuid() as adult, gen_random_uuid() as minor, gen_random_uuid() as other,
  gen_random_uuid() as stale, gen_random_uuid() as recent, gen_random_uuid() as member,
  gen_random_uuid() as phone, gen_random_uuid() as minor_phone, gen_random_uuid() as other_phone,
  (select id from themes where status = 'published' order by slug limit 1) as theme,
  md5('keyzavia-demo:user:1')::uuid as admin;
grant select on ids to anon, authenticated, service_role;

insert into auth.users (id, aud, role, is_anonymous, email, created_at, last_sign_in_at)
select u.id, 'authenticated', 'authenticated', u.email is null, u.email, u.at, u.at
from ids, lateral (values
  (adult, null, now()), (minor, null, now()), (other, null, now()),
  (stale, null, now() - interval '14 months'), (recent, null, now() - interval '14 months'),
  (member, 'member@keyzavia.test', now() - interval '14 months')
) as u (id, email, at);
update profiles set age_range = 'adult' where id = (select adult from ids);
update profiles set age_range = 'under_18' where id = (select minor from ids);
-- The "recent" anonymous user's phone was used last week; the stale one not for 14 months.
insert into devices (user_id, installation_id, first_seen_at, last_seen_at)
select recent, gen_random_uuid(), now() - interval '14 months', now() - interval '7 days' from ids
union all
select stale, gen_random_uuid(), now() - interval '14 months', now() - interval '14 months' from ids;
create temporary table counts on commit drop as
  select apply_count from themes where id = (select theme from ids);

create function pg_temp.login(who uuid, aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', who, 'role', 'authenticated', 'aal', aal)::text, true);
$$;
create function pg_temp.events(n int, name text default 'theme_viewed', props jsonb default null,
  at timestamptz default now()) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('name', name, 'properties',
    coalesce(props, jsonb_build_object('theme_id', (select theme from ids))), 'occurredAt', at))
  from generate_series(1, n);
$$;

-- Activity of an installation ------------------------------------------------------------------
select pg_temp.login((select adult from ids));
set local role authenticated;
select lives_ok($$ select record_activity((select phone from ids), '1.0.0', '15', 'fr', false) $$,
  'the app records its installation');
select record_activity((select phone from ids), '1.0.1', '15', 'fr', true);
select record_activity((select phone from ids), '1.0.1', '15', 'fr', false);
select results_eq(
  $$ select count(*)::int, bool_and(keyboard_enabled_at is not null), min(app_version) from devices $$,
  $$ values (1, true, '1.0.1') $$,
  'one row per installation, keyboard activation kept once seen'
);
reset role;

set local role anon;
select throws_ok($$ select record_activity(gen_random_uuid(), '1', '1', 'fr', false) $$, '42501', null,
  'visitors without a session cannot record activity');
reset role;

-- Usage statistics ------------------------------------------------------------------------------
select pg_temp.login((select adult from ids));
set local role authenticated;
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(1)) $$,
  '42501', 'consent_required', 'no statistics without consent');
insert into consents (purpose, granted, policy_version) values ('analytics', true, '2026-12-10');
select is(record_events((select phone from ids), '1.0.1', pg_temp.events(2)), 2,
  'an adult who said yes sends their events');
select throws_ok($$ select record_events((select other_phone from ids), '1.0.1', pg_temp.events(1)) $$,
  '42501', 'unknown_installation', 'only for one of their own installations');
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(1, 'key_pressed', '{}')) $$,
  '23503', null, 'only events of the whitelist');
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(1, 'theme_viewed', '{"text": "hello"}')) $$,
  '23514', null, 'only the properties of that event');
select throws_ok($$ select record_events((select phone from ids), '1.0.1',
    pg_temp.events(1, 'theme_applied', jsonb_build_object('theme_id', (select theme from ids), 'source', repeat('a', 65)))) $$,
  '23514', null, 'no long text in a property');
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(51)) $$,
  '22023', 'invalid_batch', 'at most 50 events at once');
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(1, at => now() - interval '10 days')) $$,
  '22023', 'invalid_event', 'no event older than three days');
select throws_ok($$ select record_events((select phone from ids), '1.0.1', '[{"name": "app_opened"}]') $$,
  '22023', 'invalid_event', 'every event has its time');
select throws_ok(
  $$ select record_events((select phone from ids), '1.0.1', jsonb_build_array(jsonb_build_object('name', 'app_opened', 'occurredAt', now(), 'text', 'hi'))) $$,
  '22023', 'invalid_event', 'no other field in an event');
select record_events((select phone from ids), '1.0.1',
  pg_temp.events(3, 'theme_applied', jsonb_build_object('theme_id', (select theme from ids), 'source', 'catalog')));
reset role;
select is((select apply_count from themes where id = (select theme from ids)), (select apply_count + 3 from counts),
  'each application counts in the theme''s popularity');

insert into analytics_events (installation_id, name, occurred_at)
select phone, 'app_opened', now() from ids, generate_series(1, 990);
select pg_temp.login((select adult from ids));
set local role authenticated;
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(6)) $$,
  '54000', 'too_many_events', 'at most 1000 events a day per installation');
reset role;

select pg_temp.login((select minor from ids));
set local role authenticated;
select record_activity((select minor_phone from ids), '1.0.1', '15', 'it', true);
insert into consents (purpose, granted, policy_version) values ('analytics', true, '2026-12-10');
select throws_ok($$ select record_events((select minor_phone from ids), '1.0.1', pg_temp.events(1)) $$,
  '42501', 'consent_required', 'never statistics from a minor, even with a yes');
reset role;

insert into consents (user_id, purpose, granted, policy_version, created_at)
select adult, 'analytics', false, '2026-12-10', now() + interval '1 second' from ids;
select pg_temp.login((select adult from ids));
set local role authenticated;
select throws_ok($$ select record_events((select phone from ids), '1.0.1', pg_temp.events(1)) $$,
  '42501', 'consent_required', 'a withdrawn consent stops the statistics');

-- Synchronized keyboard settings ----------------------------------------------------------------
select lives_ok($$ update user_preferences set settings = '{"languages": ["fr", "en"], "heightScale": 1.1,
    "sound": {"enabled": true, "volume": 0.4, "id": "soft-click"}, "keyFont": "nunito",
    "vibration": {"enabled": true, "intensity": 0.6}, "suggestions": true, "autocorrect": false,
    "autoCapitalize": true, "doubleSpacePeriod": true, "learning": false}' $$,
  'the keyboard settings written by the app are kept with the account');
select throws_ok($$ update user_preferences set settings = '{"note": "hello"}' $$, '23514', null,
  'no other field in the settings');
select throws_ok($$ update user_preferences set settings = '{"keyFont": "Hello world"}' $$, '23514', null,
  'no free text in a name');
select throws_ok($$ update user_preferences set settings = '{"languages": ["de"]}' $$, '23514', null,
  'only supported languages');
select throws_ok($$ update user_preferences set settings = '{"suggestions": "yes"}' $$, '23514', null,
  'switches are true or false');

-- Erasure ---------------------------------------------------------------------------------------
select throws_ok($$ select account_delete_data((select adult from ids)) $$, '42501', null,
  'users cannot call the erasure directly');
reset role;
insert into devices (user_id, installation_id) select other, other_phone from ids;
insert into analytics_events (installation_id, name, occurred_at) select other_phone, 'app_opened', now() from ids;
set local role service_role;
select account_delete_data((select adult from ids));
reset role;
select is((select count(*)::int from analytics_events where installation_id = (select phone from ids)), 0,
  'erasure deletes the statistics of the user''s installations');
select is((select count(*)::int from analytics_events where installation_id = (select other_phone from ids)), 1,
  'and only theirs');
delete from auth.users where id = (select adult from ids);
select is(
  (select count(*)::int from devices where user_id = (select adult from ids))
    + (select count(*)::int from consents where user_id = (select adult from ids))
    + (select count(*)::int from user_preferences where user_id = (select adult from ids))
    + (select count(*)::int from profiles where id = (select adult from ids)),
  0,
  'deleting the user removes their installations, choices and settings'
);

-- Anonymous users left without use --------------------------------------------------------------
select ok(private.purge_inactive_anonymous_users() >= 1, 'the purge deletes unused anonymous users');
select results_eq(
  $$ select (select count(*)::int from auth.users where id = (select stale from ids)),
            (select count(*)::int from auth.users where id = (select recent from ids)),
            (select count(*)::int from auth.users where id = (select member from ids)) $$,
  $$ values (0, 1, 1) $$,
  'not those seen within 13 months, nor accounts with an e-mail'
);

-- Dashboard (§23) -------------------------------------------------------------------------------
select pg_temp.login((select admin from ids), 'aal2');
set local role authenticated;
select ok(
  admin_dashboard(30) ?& array['activationRate', 'retention', 'themesViewed', 'themesApplied', 'churnRate', 'statisticsInstallations'],
  'the dashboard has the indicators of §23'
);
select is((select array_agg(k order by k) from jsonb_object_keys(admin_dashboard(30) -> 'retention') as k),
  array['d1', 'd30', 'd7'], 'retention after 1, 7 and 30 days');
reset role;

select * from finish();
rollback;
