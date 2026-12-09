-- Administration: roles, administrators, immutable audit log (INTAKE §15, §16; H16).

create table public.roles (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug in ('admin', 'super_admin')),
  name jsonb not null check (private.is_i18n(name)),
  description jsonb check (description is null or private.is_i18n(description)),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.administrators (
  user_id uuid primary key references auth.users (id) on delete cascade,
  role_id uuid not null references public.roles (id),
  display_name text not null check (length(display_name) between 1 and 80),
  is_active boolean not null default true,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index administrators_role_id_idx on public.administrators (role_id);

insert into public.roles (slug, name, description) values
  ('admin', '{"fr":"Administrateur","en":"Administrator","it":"Amministratore"}',
   '{"fr":"Gère les contenus et la configuration.","en":"Manages content and configuration.","it":"Gestisce contenuti e configurazione."}'),
  ('super_admin', '{"fr":"Super administrateur","en":"Super administrator","it":"Super amministratore"}',
   '{"fr":"Gère aussi les comptes administrateurs.","en":"Also manages administrator accounts.","it":"Gestisce anche gli account amministratore."}');

-- Role checks. SECURITY DEFINER so that policies can read `administrators` without recursion.
create function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.administrators a
    where a.user_id = (select auth.uid()) and a.is_active
  );
$$;

-- Every write from the back-office requires a second factor (TOTP), i.e. an `aal2` session.
create function private.is_admin_aal2()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select auth.jwt() ->> 'aal'), '') = 'aal2' and private.is_admin();
$$;

create function private.is_super_admin_aal2()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select auth.jwt() ->> 'aal'), '') = 'aal2'
    and exists (
      select 1 from public.administrators a join public.roles r on r.id = a.role_id
      where a.user_id = (select auth.uid()) and a.is_active and r.slug = 'super_admin'
    );
$$;

revoke all on function private.is_admin(), private.is_admin_aal2(), private.is_super_admin_aal2() from public;
grant execute on function private.is_admin(), private.is_admin_aal2(), private.is_super_admin_aal2()
  to anon, authenticated, service_role;

-- Append-only journal of administrative changes, written by triggers only.
create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid,
  action text not null check (action in ('insert', 'update', 'delete')),
  entity text not null,
  entity_id text not null,
  before jsonb,
  after jsonb,
  created_at timestamptz not null default now()
);
create index audit_logs_created_at_idx on public.audit_logs (created_at desc);
create index audit_logs_entity_idx on public.audit_logs (entity, entity_id);
create index audit_logs_actor_id_idx on public.audit_logs (actor_id);

create function private.audit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  key_column text := coalesce(tg_argv[0], 'id');
  row_data jsonb := to_jsonb(coalesce(new, old));
begin
  -- Only actions performed by administrators are journaled (seeding, counters and
  -- service-side updates are not administrative actions).
  if private.is_admin() then
    insert into public.audit_logs (actor_id, action, entity, entity_id, before, after)
    values (
      (select auth.uid()),
      lower(tg_op),
      tg_table_name,
      row_data ->> key_column,
      case when tg_op <> 'INSERT' then to_jsonb(old) end,
      case when tg_op <> 'DELETE' then to_jsonb(new) end
    );
  end if;
  return coalesce(new, old);
end;
$$;

create function private.forbid_change()
returns trigger
language plpgsql
as $$
begin
  raise exception '% is append-only', tg_table_name using errcode = 'insufficient_privilege';
end;
$$;

create trigger audit_logs_immutable
  before update or delete on public.audit_logs
  for each row execute function private.forbid_change();
revoke update, delete, truncate on public.audit_logs from anon, authenticated, service_role;

create trigger roles_updated_at before update on public.roles
  for each row execute function private.set_updated_at();
create trigger administrators_updated_at before update on public.administrators
  for each row execute function private.set_updated_at();
create trigger administrators_audit after insert or update or delete on public.administrators
  for each row execute function private.audit('user_id');
create trigger roles_audit after insert or update or delete on public.roles
  for each row execute function private.audit();

alter table public.roles enable row level security;
alter table public.administrators enable row level security;
alter table public.audit_logs enable row level security;

create policy "Admins read roles" on public.roles
  for select to authenticated using (private.is_admin());
create policy "Super admins manage roles" on public.roles
  for all to authenticated using (private.is_super_admin_aal2()) with check (private.is_super_admin_aal2());

-- An administrator can always read their own row (the back-office checks the role before MFA).
create policy "Admins read administrators" on public.administrators
  for select to authenticated using (user_id = (select auth.uid()) or private.is_admin_aal2());
create policy "Super admins manage administrators" on public.administrators
  for all to authenticated using (private.is_super_admin_aal2()) with check (private.is_super_admin_aal2());

create policy "Admins read the audit log" on public.audit_logs
  for select to authenticated using (private.is_admin_aal2());
