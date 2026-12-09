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
| Node.js | 20+ (scripts de génération) |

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
