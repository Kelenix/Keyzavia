# Configurer l'émulateur Android

L'émulateur est un téléphone Android simulé sur le PC. Il sert à essayer l'application de
développement (« Keyzavia Dev ») avec le serveur local Docker.

## 1. Les deux émulateurs du projet

| Nom | Profil | Usage |
|---|---|---|
| `Keyzavia_Pixel` | Pixel, 4 cœurs, Android 13 | essais de tous les jours |
| `Keyzavia_Entree` | 2 cœurs, 2 Go de mémoire, écran 720 × 1600 à 320 dpi, Android 13, carte graphique simulée | mesures d'un téléphone d'entrée de gamme ([ADR-057](../../DECISION_LOG.md), [`performance.md`](../performance.md)) |

Ils existent déjà sur ce PC. Pour les lister :

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -list-avds
```

La pile Docker prend environ 3 Go de mémoire : ne lancer qu'un émulateur à la fois.

## 2. Recréer `Keyzavia_Entree` (sur un autre PC)

1. Télécharger Android 13 et créer l'émulateur :

   ```powershell
   $sdk = "$env:LOCALAPPDATA\Android\Sdk"
   & "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" "system-images;android-33;google_apis_playstore;x86_64"
   'no' | & "$sdk\cmdline-tools\latest\bin\avdmanager.bat" create avd -n Keyzavia_Entree -k "system-images;android-33;google_apis_playstore;x86_64" -d pixel_4a
   ```

2. Lui donner le profil d'entrée de gamme :

   ```powershell
   $ini = "$env:USERPROFILE\.android\avd\Keyzavia_Entree.avd\config.ini"
   $profil = @{ 'hw.cpu.ncore' = '2'; 'hw.ramSize' = '2048'; 'hw.lcd.width' = '720'; 'hw.lcd.height' = '1600'; 'hw.lcd.density' = '320' }
   $lignes = Get-Content $ini | Where-Object { -not $profil.ContainsKey(($_ -split '=')[0]) }
   $lignes + ($profil.Keys | ForEach-Object { "$_=$($profil[$_])" }) | Set-Content $ini -Encoding ascii
   ```

## 3. Démarrer l'émulateur

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Keyzavia_Pixel -gpu swiftshader_indirect
```

Garder `-gpu swiftshader_indirect` : sans lui, l'écran peut devenir blanc. Remplacer
`Keyzavia_Pixel` par `Keyzavia_Entree` pour le profil d'entrée de gamme.

## 4. Démarrer le serveur local

Suivre la section [« Lancer le backend local (Docker) »](../../README.md#lancer-le-backend-local-docker)
du README. En bref, depuis le dossier du dépôt :

```powershell
npm run env   # une seule fois : crée .env et mobile/env/dev.json
npm run up
```

## 5. Installer l'application de développement

```powershell
cd mobile
flutter pub get
flutter run --flavor dev --dart-define-from-file=env/dev.json
```

- L'app s'installe sous le nom « Keyzavia Dev » (paquet `com.keyzavia.app.dev`).
- Si plusieurs appareils sont branchés : `flutter devices`, puis ajouter `-d <identifiant>`.
- Sur ce PC seulement, si la compilation échoue avec « Unable to establish loopback
  connection », lancer d'abord `$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=C:\gtmp"`.

## 6. Activer le clavier Keyzavia

**Par l'application** : l'accueil de l'app guide pas à pas.

1. Toucher « Ouvrir les paramètres », activer Keyzavia, confirmer les messages d'Android, puis
   revenir avec le bouton Retour.
2. Toucher « Choisir le clavier », puis Keyzavia.
3. Plus tard, les mêmes réglages sont dans Profil › Clavier.

**Par commande** (plus rapide) :

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb shell ime enable com.keyzavia.app.dev/com.keyzavia.keyboard.KeyzaviaInputMethodService
& $adb shell ime set com.keyzavia.app.dev/com.keyzavia.keyboard.KeyzaviaInputMethodService
```

Après « Forcer l'arrêt » de l'app (et parfois après une réinstallation), Android reprend son
clavier Google : relancer la commande `ime set`.

## 7. L'adresse `10.0.2.2`

- Dans l'émulateur, `10.0.2.2` désigne le PC. `mobile/env/dev.json` envoie donc l'app vers
  `http://10.0.2.2:8000` (API) et `http://10.0.2.2:3002` (pages publiques).
- Les ports de Docker ne sont ouverts que sur le PC lui-même : un vrai téléphone ne les voit pas
  (voir [`telephone.md`](telephone.md)).
- Vérifier : dans Chrome, sur l'émulateur, ouvrir `http://10.0.2.2:8000/functions/v1/health`.
  La page doit afficher `"status":"ok"`.
- L'app affiche « Catalogue indisponible » ? Docker n'est pas démarré, ou `env/dev.json` manque.

## 8. Bon à savoir

- Les achats sont simulés (« Achat simulé : aucun paiement réel ») et les publicités sont celles
  de test de Google.
- `npm run perf` et `flutter test integration_test` effacent les données de « Keyzavia Dev » sur
  l'appareil utilisé.
