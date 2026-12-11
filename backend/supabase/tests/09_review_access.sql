-- Store review access (ADR-062): the reviewers' account holds every paid content as test
-- purchases, granted once, and only the service role grants them.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(7);

create temporary table ids on commit drop as select gen_random_uuid() as reviewer;
insert into auth.users (id, aud, role, is_anonymous, email, created_at, last_sign_in_at)
select reviewer, 'authenticated', 'authenticated', false, 'reviewer@keyzavia.test', now(), now() from ids;

select ok(
  not has_function_privilege('authenticated', 'public.review_access_grant(uuid)', 'execute')
  and not has_function_privilege('anon', 'public.review_access_grant(uuid)', 'execute')
  and has_function_privilege('service_role', 'public.review_access_grant(uuid)', 'execute'),
  'users cannot give themselves the review access; the service role can'
);

select lives_ok(
  $$ select public.review_access_grant((select reviewer from ids)) $$,
  'the review access is granted'
);
select ok(
  exists (
    select 1 from public.entitlements e
    where e.user_id = (select reviewer from ids) and e.scope = 'plus' and private.is_active_entitlement(e)
  ),
  'it gives Keyzavia Plus'
);
select is(
  (select count(*) from public.entitlements e
   where e.user_id = (select reviewer from ids) and e.scope = 'content' and e.source = 'purchase'),
  (select count(*) from public.product_items i join public.products p on p.id = i.product_id
   where p.is_active and p.type = 'one_time' and p.kind = 'content'),
  'and every item sold one by one or in a pack'
);
select ok(
  exists (
    select 1 from public.entitlements e
    where e.user_id = (select reviewer from ids) and e.scope = 'remove_ads'
  ),
  'and the removal of ads'
);
select ok(
  not exists (
    select 1 from public.purchases where user_id = (select reviewer from ids) and environment <> 'test'
    union all
    select 1 from public.subscriptions where user_id = (select reviewer from ids) and environment <> 'test'
  ),
  'all of it recorded as tests, never as sales'
);

create temporary table before on commit drop as
  select count(*) as rights from public.entitlements where user_id = (select reviewer from ids);
select public.review_access_grant((select reviewer from ids));
select is(
  (select count(*) from public.entitlements where user_id = (select reviewer from ids)),
  (select rights from before),
  'signing in again grants nothing twice'
);

select * from finish();
rollback;
