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

En production : API `https://keyzavia-api.kelenix.com`, back-office
`https://keyzavia-admin.kelenix.com`, pages publiques `https://keyzavia.kelenix.com`
([`infrastructure/vps/`](infrastructure/vps/README.md)).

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
| Pages publiques (confidentialité, suppression de compte) | http://localhost:3002 (émulateur : http://10.0.2.2:3002) |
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
| `npm run test:db` | Tests de la base (pgTAP : RLS, contraintes, démo, achats) |
| `npm run test:functions` | Tests des briques des fonctions serveur (signatures, droits, Google Play, AdMob) |
| `npm run test:accounts` | Compte facultatif de bout en bout, pile démarrée : ajout d'un e-mail par code (lu dans Mailpit), reconnexion, synchronisation, statistiques consenties, suppression depuis la page web |
| `npm run test:subscriptions` | Cycle de vie de Keyzavia Plus de bout en bout, pile démarrée : achat, renouvellement, résiliation, expiration, paiement en attente ou refusé, grâce, suspension, remboursement, révocation, restauration, notifications |
| `npm run perf` | Mesures de performance sur le téléphone ou l'émulateur branché (efface les données de l'app) : démarrage, fluidité, mémoire, frappe, ouverture du clavier, taille de l'APK ([`docs/performance.md`](docs/performance.md)) |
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

Thèmes, polices et packs de stickers s'y créent en brouillon, avec un aperçu du vrai clavier.
Les thèmes et les actualités se publient tout de suite ou à une date ; polices et packs se publient
tout de suite ; une catégorie s'affiche ou se masque. L'application reçoit tout sans nouvelle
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

Achats et publicités en développement : les achats sont **simulés** (« Achat simulé : aucun
paiement réel ») et les publicités sont les publicités de test de Google (ADR-043, ADR-044, ADR-046 et ADR-047).

Version de production (sans aucun code de simulation) :

```powershell
flutter build appbundle --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

`env/prod.json` (jamais dans le dépôt) donne `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
`RIGHTS_PUBLIC_KEY` (moitié publique de la clé de droits du serveur) et les identifiants AdMob
`ADMOB_APP_ID`, `ADMOB_BANNER_ID`, `ADMOB_NATIVE_ID`, `ADMOB_INTERSTITIAL_ID`,
`ADMOB_REWARDED_ID` (tâche manuelle 6).

## Vérifications

```powershell
cd mobile
flutter analyze
flutter test
cd android
./gradlew :keyboard:testDebugUnitTest
```

Côté serveur (à la racine) : `npm run test:functions` puis, la pile Docker démarrée,
`npm run test:db`, `npm run test:subscriptions` et `npm run test:accounts`.

Parcours de bout en bout de la vraie app sur un émulateur ou un téléphone de test (ses données
d'application sont effacées), pile Docker démarrée :

```powershell
cd mobile
flutter test integration_test --flavor dev --dart-define-from-file=env/dev.json
```

Plan de tests du §25 : [`docs/qa/test-plan.md`](docs/qa/test-plan.md). Revue de sécurité :
[`docs/security-review.md`](docs/security-review.md). Performances :
[`docs/performance.md`](docs/performance.md).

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
- Architecture et diagrammes : [`docs/architecture.md`](docs/architecture.md)
- Guides (émulateur, téléphone, administration, AdMob, Google Play Billing, déploiement) :
  [`docs/guides/`](docs/guides/README.md)
- Publication Google Play (fiche, sécurité des données, classification, checklist) :
  [`docs/store/`](docs/store/checklist.md)
- Décisions : [`DECISION_LOG.md`](DECISION_LOG.md) · Avancement : [`PROJECT_STATE.md`](PROJECT_STATE.md)
- Tâches à faire à la main : [`docs/manual-tasks.md`](docs/manual-tasks.md)
- Licences des ressources tierces : [`docs/licenses.md`](docs/licenses.md)
