# Configurer AdMob (publicités)

## Comment ça marche

| Version de l'app | Publicités |
|---|---|
| Développement (`dev`) | Toujours les publicités de test de Google. La vidéo récompensée est confirmée par une simulation du serveur (`mock-admob`). |
| Production (`prod`) | Nos identifiants AdMob, donnés au moment de la compilation. Sans eux, **aucune publicité**. |

Emplacements ([ADR-047](../../DECISION_LOG.md)) :

- **bannière** en bas d'Explorer ;
- **native** dans la galerie de stickers (3ᵉ position, marquée « Publicité ») ;
- **interstitiel** en quittant la page d'un thème : au plus un toutes les 4 minutes, jamais
  pendant un achat ou un téléchargement ;
- **vidéo récompensée**, seulement à la demande, sur la page d'un thème premium qui le permet.

Jamais dans le clavier. Aucune publicité pour les abonnés Keyzavia Plus, ni après l'achat
« Suppression des publicités ». Les mineurs ne reçoivent que des publicités non personnalisées.

## 1. Créer l'app et les 4 blocs d'annonces ([tâche 6](../manual-tasks.md))

1. Sur https://admob.google.com, ajouter l'application Android Keyzavia.
2. Créer 4 blocs d'annonces : bannière, native, interstitiel, avec récompense.
3. Noter l'identifiant de l'application (`ca-app-pub-…~…`) et ceux des 4 blocs
   (`ca-app-pub-…/…`).

## 2. Vérification par le serveur de la vidéo récompensée (SSV)

Le serveur accorde le thème seulement quand AdMob lui confirme que la vidéo a été vue
([ADR-046](../../DECISION_LOG.md)). L'app ne peut pas se l'accorder seule.

1. Dans AdMob, ouvrir le bloc « avec récompense », puis activer la vérification côté serveur.
2. URL de rappel :

   ```
   https://keyzavia-api.kelenix.com/functions/v1/ad-reward
   ```

3. Utiliser le bouton de vérification d'AdMob : le serveur répond `{"outcome":"verified"}`.

Rien à changer sur le serveur : la liste des clés d'AdMob (`ADMOB_SSV_KEYS_URL`) est fixée dans
`infrastructure/vps/docker-compose.yml`. En production, le serveur refuse toute autre clé.

Réglages dans le back-office :

- **Quels thèmes** : thème Premium, onglet Vente, case « Peut aussi être débloqué en regardant une
  publicité récompensée ».
- **Combien** : Configuration › Récompenses (par défaut 24 heures de déblocage, 3 vidéos par
  24 heures).

## 3. Consentement (Europe et Royaume-Uni)

1. Dans AdMob › Confidentialité et messages, créer le message de consentement RGPD.
2. L'app l'affiche avant toute publicité, quand la loi l'exige. L'utilisateur peut changer son
   choix dans Profil › Confidentialité › « Choix publicitaires ».

## 4. Donner les identifiants à la compilation

Les ajouter dans `mobile/env/prod.json`, avec les valeurs du serveur
([tâche 8](../manual-tasks.md), étape 5). Ce fichier n'est jamais dans Git.

```json
{
  "ADMOB_APP_ID": "ca-app-pub-…~…",
  "ADMOB_BANNER_ID": "ca-app-pub-…/…",
  "ADMOB_NATIVE_ID": "ca-app-pub-…/…",
  "ADMOB_INTERSTITIAL_ID": "ca-app-pub-…/…",
  "ADMOB_REWARDED_ID": "ca-app-pub-…/…"
}
```

- `ADMOB_APP_ID` va dans le manifeste Android (`mobile/android/app/build.gradle.kts`). Sans lui,
  c'est l'application de test de Google.
- Les 4 blocs sont lus par l'app (`mobile/lib/features/ads/domain/ads.dart`). **S'il en manque un
  seul, aucune publicité ne s'affiche.**

Puis compiler, depuis le dossier `mobile` :

```powershell
flutter build appbundle --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

## 5. Vérifier

1. Dans AdMob, déclarer ton téléphone comme appareil de test, pour ne pas cliquer sur tes
   propres publicités réelles.
2. Installer l'app depuis Google Play (test interne) : une publicité réelle s'affiche.
3. Regarder une vidéo récompensée sur un thème éligible : le thème se débloque.
4. Back-office › Configuration › Publicités : chaque format se coupe à distance, sans nouvelle
   version.
