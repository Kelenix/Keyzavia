#!/usr/bin/env bash
# Opens the account kept for Google Play's reviewers (ADR-062): asks for its e-mail address,
# draws a new fixed code, writes both in .env and restarts the functions. The code is shown once,
# to be pasted in the Play Console (Contenu de l'application › Accès à l'application). Run by the
# owner only, in a terminal, so that the code never goes through a chat:
#   ssh -t ocd-vps /opt/keyzavia/set-review-access.sh
# Running it again changes the code: the old one stops working at once.
set -euo pipefail
cd /opt/keyzavia

read -rp "Adresse e-mail du compte examinateur (une boîte qui existe, à toi) : " EMAIL
[[ "$EMAIL" =~ ^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ ]] || { echo "Adresse refusée."; exit 1; }
# 12 digits: the app's code field takes digits, and nobody tries a million million codes.
CODE=$(printf '%012d' $(( $(od -An -N6 -tu8 /dev/urandom) % 1000000000000 )))

set_var() { # name value : replaces the line, or adds it
  if grep -q "^$1=" .env; then
    sed -i "s|^$1=.*|$1=$2|" .env
  else
    echo "$1=$2" >> .env
  fi
}

cp -p .env .env.avant-examinateur
set_var REVIEW_ACCESS_EMAIL "$EMAIL"
set_var REVIEW_ACCESS_CODE "$CODE"

docker compose up -d functions
echo "Compte examinateur ouvert."
echo "  Adresse : $EMAIL"
echo "  Code    : $CODE"
echo "Colle-les dans la Play Console, puis ferme ce terminal."
