-- Structure: row-level security everywhere, constraints that protect the data, scheduled jobs.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(13);

select is(
  (select count(*)::int from pg_tables where schemaname = 'public' and not rowsecurity), 0,
  'every public table has row-level security enabled'
);
select is(
  private.keyboard_theme_schema()::jsonb, :'theme_schema'::jsonb,
  'the database theme schema matches shared/theme-schema/keyboard-theme.schema.json'
);
select is(
  (select count(*)::int from cron.job where jobname in
    ('publish-scheduled-content', 'expire-canceled-subscriptions', 'purge-old-statistics')), 3,
  'the three scheduled jobs exist'
);

-- Theme configurations are validated against the JSON Schema (ADR-005).
prepare theme(jsonb) as
  insert into themes (slug, name, description, category_id, config)
  values ('test-theme', '{"en": "Test"}', '{"en": "Test"}', (select id from categories limit 1), $1);
select throws_ok($$ execute theme('{"schemaVersion": 1}') $$, '23514', null, 'an incomplete theme config is rejected');
select throws_ok(
  $$ execute theme('{"schemaVersion": 1, "background": {"type": "color", "color": "red"}, "keys": {"shape": "rounded", "color": "#FFFFFF"}, "text": {"color": "#000000"}}') $$,
  '23514', null, 'a color that is not #RRGGBB is rejected'
);
select lives_ok(
  $$ execute theme('{"schemaVersion": 1, "background": {"type": "color", "color": "#101820"}, "keys": {"shape": "rounded", "color": "#FFFFFF"}, "text": {"color": "#000000"}}') $$,
  'a valid theme config is accepted'
);

select throws_ok(
  $$ insert into categories (slug, name) values ('no-english', '{"fr": "Sans anglais"}') $$,
  '23514', null, 'translated names require an English value'
);

-- Statistics: only whitelisted events and properties, never free text (§19).
select throws_ok(
  $$ insert into analytics_events (installation_id, name, properties, occurred_at)
     values (gen_random_uuid(), 'search_performed', '{"query": "hello"}', now()) $$,
  '23514', null, 'a property outside the whitelist is rejected'
);
select throws_ok(
  $$ insert into analytics_events (installation_id, name, occurred_at) values (gen_random_uuid(), 'keystroke', now()) $$,
  '23503', null, 'an unknown event is rejected'
);
select lives_ok(
  $$ insert into analytics_events (installation_id, name, properties, occurred_at)
     values (gen_random_uuid(), 'search_performed', '{"results": 4}', now()) $$,
  'a whitelisted event is accepted'
);

-- Rights must point to exactly one origin.
select throws_ok(
  $$ insert into entitlements (user_id, scope, source, ends_at)
     values ((select id from auth.users limit 1), 'plus', 'reward', now() + interval '1 day') $$,
  '23514', null, 'a right without its origin is rejected'
);

-- Download counter.
select lives_ok(
  $$ insert into downloads (theme_id) select id from themes where slug = 'pure-white' $$,
  'a download is recorded'
);
select is(
  (select download_count from themes where slug = 'pure-white'),
  (select count(*) from downloads where theme_id = (select id from themes where slug = 'pure-white')),
  'the theme download counter follows the downloads'
);

select * from finish();
rollback;
