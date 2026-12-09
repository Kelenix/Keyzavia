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
| Docker Desktop | 29 |
| Node.js | 20+ (scripts de génération) |

## Lancer l'application

```powershell
cd mobile
flutter pub get
flutter run --flavor dev
```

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

## Régénérer le brand kit

Logo, icônes Android et splash sont produits à partir de vecteurs par
`infrastructure/scripts/brand/generate-brand.mjs` :

```powershell
cd infrastructure/scripts
npm install
npm run brand
```

## Documentation

- Plan de réalisation : [`docs/plan-de-realisation.md`](docs/plan-de-realisation.md)
- Décisions : [`DECISION_LOG.md`](DECISION_LOG.md) · Avancement : [`PROJECT_STATE.md`](PROJECT_STATE.md)
- Tâches à faire à la main : [`docs/manual-tasks.md`](docs/manual-tasks.md)
- Licences des ressources tierces : [`docs/licenses.md`](docs/licenses.md)
