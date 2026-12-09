-- Demo users (INTAKE §22): 2 test administrators and 50 fake users, all marked as demo.
-- Addresses use the reserved .test domain. Idempotent (deterministic identifiers).
-- Requires the psql variable admin_password (ADMIN_SEED_PASSWORD from .env).

-- Token columns must be '' rather than null: the Auth server cannot read nulls there.
create temporary table demo_accounts on commit drop as
select
  md5('keyzavia-demo:user:' || n)::uuid as id,
  n,
  case
    when n <= 2 then (array['admin@keyzavia.test', 'editor@keyzavia.test'])[n]
    when n <= 17 then format('user%s@keyzavia.test', lpad((n - 2)::text, 2, '0'))
  end as email,
  n > 17 as is_anonymous,
  now() - ((52 - n) * interval '41 hours') as created_at
from generate_series(1, 52) as n;

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data,
  raw_user_meta_data, created_at, updated_at, last_sign_in_at, is_anonymous, confirmation_token,
  recovery_token, email_change_token_new, email_change, email_change_token_current, phone_change,
  phone_change_token, reauthentication_token
)
select
  '00000000-0000-0000-0000-000000000000', a.id, 'authenticated', 'authenticated', a.email,
  case when a.n <= 2 then extensions.crypt(:'admin_password', extensions.gen_salt('bf')) else '' end,
  case when a.email is not null then a.created_at end,
  case when a.is_anonymous then '{}'::jsonb else '{"provider": "email", "providers": ["email"]}'::jsonb end,
  '{}'::jsonb, a.created_at, a.created_at, a.created_at + interval '1 hour', a.is_anonymous,
  '', '', '', '', '', '', '', ''
from demo_accounts a
on conflict (id) do update set encrypted_password = excluded.encrypted_password;

insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select a.id::text, a.id, jsonb_build_object('sub', a.id::text, 'email', a.email, 'email_verified', true),
  'email', a.created_at, a.created_at, a.created_at
from demo_accounts a
where a.email is not null
on conflict (provider_id, provider) do nothing;

-- Profiles and preferences were created by the on_auth_user_created trigger.
update public.profiles p set
  is_demo = true,
  display_name = case when a.n = 1 then 'Admin (démo)' when a.n = 2 then 'Éditeur (démo)'
                      when a.email is not null then format('Utilisateur démo %s', a.n - 2) end,
  locale = (array['fr', 'fr', 'en', 'it', 'fr', 'en'])[1 + a.n % 6],
  age_range = case when a.n % 9 = 0 then 'under_18' else 'adult' end
from demo_accounts a
where p.id = a.id;

insert into public.administrators (user_id, role_id, display_name, is_demo)
select a.id, r.id, p.display_name, true
from demo_accounts a
join public.roles r on r.slug = case a.n when 1 then 'super_admin' else 'admin' end
join public.profiles p on p.id = a.id
where a.n <= 2
on conflict (user_id) do update set role_id = excluded.role_id, is_active = true;

-- One installation per fake user; about 80 % enabled the keyboard.
insert into public.devices (id, user_id, installation_id, app_version, os_version, locale, first_seen_at,
  last_seen_at, keyboard_enabled_at, is_demo)
select md5('keyzavia-demo:device:' || a.n)::uuid, a.id, md5('keyzavia-demo:installation:' || a.n)::uuid,
  (array['1.0.0', '1.0.0', '1.0.1'])[1 + a.n % 3], (array['10', '11', '12', '13', '14', '15', '16'])[1 + a.n % 7],
  (array['fr', 'fr', 'en', 'it', 'fr', 'en'])[1 + a.n % 6], a.created_at,
  now() - (a.n % 6) * interval '1 day', case when a.n % 5 <> 0 then a.created_at + interval '4 minutes' end, true
from demo_accounts a
where a.n > 2
on conflict (id) do nothing;

-- A few favorite themes per user.
insert into public.favorites (id, user_id, theme_id, is_demo, created_at)
select md5('keyzavia-demo:favorite:' || a.n || ':' || t.slug)::uuid, a.id, t.id, true, a.created_at + interval '1 day'
from demo_accounts a
cross join lateral (
  select id, slug from public.themes where is_demo order by md5(a.n || slug) limit a.n % 5
) t
where a.n > 2
on conflict (id) do nothing;

-- Consents given during onboarding (privacy policy, statistics, personalized ads for adults only).
insert into public.consents (id, user_id, purpose, granted, policy_version, is_demo, created_at)
select md5('keyzavia-demo:consent:' || a.n || ':' || c.purpose)::uuid, a.id, c.purpose::public.consent_purpose,
  case c.purpose
    when 'privacy_policy' then true
    when 'analytics' then a.n % 3 <> 0
    else a.n % 9 <> 0 and a.n % 2 = 0
  end,
  '2026-12-01', true, a.created_at + interval '2 minutes'
from demo_accounts a
cross join unnest(array['privacy_policy', 'analytics', 'personalized_ads']) as c(purpose)
where a.n > 2
on conflict (id) do nothing;
