#!/usr/bin/env bash
# Creates a back-office administrator on the server (role admin or super_admin), or gives an
# existing account that role and a new password. Run by the owner only, in a terminal:
#   ssh -t ocd-vps /opt/keyzavia/create-admin.sh
# The e-mail and the password are typed here and go straight to the database, never into a chat
# or a file. The double authentication (TOTP) is set up at the first sign-in (ADR-040).
set -euo pipefail
cd /opt/keyzavia

read -rp "E-mail de l'administrateur : " KZ_EMAIL
read -rp "Nom affiché dans le back-office : " KZ_NAME
read -rp "Rôle, admin (contenus) ou super_admin (gère aussi les administrateurs) [super_admin] : " KZ_ROLE
KZ_ROLE=${KZ_ROLE:-super_admin}
[[ $KZ_ROLE == admin || $KZ_ROLE == super_admin ]] || { echo "Rôle inconnu : $KZ_ROLE"; exit 1; }
while :; do
  read -rsp "Mot de passe (12 caractères au moins) : " KZ_PASSWORD; echo
  read -rsp "Le même, encore une fois : " again; echo
  if [[ ${#KZ_PASSWORD} -ge 12 && "$KZ_PASSWORD" == "$again" ]]; then break; fi
  echo "Trop court ou différent : recommence."
done
export KZ_EMAIL KZ_NAME KZ_ROLE KZ_PASSWORD

docker compose exec -T -e KZ_EMAIL -e KZ_NAME -e KZ_ROLE -e KZ_PASSWORD db \
  psql -U postgres -d postgres -X -q -t -A -v ON_ERROR_STOP=1 <<'SQL'
\getenv email KZ_EMAIL
\getenv name KZ_NAME
\getenv role KZ_ROLE
\getenv password KZ_PASSWORD
begin;
create temporary table new_admin on commit drop as
select coalesce((select id from auth.users where email = lower(trim(:'email'))), gen_random_uuid()) as id,
       lower(trim(:'email')) as email;

-- Token columns must be '' rather than null: the Auth server cannot read nulls there.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data,
  raw_user_meta_data, created_at, updated_at, is_anonymous, confirmation_token, recovery_token,
  email_change_token_new, email_change, email_change_token_current, phone_change,
  phone_change_token, reauthentication_token
)
select '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', email,
  extensions.crypt(:'password', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}'::jsonb, '{}'::jsonb, now(), now(), false,
  '', '', '', '', '', '', '', ''
from new_admin
on conflict (id) do update set
  encrypted_password = excluded.encrypted_password,
  email_confirmed_at = coalesce(auth.users.email_confirmed_at, now()),
  banned_until = null;

insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
select id::text, id, jsonb_build_object('sub', id::text, 'email', email, 'email_verified', true),
  'email', now(), now()
from new_admin
on conflict (provider_id, provider) do nothing;

insert into public.administrators (user_id, role_id, display_name)
select a.id, r.id, :'name'
from new_admin a join public.roles r on r.slug = :'role'
on conflict (user_id) do update set role_id = excluded.role_id, is_active = true,
  display_name = excluded.display_name;

select 'Administrateur (' || :'role' || ') prêt : ' || email || ' — connexion sur https://keyzavia-admin.kelenix.com'
from new_admin;
commit;
SQL
