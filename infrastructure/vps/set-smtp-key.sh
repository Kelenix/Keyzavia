#!/usr/bin/env bash
# Plugs the e-mail sending (Resend) into the server: asks for the sending key without showing
# it, writes the SMTP settings in .env and restarts the auth service. Run by the owner only, in
# a terminal, so that the key never goes through a chat:
#   ssh -t ocd-vps /opt/keyzavia/set-smtp-key.sh
set -euo pipefail
cd /opt/keyzavia

read -rsp "Clé d'envoi Resend (elle ne s'affiche pas) : " KEY
echo
[[ "$KEY" =~ ^re_[A-Za-z0-9_]+$ ]] || { echo "Clé refusée : elle doit commencer par re_ et ne contenir ni espace ni retour à la ligne."; exit 1; }

set_var() { # name value : replaces the line, or adds it
  if grep -q "^$1=" .env; then
    sed -i "s|^$1=.*|$1=$2|" .env
  else
    echo "$1=$2" >> .env
  fi
}

cp -p .env .env.avant-smtp
set_var SMTP_HOST smtp.resend.com
set_var SMTP_PORT 465
set_var SMTP_USER resend
set_var SMTP_SENDER_EMAIL noreply@kelenix.com
set_var SMTP_PASS "$KEY"
unset KEY

docker compose up -d auth
echo "E-mails branchés : le service auth a redémarré avec Resend."
