-- Foundation: extensions, private helper schema, shared enums and helpers.
-- Conventions (plan §3.1): uuid keys, created_at/updated_at everywhere, i18n texts as jsonb
-- {fr,en,it}, is_demo marks demonstration data (§22). RLS is enabled on every table.

create extension if not exists pg_trgm with schema extensions;
create extension if not exists pg_jsonschema with schema extensions;

-- Helpers used by RLS policies and triggers. Not exposed by the REST API (only `public` is).
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated, service_role;

create type public.access_type as enum ('free', 'premium', 'purchase');
comment on type public.access_type is
  'free: everyone. premium: included in Keyzavia Plus, optionally sold alone. purchase: sold alone only (H4).';
create type public.content_status as enum ('draft', 'scheduled', 'published', 'archived');
create type public.billing_environment as enum ('production', 'test', 'mock');

create function private.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- A translated text: an object with an English value and only fr/en/it string keys.
-- Never null: a check constraint lets a null result through, so a missing "en" must give false.
create function private.is_i18n(value jsonb, max_length int default 500)
returns boolean
language sql
immutable
as $$
  select coalesce(
    jsonb_typeof(value) = 'object'
      and jsonb_typeof(value -> 'en') = 'string'
      and length(value ->> 'en') > 0
      and not exists (
        select 1 from jsonb_each(value) as e(key, val)
        where e.key not in ('fr', 'en', 'it')
           or jsonb_typeof(e.val) <> 'string'
           or length(e.val #>> '{}') > max_length
      ),
    false
  );
$$;

create function private.is_slug(value text)
returns boolean
language sql
immutable
as $$
  select value ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and length(value) <= 64;
$$;

-- A content row is visible to the public once published and its publication date has passed.
create function private.is_live(status public.content_status, published_at timestamptz)
returns boolean
language sql
stable
as $$
  select status = 'published' and (published_at is null or published_at <= now());
$$;

-- Only the listed keys are allowed in a jsonb object (used to guarantee "no typed text" columns).
create function private.has_only_keys(value jsonb, allowed text[])
returns boolean
language sql
immutable
as $$
  select jsonb_typeof(value) = 'object'
    and not exists (select 1 from jsonb_object_keys(value) as k where k <> all (allowed));
$$;
