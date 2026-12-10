# Tester sur un vrai téléphone

On installe la version normale de l'app (variante `prod`), reliée au serveur en ligne
`https://keyzavia-api.kelenix.com`. Ni Docker, ni câble ne sont nécessaires.

## 1. Construire le fichier d'installation (APK)

Il faut le fichier `mobile/env/kvm2.json` sur ce PC. Il donne à l'app l'adresse du serveur et ses
deux clés publiques ; il n'est jamais dans Git ([ADR-060](../../DECISION_LOG.md)). S'il manque,
ses trois valeurs `SUPABASE_URL`, `SUPABASE_ANON_KEY` et `RIGHTS_PUBLIC_KEY` sont celles de
`PUBLIC_URL`, `ANON_KEY` et `RIGHTS_PUBLIC_KEY` dans le `.env` du serveur.

Depuis le dossier `mobile` :

```powershell
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=C:\gtmp"
flutter build apk --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/kvm2.json
```

- La première ligne contourne un problème propre à ce PC (le dossier `C:\gtmp` doit exister).
- Le fichier produit est `build\app\outputs\flutter-apk\app-prod-release.apk`.

## 2. Installer sans câble

1. Copier l'APK sur Google Drive (ou se l'envoyer par e-mail).
2. Sur le téléphone, ouvrir le fichier depuis Drive (ou l'app Fichiers), puis toucher Installer.
3. Android demande d'autoriser l'installation d'applications inconnues pour Drive : accepter.
   Si Play Protect avertit, choisir d'installer quand même.
4. Ouvrir Keyzavia et suivre l'accueil : activer le clavier, puis le choisir. Les écrans de
   réglages d'Android changent selon la marque du téléphone.

Si « Keyzavia Dev » est aussi installé, Android affiche deux claviers nommés « Keyzavia ».
Désinstaller « Keyzavia Dev » évite de se tromper.

## 3. Ce qu'on peut tester

| Oui | Non, pas encore |
|---|---|
| Catalogue du serveur en Wi-Fi et en 4G | **Achats et Keyzavia Plus** : l'app doit être en test interne sur Google Play et installée depuis Google Play ([`google-play-billing.md`](google-play-billing.md)). Cet APK n'a aucune simulation d'achat. |
| Thèmes, polices, sons et stickers gratuits : téléchargement et application | **Publicités et vidéos récompensées** : sans identifiants AdMob, l'app n'affiche aucune publicité ([`admob.md`](admob.md)). |
| Frappe, emojis et stickers dans WhatsApp, Telegram, Instagram, Gmail… | **Codes par e-mail** (compte facultatif, suppression du compte depuis la page web) : le serveur n'envoie pas encore d'e-mails ([tâche 10](../manual-tasks.md)). |
| Studio avec une vraie photo | |
| Mode avion, redémarrage, rotation | |
| Contenu publié dans le back-office en ligne, visible sans nouvelle version | |
| Boîte de réception des notifications | |

Le premier lancement crée un compte anonyme sur le serveur : les essais comptent dans le
tableau de bord du back-office.

## 4. Avant d'installer la version Google Play

Cet APK est signé avec la clé de test (« debug ») du PC, pas avec la clé d'envoi. Il porte le même
nom de paquet que la version Google Play (`com.keyzavia.app`) : Google Play ne peut donc pas
l'installer par-dessus.

**Désinstaller Keyzavia** (Paramètres › Applications › Keyzavia › Désinstaller) avant d'installer
l'app depuis Google Play.

## 5. Essais approfondis et mesures

- La [tâche manuelle 12](../manual-tasks.md) liste les essais à faire sur un vrai téléphone
  (stickers dans chaque app, photo du Studio, ouverture du clavier).
- Les mesures de performance se font avec `npm run perf` ([`performance.md`](../performance.md)),
  téléphone branché en USB avec le débogage USB activé ([tâche 3](../manual-tasks.md)). Claude peut
  les lancer pour toi.
- `npm run perf` utilise la version de développement et le serveur local Docker. Il efface les
  données de « Keyzavia Dev » sur le téléphone. Comme `10.0.2.2` ne vaut que pour l'émulateur,
  il faut d'abord relier le téléphone au PC :

  ```powershell
  $adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
  & $adb devices
  & $adb reverse tcp:8000 tcp:8000
  ```

  puis mettre `"SUPABASE_URL": "http://localhost:8000"` dans `mobile/env/dev.json`, et lancer
  `npm run perf` depuis le dossier du dépôt. Pour revenir à l'émulateur, `npm run env` réécrit
  `mobile/env/dev.json` avec `10.0.2.2`.
