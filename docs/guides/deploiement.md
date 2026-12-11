# Déployer le serveur, sauvegarder et restaurer

## 1. Ce qui tourne sur le serveur

Le backend de production tourne sur le VPS « KVM 2 » (alias SSH `ocd-vps`), dans le dossier
`/opt/keyzavia` ([ADR-060, ADR-061](../../DECISION_LOG.md),
[`infrastructure/vps/README.md`](../../infrastructure/vps/README.md)).

| Adresse | Service | Port local |
|---|---|---|
| https://keyzavia-api.kelenix.com | API (Caddy : auth, REST, stockage, fonctions) | 127.0.0.1:8303 |
| https://keyzavia-admin.kelenix.com | Back-office | 127.0.0.1:8304 |
| https://keyzavia.kelenix.com | Pages publiques (confidentialité, suppression de compte) | 127.0.0.1:8305 |

- Les ports ne sont ouverts que sur le serveur lui-même. Le **nginx** du serveur reçoit les
  visiteurs en HTTPS et les transmet. Les certificats viennent de **certbot**.
- Sites nginx : `keyzavia` pour l'API, `keyzavia-pages` pour le back-office et les pages
  (`infrastructure/vps/nginx-keyzavia-pages.conf`).
- Les secrets sont dans `/opt/keyzavia/.env` (droits 600), jamais dans Git ni dans une
  discussion.

Vérifier que l'API répond :

```powershell
Invoke-RestMethod https://keyzavia-api.kelenix.com/functions/v1/health
```

Réponse attendue : `status` = `ok`, `environment` = `production`.

## 2. Mettre le serveur à jour

Toujours depuis la branche `main` de ce PC, une fois le travail fusionné. Jamais depuis un
dossier de travail en cours.

1. Faire d'abord une sauvegarde (le même script que la nuit) :

   ```powershell
   ssh ocd-vps /usr/local/bin/keyzavia-backup
   ```

2. Envoyer les fichiers du dépôt, depuis le dossier du dépôt :

   ```powershell
   git archive --format=tar -o "$env:TEMP\kz-depot.tar" main backend/supabase infrastructure/docker assets admin shared/theme-schema/src mobile/assets/fonts web
   git archive --format=tar -o "$env:TEMP\kz-compose.tar" main:infrastructure/vps docker-compose.yml Caddyfile create-admin.sh reset-mfa.sh set-smtp-key.sh set-review-access.sh
   scp "$env:TEMP\kz-depot.tar" "$env:TEMP\kz-compose.tar" ocd-vps:/tmp/
   ssh ocd-vps "cd /opt/keyzavia && tar xf /tmp/kz-depot.tar && tar xf /tmp/kz-compose.tar && chmod 700 create-admin.sh reset-mfa.sh set-smtp-key.sh set-review-access.sh && rm /tmp/kz-depot.tar /tmp/kz-compose.tar"
   ```

3. Appliquer :

   ```powershell
   ssh ocd-vps "cd /opt/keyzavia && docker compose run --rm migrate && docker compose up -d --build && docker compose restart functions"
   ```

   - `migrate` applique seulement les nouvelles migrations, puis les réglages par défaut.
   - `--build` reconstruit le back-office et les pages publiques.
   - `restart functions` recharge le code des fonctions.

4. Vérifier l'API (commande du §1) et ouvrir le back-office.

Pourquoi un fichier intermédiaire ? Windows PowerShell 5.1 abîme les données binaires envoyées
par un tube (`git archive … | ssh …`) ; `scp` envoie le fichier tel quel.

Le script de sauvegarde de nuit est dans le dépôt (`infrastructure/vps/keyzavia-backup.sh`) ;
il est installé une fois dans `/usr/local/bin/keyzavia-backup`.

## 3. Sauvegardes du serveur

- Le script `/usr/local/bin/keyzavia-backup` tourne **chaque nuit à 04:05** (heure du serveur).
- Il écrit dans `/opt/backups/keyzavia` : la base est gardée **14 jours**, les fichiers
  **7 jours**.
- Ce script est sur le serveur seulement ; il n'est pas dans le dépôt.
- `/opt/backups/keyzavia/cloud-avant-suppression-2026-12-10` est la dernière copie de l'ancien
  projet Supabase Cloud, pas une sauvegarde de la production actuelle.

Les sauvegardes sont sur le même disque que le serveur : si le serveur est perdu, elles le sont
aussi ([`plan-migration-vps.md`](../plan-migration-vps.md)). En garder une copie sur le PC :

```powershell
ssh ocd-vps "ls -lh /opt/backups/keyzavia"
scp -r ocd-vps:/opt/backups/keyzavia "$env:USERPROFILE\Documents\keyzavia-sauvegardes"
```

## 4. Restaurer sur le serveur

**Attention.** Il n'existe **aucun script de restauration** pour le serveur. Les commandes
ci-dessous sont les commandes standard ; elles n'ont pas été essayées sur ce serveur. Une
restauration remplace les données en ligne : faire d'abord une sauvegarde de l'état actuel
(§2, étape 1), et de préférence la faire avec Claude.

1. Lire le script de sauvegarde pour connaître le nom et le format exacts des fichiers :

   ```powershell
   ssh ocd-vps "cat /usr/local/bin/keyzavia-backup; ls -lh /opt/backups/keyzavia"
   ```

   Les commandes suivantes supposent une base au format SQL compressé (`….sql.gz`, fait par
   `pg_dump --clean --if-exists`) et une archive `….tar.gz` du contenu du stockage. Adapter les
   noms, ou ne pas continuer si le format est différent.

2. Se connecter au serveur :

   ```powershell
   ssh -t ocd-vps
   ```

3. Puis, sur le serveur (remplacer `<base>` et `<fichiers>`) :

   ```bash
   cd /opt/keyzavia
   docker compose stop caddy functions storage rest auth
   gunzip -c /opt/backups/keyzavia/<base>.sql.gz | docker compose exec -T db psql -U postgres -d postgres -v ON_ERROR_STOP=1
   docker compose run --rm --no-deps -T --entrypoint tar storage -C /var/lib/storage -xzf - < /opt/backups/keyzavia/<fichiers>.tar.gz
   docker compose up -d
   ```

   La 2ᵉ ligne coupe l'API pendant la restauration. La 3ᵉ remplace la base. La 4ᵉ remet les
   fichiers dans le volume du stockage, comme le fait `npm run restore` en local.

4. Points à vérifier après :
   - si la sauvegarde n'a pas été faite avec `--clean`, `psql` s'arrête à la première table qui
     existe déjà : il faut alors restaurer dans une base vide (avec Claude) ;
   - la restauration locale (`npm run restore`) corrige ensuite les droits des rôles de l'API,
     car une restauration simple leur rend des droits retirés par les migrations. Ces commandes
     ne le font pas : faire vérifier ces droits après toute restauration sur le serveur ;
   - l'API répond (§1) et le back-office affiche le contenu attendu.

## 5. Sauvegarder et restaurer en local (pile Docker du PC)

Depuis le dossier du dépôt, pile démarrée :

```powershell
npm run backup
```

La sauvegarde va dans `infrastructure/backups/<date>/` : `database.dump` (base) et
`storage.tar` (fichiers). Ce dossier n'est pas dans Git.

```powershell
npm run restore -- infrastructure/backups/<date> --yes
```

La restauration remplace la base et les fichiers locaux : elle efface les volumes locaux,
restaure la base, corrige les droits des rôles de l'API, remet les fichiers, puis redémarre la
pile sans données de démonstration. Elle n'accepte qu'un dossier fait par `npm run backup`.

Autres commandes : `npm run reset` remet les données de démonstration à leur état initial ;
`npm run wipe -- --yes` efface tout (base et fichiers).
