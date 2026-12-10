# Keyzavia sur le KVM 2

API : https://keyzavia-api.kelenix.com (nginx + certbot, puis Caddy sur 127.0.0.1:8303).
Secrets : `.env` (droits 600, jamais dans Git ni dans une discussion).
Sauvegarde : `/usr/local/bin/keyzavia-backup`, chaque nuit à 04:05, dans `/opt/backups/keyzavia`.

## Mettre à jour depuis le dépôt (depuis le PC, dossier du dépôt)

Seuls `backend/supabase`, `infrastructure/docker` et `assets` viennent du dépôt, toujours depuis
une branche terminée (`main`), jamais depuis un dossier de travail en cours :

    git archive main backend/supabase infrastructure/docker assets | ssh ocd-vps "cd /opt/keyzavia && tar x"
    ssh ocd-vps "cd /opt/keyzavia && docker compose run --rm migrate && docker compose up -d && docker compose restart functions"

`migrate` n'applique que les migrations nouvelles, puis les réglages par défaut
(`seed/00_settings.sql`).

## Catalogue de démonstration

Chargé comme sur l'ancien projet Cloud de test (lignes `is_demo`), pour que l'app soit testable.
À retirer avant la publication. Recharger le catalogue et ses fichiers :

    docker compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -1 < backend/supabase/seed/10_catalog.sql
    docker compose run --rm seed-assets
