# Keyzavia — *Your keys. Your style.*

Clavier système Android personnalisable (thèmes, emojis, stickers, polices, Keyzavia Studio),
avec un backend centralisé et un back-office d'administration privé.

| Dossier | Contenu |
|---|---|
| `mobile/` | Application Flutter + module clavier Kotlin (`mobile/android/keyboard/`) |
| `backend/` | Supabase : migrations, données de démonstration, Edge Functions, tests |
| `admin/` | Back-office web (React) |
| `shared/` | Format de thème partagé |
| `assets/` | Sources de marque et contenus de démonstration |
| `infrastructure/` | Docker, scripts, simulations des services externes |
| `docs/` | Plan, architecture, guides, tâches manuelles |

## Prérequis

| Outil | Version testée |
|---|---|
| Flutter | 3.41.7 (Dart 3.11) |
| Java | 17 |
| Android SDK | API 36, émulateur ou téléphone Android 7.0+ |
| Docker Desktop | 29 (prévoir ~3 Go de mémoire pour la pile locale) |
| Node.js | 24 (scripts de génération et back-office) |

## Lancer le backend local (Docker)

```powershell
npm run env
docker compose up -d --build
```

`npm run env` (une seule fois) crée `.env` avec des secrets aléatoires et `mobile/env/dev.json`.
Au premier démarrage, le service `migrate` crée la base et charge les données de démonstration,
puis `seed-assets` envoie les fichiers de démo (16 Mo) dans le stockage.

| Service | Adresse |
|---|---|
| Back-office | http://localhost:3001 |
| API (Kong : auth, REST, stockage, fonctions) | http://localhost:8000 (émulateur : http://10.0.2.2:8000) |
| E-mails de test (Mailpit) | http://localhost:8025 |
| PostgreSQL | localhost:5433 |
| Studio Supabase (optionnel) | `docker compose --profile tools up -d`, puis http://localhost:3010 |

Comptes de test : `admin@keyzavia.test` (super-admin) et `editor@keyzavia.test` (admin), mot de
passe `ADMIN_SEED_PASSWORD` dans `.env`. Les 50 utilisateurs et 100 transactions de démo sont
simulés (`is_demo`, `environment = mock`) : aucun paiement réel n'est possible en local.

| Commande | Effet |
|---|---|
| `npm run up` / `npm run down` | Démarrer / arrêter les services |
| `npm run restart [service]` | Redémarrer |
| `npm run logs [service]` | Suivre les journaux |
| `npm run test:db` | Tests de la base (pgTAP : RLS, contraintes, démo) |
| `npm run reset` | Remettre les données de démonstration à leur état initial |
| `npm run backup` | Sauvegarder base et fichiers dans `infrastructure/backups/<date>/` |
| `npm run restore -- <dossier> --yes` | Restaurer une sauvegarde (remplace les données locales) |
| `npm run wipe -- --yes` | Tout effacer (base et fichiers) |

Modèle de données : [`docs/data-model.md`](docs/data-model.md).

## Back-office

Ouvrir http://localhost:3001 et se connecter avec un compte administrateur. À la première
connexion, scanner le QR code avec une application d'authentification (Google Authenticator,
Microsoft Authenticator, Aegis…) : son code à 6 chiffres est ensuite demandé à chaque connexion.
Cinq erreurs en 15 minutes bloquent le compte pendant 15 minutes ; la session se ferme après
30 minutes d'inactivité. Un e-mail de récupération du mot de passe arrive dans Mailpit en local.

Thèmes, catégories, polices et packs de stickers s'y créent en brouillon, avec un aperçu du vrai
clavier, puis se publient tout de suite ou à une date : l'application les reçoit sans nouvelle
version. Achats et abonnements sont en lecture seule. Décisions : ADR-040 à ADR-042.

Développement et tests (dans `admin/`) :

```powershell
npm install
npm run dev    # http://localhost:3001 avec rechargement (arrêter d'abord le conteneur admin)
npm run check  # types TypeScript
npm test       # tests unitaires (Vitest)
npm run e2e    # tests de bout en bout (Playwright, avec le Microsoft Edge installé)
```

Les tests de bout en bout tournent contre la pile Docker démarrée (`docker compose up -d`) :
ils créent des comptes jetables (adresse et mot de passe aléatoires) et les suppriment à la fin,
sans jamais utiliser les comptes de démonstration.

## Lancer l'application

```powershell
cd mobile
flutter pub get
flutter run --flavor dev --dart-define-from-file=env/dev.json
```

`env/dev.json` (créé par `npm run env`) donne à l'application l'adresse du serveur local et sa clé
publique. Sans ce fichier, l'application fonctionne avec ses 6 thèmes inclus et affiche
« Catalogue indisponible ». L'adresse `10.0.2.2` ne vaut que pour l'émulateur : pour un téléphone
branché en USB, lancer `adb reverse tcp:8000 tcp:8000` et mettre `http://localhost:8000` dans
`env/dev.json`.

Version de production (sans aucun code de simulation) :

```powershell
flutter build appbundle --flavor prod -t lib/main_prod.dart
```

## Projet Supabase en ligne

Le projet **Keyzavia** (organisation gratuite « Kelenix's Org », région Paris, référence
`tpgnbsganxpvgphnnzxz`) héberge la base, les fichiers et les fonctions qu'un vrai téléphone
joint par Internet (ADR-045). `backend/supabase/config.toml` décrit sa configuration (API,
authentification, fonctions). Le CLI Supabase connecté à ton compte (`supabase login`) suffit :
le mot de passe de la base n'est pas nécessaire.

Mise à jour du projet, depuis une copie de `main` (seulement des étapes terminées) :

```powershell
supabase link --project-ref tpgnbsganxpvgphnnzxz --workdir backend
supabase db push --workdir backend --include-seed
supabase functions deploy health content-download --workdir backend --use-api
supabase config push --workdir backend
```

`--include-seed` charge une seule fois les réglages et le catalogue (`[db.seed]` de
`config.toml`), jamais les utilisateurs ni l'activité de démonstration. Les fichiers du catalogue
partent avec le script du conteneur `seed-assets` (la clé `service_role` reste dans la session) :

```powershell
$keys = supabase projects api-keys --project-ref tpgnbsganxpvgphnnzxz -o json | ConvertFrom-Json
$env:SERVICE_ROLE_KEY = ($keys | Where-Object name -eq 'service_role').api_key
$env:STORAGE_URL = 'https://tpgnbsganxpvgphnnzxz.supabase.co/storage/v1'
$env:ASSETS_DIR = "$PWD\assets"; $env:DEMO_DATA = 'true'
node infrastructure/docker/seed-assets/upload.mjs
Remove-Item Env:SERVICE_ROLE_KEY
```

### Application reliée au projet en ligne

`mobile/env/cloud.json` (non versionné) donne à l'application l'adresse du projet et sa clé
publique `anon`, faite pour être embarquée :

```powershell
cd mobile
$keys = supabase projects api-keys --project-ref tpgnbsganxpvgphnnzxz -o json | ConvertFrom-Json
$config = @{ SUPABASE_URL = 'https://tpgnbsganxpvgphnnzxz.supabase.co'
             SUPABASE_ANON_KEY = ($keys | Where-Object name -eq 'anon').api_key }
[IO.File]::WriteAllText("$PWD\env\cloud.json", ($config | ConvertTo-Json))
flutter build apk --flavor dev --release --dart-define-from-file=env/cloud.json
```

`build\app\outputs\flutter-apk\app-dev-release.apk` s'installe sur le téléphone sans câble :
le copier sur le téléphone, l'ouvrir et autoriser l'installation depuis cette source.

## Vérifications

```powershell
cd mobile
flutter analyze
flutter test
```

## Régénérer le brand kit et les contenus de démo

Logo, icônes, splash et contenus de démonstration sont produits par code
(`infrastructure/scripts/brand/`, `infrastructure/scripts/demo/`) :

```powershell
cd infrastructure/scripts
npm install
npm run brand   # logo, icônes Android, splash
npm run demo    # thèmes, stickers, sons, aperçus de polices, SQL du catalogue
npm run emoji   # données emoji Unicode et CLDR (fr, en, it) ; télécharge les sources figées
```

## Documentation

- Plan de réalisation : [`docs/plan-de-realisation.md`](docs/plan-de-realisation.md)
- Décisions : [`DECISION_LOG.md`](DECISION_LOG.md) · Avancement : [`PROJECT_STATE.md`](PROJECT_STATE.md)
- Tâches à faire à la main : [`docs/manual-tasks.md`](docs/manual-tasks.md)
- Licences des ressources tierces : [`docs/licenses.md`](docs/licenses.md)
