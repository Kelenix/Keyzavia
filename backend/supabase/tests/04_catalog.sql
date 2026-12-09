-- Catalog services for the app: trending themes.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(5);

-- A draft theme with many recent downloads must never surface.
insert into themes (slug, name, description, category_id, config, status)
select 'secret-trend', '{"en": "Draft"}', '{"en": "Draft"}', category_id, config, 'draft'
from themes where slug = 'pure-white';
insert into downloads (theme_id) select id from themes, generate_series(1, 500) where slug = 'secret-trend';
-- An old download does not count.
insert into downloads (theme_id, created_at) select id, now() - interval '30 days' from themes where slug = 'graphite';

set local role anon;
select ok((select count(*) > 0 from theme_trends()), 'visitors get the trending themes');
select is_empty(
  $$ select 1 from theme_trends() tr join themes t on t.id = tr.theme_id where t.slug = 'secret-trend' $$,
  'drafts never trend'
);
select ok(
  (select count(*) = count(distinct theme_id) from theme_trends()),
  'one row per theme'
);
reset role;

select is(
  (select recent_downloads from theme_trends(7) where theme_id = (select id from themes where slug = 'graphite')),
  (select count(*) from downloads d join themes t on t.id = d.theme_id
   where t.slug = 'graphite' and d.created_at > now() - interval '7 days'),
  'only the downloads of the period are counted'
);
select is(
  (select array_agg(recent_downloads) from theme_trends()),
  (select array_agg(recent_downloads order by recent_downloads desc) from theme_trends()),
  'the most downloaded come first'
);

select * from finish();
rollback;
