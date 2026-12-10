#!/usr/bin/env bash
# Removes the double authentication (TOTP) of a back-office account whose phone was lost: a new
# QR code is shown at its next sign-in. Run by the owner only, in a terminal:
#   ssh -t ocd-vps /opt/keyzavia/reset-mfa.sh
set -euo pipefail
cd /opt/keyzavia

read -rp "E-mail du compte : " KZ_EMAIL
export KZ_EMAIL

docker compose exec -T -e KZ_EMAIL db psql -U postgres -d postgres -X -q -t -A -v ON_ERROR_STOP=1 <<'SQL'
\getenv email KZ_EMAIL
with removed as (
  delete from auth.mfa_factors
  where user_id = (select id from auth.users where email = lower(trim(:'email')))
  returning 1
)
select count(*) || ' code(s) effacé(s) : un nouveau QR code s''affichera à la prochaine connexion.'
from removed;
SQL
