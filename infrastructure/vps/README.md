# Keyzavia sur le KVM 2

| Adresse | Service | Port local |
|---|---|---|
| https://keyzavia-api.kelenix.com | API (Caddy : auth, REST, stockage, fonctions) | 127.0.0.1:8303 |
| https://keyzavia-admin.kelenix.com | Back-office | 127.0.0.1:8304 |
| https://keyzavia.kelenix.com | Pages publiques (confidentialité, suppression de compte) | 127.0.0.1:8305 |

Le nginx du serveur tient le HTTPS (certbot) : site `keyzavia` pour l'API,
`keyzavia-pages` ([`nginx-keyzavia-pages.conf`](nginx-keyzavia-pages.conf)) pour les deux autres.
Secrets : `.env` (droits 600, jamais dans Git ni dans une discussion).
Sauvegarde : `/usr/local/bin/keyzavia-backup` ([`keyzavia-backup.sh`](keyzavia-backup.sh)), chaque
nuit à 04:05, dans `/opt/backups/keyzavia` (base gardée 14 jours, fichiers 7 jours).

## Mettre à jour depuis le dépôt

Toujours depuis `main`, après une sauvegarde : marche à suivre dans
[`docs/guides/deploiement.md`](../../docs/guides/deploiement.md#2-mettre-le-serveur-à-jour)
(commandes PowerShell, avec `scp`). Elle recopie aussi le compose, le `Caddyfile` et les deux
scripts d'administration. `migrate` n'applique que les migrations nouvelles, puis les réglages
par défaut (`seed/00_settings.sql`) ; `--build` reconstruit le back-office et les pages publiques.

## Administrateurs

    ssh -t ocd-vps /opt/keyzavia/create-admin.sh   # crée un administrateur (admin ou super_admin), ou change son mot de passe
    ssh -t ocd-vps /opt/keyzavia/reset-mfa.sh      # efface la double authentification d'un compte

Les deux scripts ([`create-admin.sh`](create-admin.sh), [`reset-mfa.sh`](reset-mfa.sh)) sont copiés
dans `/opt/keyzavia` avec les droits 700.

## Compte des examinateurs de Google Play

    ssh -t ocd-vps /opt/keyzavia/set-review-access.sh   # ouvre le compte ou change son code

Le script ([`set-review-access.sh`](set-review-access.sh)) demande l'adresse, tire un code de
12 chiffres, écrit `REVIEW_ACCESS_EMAIL` et `REVIEW_ACCESS_CODE` dans `.env` et redémarre les
fonctions (ADR-062). Sans ces deux réglages, l'accès est éteint.

## Catalogue

Le catalogue généré par code est le catalogue de lancement (ADR-061) : il a été chargé une fois,
puis ses lignes ont perdu la marque `is_demo`. Il se gère ensuite dans le back-office. Le serveur ne
reçoit jamais les utilisateurs ni l'activité de démonstration.
