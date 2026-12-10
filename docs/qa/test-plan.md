# Plan de tests — Keyzavia

État au 10 décembre 2026 (Inc-12). Chaque test obligatoire de l'INTAKE (§25) est relié aux tests
automatisés qui le couvrent, ou à la vérification manuelle qui le complète. Les exigences de
sécurité sont détaillées dans [`docs/security-review.md`](../security-review.md) et les mesures de
vitesse dans [`docs/performance.md`](../performance.md).

## Campagne complète

| Commande | Ce qu'elle vérifie | Résultat au 10/12/2026 |
|---|---|---|
| `cd mobile && flutter analyze` | Analyse statique de l'app | Aucun problème |
| `cd mobile && flutter test` | 115 tests de l'app (`mobile/test/`) | ✅ |
| `cd mobile/android && ./gradlew :keyboard:testDebugUnitTest` | Tests JVM du clavier (`keyboard/src/test/`) | ✅ |
| `cd mobile/android && ./gradlew :keyboard:connectedDebugAndroidTest` | Clavier sur émulateur : vraie frappe, champ mot de passe, ouverture, durée d'un appui | ✅ (ouverture et durée d'un appui rejouées le 10/12 par `npm run perf`) |
| `cd mobile && flutter test integration_test --flavor dev --dart-define-from-file=env/dev.json` | Parcours de bout en bout de la vraie app contre la pile Docker (efface les données de l'app : appareil de test) | ✅ |
| `npm run test:db` | Règles de la base (pgTAP) | ✅ |
| `npm run test:functions` | Signatures, droits, Google Play, AdMob | ✅ |
| `npm run test:subscriptions`, `npm run test:accounts` | Parcours serveur de bout en bout (abonnements, comptes) | ✅ |
| `cd admin && npm run check && npm test && npm run e2e` | Back-office : types, tests, navigateur | ✅ |
| `npm run perf` | Mesures de performance (`docs/performance.md`) | voir ce document |

L'intégration continue (`.github/workflows/ci.yml`) rejoue à chaque modification tout ce qui ne
demande pas d'émulateur : analyse, tests de l'app et du clavier, base, fonctions, parcours serveur,
back-office.

## Tests fonctionnels (§25)

| Exigence | Tests automatisés | Complément manuel |
|---|---|---|
| Activation du clavier | `onboarding_test.dart` (« from install to a ready keyboard with a theme, without any account ») : l'accueil détecte l'activation et passe à l'étape suivante | L'écran Android d'activation ne s'automatise pas : vérifié à la main sur l'émulateur, à refaire sur un vrai téléphone, dont les écrans changent selon la marque (tâche manuelle 12) |
| Sélection du clavier système | `onboarding_test.dart` ; `KeyboardTypingTest` (choisit le clavier Keyzavia puis rend celui d'origine) | Idem |
| Saisie de texte | `KeyboardTypingTest` (« typesAndAutocorrectsInATextField ») avec de vrais appuis ; `TypingEngineTest.kt` (composition, correction, annulation, double espace) | — |
| Changement de langue | `LayoutsTest.kt` (AZERTY français, QWERTY anglais et italien, monnaie selon la langue) ; `KeyboardSettingsTest.kt` (langue du téléphone par défaut, au moins une langue) ; `keyboard_settings_test.dart` | — |
| Caractères spéciaux | `LayoutsTest.kt` (chiffre puis accents sur la rangée du haut, ponctuation, pavés numériques) ; `KeyboardStateTest.kt` (panneau des variantes) ; `EmojiCatalogTest.kt` ; `TextStyleTest.kt` | — |
| Utilisation dans les applications tierces | `KeyboardTypingTest` tape dans une autre application (`TypingActivity`) ; `FieldProfileTest.kt` (adresse, URL, nombre, mot de passe, champ incognito) | Google Messages vérifié sur l'émulateur (emoji, sticker) ; WhatsApp, Telegram, Instagram et Gmail sur un vrai téléphone (tâche manuelle 12) |
| Application d'un thème | `catalog_screens_test.dart` (« a free theme is downloaded and applied at once ») ; `app_test.dart` (« a free theme found in Explore is applied ») ; `keyboard_files_test.dart` ; `KeyboardThemeTest.kt` (les 44 thèmes du catalogue) | — |
| Création d'un thème personnel | `studio_screens_test.dart` (« a theme made from a photo is saved, then applied », limite de 3 thèmes) ; `studio_test.dart` | — |
| Téléchargement d'un pack | `content_screens_test.dart` (« a free sticker pack is downloaded ») ; `content_downloader_test.dart` ; `StickerPackTest.kt` | — |
| Achat d'un contenu | `billing_test.dart` (« a simulated purchase grants the theme, which is then downloaded », paiement en attente) ; `app_test.dart` (« a theme bought from the simulated store is unlocked and applied ») ; `billing.test.ts` | Achat réel avec un compte testeur Google Play (tâches manuelles 4, 5 et 14) |
| Restauration des achats | `billing_test.dart` (« purchases come back on a new phone ») ; `subscriptions.test.mjs` (« restoring purchases on a new phone ») | Idem |
| Souscription premium | `billing_test.dart` (« Keyzavia Plus: its benefits and monthly price, then the subscription ») ; `subscriptions.test.mjs` (souscription, renouvellement) ; `07_subscriptions.sql` | Idem |
| Expiration d'un abonnement | `billing_test.dart` (« when Keyzavia Plus is over, the free theme and the default font come back ») ; `subscriptions.test.mjs` (« cancellation », « expiry ») | — |
| Suppression des publicités | `billing_test.dart` (« Keyzavia Plus … removes ads », « ads are removed for good ») | — |
| Déblocage temporaire | `billing_test.dart` (vidéo récompensée) ; `06_billing.sql` (une transaction compte une fois, 3 par 24 h) ; `RightsTest.kt` (« a rewarded video's day ends ») | Vidéo réelle avec les blocs AdMob de production (tâche manuelle 6) |
| Publication d'un thème depuis le back-office | `publication.spec.ts` (« a theme made and published in the back-office is in the app catalog ») | — |

## Tests de résilience (§25)

| Exigence | Tests automatisés | Vérification sur l'émulateur d'entrée de gamme |
|---|---|---|
| Perte de connexion | `catalog_screens_test.dart` (catalogue enregistré affiché avec sa date ; sans copie, bouton Réessayer) ; `content_downloader_test.dart` (« offline, the failure is told apart ») ; `account_test.dart` (modification envoyée au démarrage suivant, suppression refusée hors ligne) | Voir ci-dessous |
| Serveur indisponible | `patient_client_test.dart` : un serveur qui ne répond plus est traité comme une absence de réseau au bout de 30 s, au lieu de bloquer l'app sans fin ; un refus de connexion est déjà traité ainsi | Voir ci-dessous |
| Téléchargement interrompu | `content_downloader_test.dart` (« resumes where it stopped », reprise complète si le serveur ignore la reprise, fichier abîmé refusé) ; `patient_client_test.dart` (« an answer that stops midway fails, after the part that arrived ») | Voir ci-dessous |
| Stockage insuffisant | `content_downloader_test.dart` (« … full phone ») : refus avant téléchargement, message clair | — |
| Redémarrage du smartphone | `LearnedWordsTest.kt` (« words survive a restart ») ; droits signés lus hors ligne (`RightsTest.kt`) ; thèmes et réglages enregistrés en fichiers (`keyboard_files_test.dart`) | Voir ci-dessous |
| Fermeture forcée de l'application | `studio_test.dart` (« leaves out a save cut short ») ; téléchargement dans un dossier temporaire, installé seulement une fois complet et vérifié (`content_downloader_test.dart`) ; fichiers du clavier écrits en entier (`keyboard_files_test.dart`, « survive a damaged file ») | Voir ci-dessous |
| Expiration d'un droit d'accès | `billing_test.dart` (« unlock what they name, until they end », « an old or unreadable token grants nothing ») ; `RightsTest.kt` ; `subscriptions.test.mjs` (« expiry ») | — |
| Mise à jour de l'application | Fichiers des versions précédentes relus : `content_downloader_test.dart` (« a copy saved before content kinds existed »), `catalog_test.dart` ; `KeyboardThemeTest.kt` (version inconnue refusée, valeurs manquantes complétées) | Voir ci-dessous |
| Changement d'orientation | `orientation_test.dart` (l'accueil et 21 écrans, téléphone tenu à l'horizontale, sans débordement) ; `KeyboardView` réduit la hauteur des touches en paysage | Voir ci-dessous |

### Vérifications sur appareil

Faites le 10 décembre 2026 sur l'émulateur `Keyzavia_Entree` (2 cœurs, 2 Go, 720 × 1600), version
de production de l'application de développement, pile Docker lancée. À refaire sur un vrai
téléphone d'entrée de gamme (tâche manuelle 12).

| Scénario | Comment | Résultat |
|---|---|---|
| Perte de connexion | `adb shell cmd connectivity airplane-mode enable`, puis Explorer et le clavier | ✅ « Offline · catalog of … » avec les 40 thèmes enregistrés ; le clavier s'ouvre avec son thème et reçoit du texte |
| Serveur indisponible | Même chemin que la perte de connexion (refus de connexion) ; serveur muet couvert par `patient_client_test.dart` | ✅ par les tests ; `docker compose stop kong` à rejouer sur téléphone |
| Téléchargement interrompu | `adb shell am force-stop` pendant le téléchargement de « Bogolan Earth », puis relance | ✅ aucun thème à moitié installé ; le second téléchargement l'installe et l'applique |
| Redémarrage | `adb reboot` | ✅ Keyzavia reste le clavier choisi, avec son thème, sans réseau ni réglage |
| Mise à jour | `adb install -r` d'une nouvelle version | ✅ accueil non rejoué, thèmes téléchargés gardés, Keyzavia reste le clavier choisi |
| Changement d'orientation | `adb shell settings put system user_rotation 1` | ✅ clavier abaissé et lisible ; app corrigée (voir plus bas) |
| Fermeture forcée | Paramètres › Applications › Keyzavia › Forcer l'arrêt (`am force-stop`) | ⚠️ limite d'Android, voir plus bas |

### Constats et corrections

- **Téléphone à l'horizontale** : la barre de navigation du bas et la bannière publicitaire ne
  laissaient qu'un tiers de l'écran à Explorer. Quand l'écran fait moins de 480 points de haut,
  les cinq sections passent dans une colonne sur le côté (`NavigationRail`) : la zone utile
  double. Testé par `orientation_test.dart`.
- **Écran Créer vide** : il débordait à l'horizontale ; il défile désormais (`EmptyState`).
- **Fermeture forcée** : « Forcer l'arrêt » (ou les « nettoyeurs » de certains fabricants, comme
  Xiaomi) arrête tout le paquet, clavier compris, et Android rebascule alors sur un autre clavier
  (Gboard). C'est une règle du système, la même pour tous les claviers fournis par une
  application ; aucune application ne peut se re-sélectionner seule. Un simple arrêt du processus
  (manque de mémoire, application balayée des récentes sur Android standard) garde Keyzavia.
  À la réouverture, l'Accueil affiche « Termine la configuration de Keyzavia… » et le bouton
  « Configurer », qui ramène au
  choix du clavier. Aucune donnée n'est perdue (thèmes, mots appris, réglages).
