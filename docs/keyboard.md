# Clavier Keyzavia (Android)

Clavier système natif en Kotlin (ADR-002), module Gradle `mobile/android/keyboard`, intégré à
l'application Flutter. Il s'exécute dans son **propre processus** (`:keyboard`) : taper du texte
ne charge jamais Flutter ni le SDK publicitaire de l'application.

## Fonctions (INTAKE §6)

| Fonction | Détail |
|---|---|
| Dispositions | QWERTY (anglais), AZERTY (français), QWERTY italien ; symboles sur 2 pages ; pavés chiffres, téléphone, date |
| Adaptation au champ | e-mail (`@`, sans suggestion), adresse web (`/`), nom de personne (sans correction), chiffres, téléphone ; touche Entrée = action du champ (Suivant, Rechercher, Envoyer…) |
| Champs sensibles | mots de passe et codes : **aucune suggestion, aucun apprentissage, aucun agrandissement de touche** |
| Suggestions | 3 propositions au-dessus des touches ; le mot tapé entre guillemets, la correction en gras |
| Correction automatique | appliquée à l'espace ou à la ponctuation, **annulée par Effacer** ; prudente (ADR-020) |
| Apprentissage | un mot est appris quand l'utilisateur annule une correction (Effacer) ou choisit le mot tapé (entre guillemets) ; 1 000 mots au plus, fichier local exclu des sauvegardes |
| Saisie | majuscule automatique, double espace → point, appui long = accents (é è ê ë…) et chiffres, Maj appui long = verrouillage, Effacer maintenu = répétition, frappe rapide à deux pouces (une touche part dès que la suivante est touchée) |
| Barre d'outils | Emojis, stickers et « Aa » (texte stylisé), seulement dans les champs de texte ordinaires ; thèmes (ouvre l'app sur Explorer), langue (EN → FR → IT), réglages (ouvre l'app sur Profil › Clavier, `keyzavia://app/profile/keyboard`) |
| Emojis | à la place des touches : Favoris, Récents et 9 catégories ; tons de peau par appui long ; recherche tapée avec les lettres ; Effacer supprime un emoji entier ; ABC revient aux lettres (ADR-033, ADR-034) |
| Stickers | Favoris, Récents, un onglet par pack téléchargé (9 au plus) ; insérés en image si le champ l'accepte, sinon envoyés par le partage (ADR-035) |
| Texte stylisé | « Aa » : Gras, Italique, Calligraphie, Bulles, Machine à écrire, Contour, en caractères Unicode ; ce n'est pas une police, certaines apps les affichent mal (ADR-036) |
| Langue | appui long sur Espace = choix du clavier système |
| Thèmes | couleur, dégradé ou image, 8 formes de touches, bordures, ombres, effets d'appui (agrandissement, halo, onde), police, sons, vibrations |
| Accessibilité | chaque touche est annoncée par TalkBack (nœuds virtuels) ; textes en anglais, français, italien |
| Écran | portrait et paysage (touches moins hautes), hauteur réglable (80 % à 130 %), barre de navigation teintée comme le bas du thème |

## Contrat de fichiers entre l'application et le clavier

L'application Flutter écrit, le clavier lit (même UID, stockage interne privé). Tout fichier absent
ou illisible est remplacé par une valeur par défaut : le clavier ne plante jamais à cause d'un
fichier.

| Fichier (`filesDir/keyboard/`) | Contenu |
|---|---|
| `settings.json` | réglages (ci-dessous) |
| `theme/theme.json` + image | thème actif, format unique ADR-005 (`schemaVersion: 1`) ; image référencée par `background.image` |
| `fonts/<slug>.ttf` | police du thème téléchargé, ou police des touches choisie (`keyFont`) ; Inter embarquée sinon |
| `sounds/<id>.wav` | son de touche du thème, ou son choisi (`sound.id`) |
| `favorites.json` | emojis et stickers favoris, choisis dans l'application |
| `stickers/<slug>/` | pack de stickers téléchargé : `<sticker>.png`, `thumbnail.png`, `package.json` (écrit en dernier) ; `.staging` = téléchargement en cours, ignoré |
| `theme/license.json` | seulement pour un thème qui demande un droit : `{"kind": "theme", "slug", "access": "premium" \| "purchase"}` (ADR-044) |
| `fallback/` | le thème gratuit que ce thème a remplacé (mêmes fichiers que `theme/`), affiché quand le droit manque ou a expiré |
| `rights.jwt` | droits de l'utilisateur signés par le serveur (ES256, 30 jours) ; le clavier vérifie la signature avec la clé publique du manifeste (`com.keyzavia.RIGHTS_PUBLIC_KEY`), l'échéance du jeton et celle du droit, sans réseau |

```json
{
  "languages": ["fr", "en"],
  "heightScale": 1.0,
  "sound": { "enabled": false, "volume": 0.5, "id": "soft-click" },
  "keyFont": "comfortaa",
  "vibration": { "enabled": true, "intensity": 0.5 },
  "suggestions": true,
  "autocorrect": true,
  "autoCapitalize": true,
  "doubleSpacePeriod": true,
  "learning": true
}
```

Sans `settings.json`, la langue de l'appareil passe en premier (anglais sinon). L'application
n'écrit ce fichier qu'au premier changement dans Profil › Clavier : avant, le clavier garde ses
valeurs par défaut. `intensity` est absent tant que l'utilisateur n'a pas réglé la vibration. `sound.id` et `keyFont`
sont absents tant que l'utilisateur garde le son et la police du thème ; présents, ils passent avant
ceux du thème (ADR-036).

```json
{ "emojis": ["😂", "❤️"], "stickers": ["keyzavia-moods/laugh"] }
```

`favorites.json` : le plus récent en premier ; un sticker est nommé `<pack>/<sticker>` et n'est
montré que si son pack est encore sur le téléphone. Un pack de stickers est lu seulement si son
`package.json` existe, porte `"kind": "sticker_pack"` et le même `slug` que son dossier ; seuls
les fichiers `.png` aux noms simples (`a-z`, `0-9`, tirets) sont montrés. Un pack marqué
`"access": "premium"` (ou `"purchase"`) n'est proposé que si `rights.jwt` en donne le droit
(Keyzavia Plus ou achat du pack), comme pour un thème (ADR-044, ADR-048).
Sans thème, le clavier suit le mode clair ou sombre du système
(`assets/keyboard/default-light|dark.json`). Le clavier relit un fichier seulement si sa date de
modification a changé.

L'application écrit chaque fichier dans un fichier temporaire puis le renomme, et `theme.json` en
dernier : le clavier ne lit jamais un thème à moitié copié. Les thèmes inclus dans l'application
(ADR-023) viennent de `mobile/assets/starter-themes` ; « Mes thèmes » ou l'onboarding les copient
dans `theme/` (avec l'image et le son). Un thème téléchargé (ADR-027) est copié depuis
`files/themes/<slug>/` : son fond dans `theme/`, son son dans `sounds/`, sa police dans `fonts/`.
Un thème créé dans le Studio (ADR-038) est copié depuis `files/studio/<id>/` : `theme.json` est
écrit par l'application, `background.jpg` copié s'il a une photo. Après chaque copie, l'image, le
son et la police du thème précédent sont supprimés. Revenir au
thème « Automatique » (ou supprimer le thème appliqué) vide `theme/`, `sounds/` et `fonts/`.

Données propres au clavier, dans `noBackupFilesDir/keyboard/` (exclu des sauvegardes) : mots appris
(`learned-words.txt`), 32 derniers emojis (`recent-emojis.txt`) et stickers (`recent-stickers.txt`)
envoyés ; langue courante dans les préférences `kz_keyboard_state`. Les emojis viennent des
ressources Flutter de l'APK (`assets/emoji/`, `npm run emoji`, ADR-033).

Un sticker est prêté à l'application qui le reçoit par le `FileProvider` du clavier
(`<applicationId>.stickers`, non exporté, limité à `keyboard/stickers/`), en lecture seule et pour
ce seul fichier.

### Pont avec Android (`MethodChannel` `keyzavia/keyboard`)

L'application Flutter (`lib/core/platform/keyboard_bridge.dart`) demande à Android, via
`KeyboardChannel.kt` :

| Méthode | Rôle |
|---|---|
| `status` | clavier activé dans les paramètres ? choisi comme clavier actuel ? (relu à chaque retour dans l'app : l'onboarding avance tout seul) |
| `openSettings` | ouvre directement l'écran système « Clavier à l'écran » |
| `showPicker` | ouvre le sélecteur de clavier du système |
| `info` | dossier partagé, version de l'app, présence d'un vibreur (sinon les réglages de vibration sont masqués) |
| `forgetLearnedWords` | efface les mots appris et les emojis et stickers récents ; le clavier relit ces fichiers à chaque ouverture et avant chaque ajout, il ne réécrit donc jamais ce qui a été effacé |
| `playSound` | fait écouter un son de touche dans l'écran Sons (lecteur de l'application, pas du clavier) |
| `hasGlyphs` | dit quels emojis la police du téléphone sait dessiner ; les autres sont masqués, comme dans le clavier |
| `dictionaryLicense` | avis et licence Apache 2.0 des dictionnaires, affichés dans À propos › Licences |
| `pickPhoto` | Studio : ouvre le sélecteur de photos d'Android (sans permission), copie la photo choisie réduite à 2 048 px et redressée ; rend sa taille, rien si l'utilisateur ferme le sélecteur |
| `cropPhoto` | Studio : découpe une partie de la photo et l'agrandit ou la réduit à la taille du clavier (JPEG) |
| `renderTheme` | Studio : dessine un thème avec la vue du clavier et l'enregistre en PNG de 540 px de large |

Le Studio affiche aussi la vue du clavier dans l'application (`PlatformView`
`keyzavia/keyboard_preview`, `KeyboardPreview.kt`) : même dessin, mêmes sons et vibrations
(`KeyFeedback`) que le clavier, pour un thème qui n'est pas encore appliqué. Les lettres touchées
reviennent à l'application par le canal `keyzavia/keyboard_preview/<id>` pour être affichées
au-dessus ; elles ne sont jamais enregistrées.

Android affiche deux messages quand on active un clavier tiers : un avertissement (« ce clavier
peut recueillir le texte saisi ») puis une note sur le redémarrage (le clavier ne démarre qu'après
le premier déverrouillage). L'étape 3 de l'onboarding demande donc de « confirmer les messages
d'Android ».

## Confidentialité (INTAKE §19)

- Le clavier **n'enregistre jamais** les frappes, les mots de passe, les conversations ni le
  presse-papiers, et **n'envoie rien** : aucun accès réseau, aucun journal (`Log`) du texte saisi.
- Les suggestions sont calculées sur l'appareil avec des dictionnaires embarqués.
- Seuls sont conservés, sur l'appareil, les mots appris et les emojis et stickers récents (hors
  champs sensibles et hors navigation privée — drapeau `IME_FLAG_NO_PERSONALIZED_LEARNING`) ;
  l'utilisateur peut couper l'apprentissage et tout effacer (ADR-034). La recherche d'emojis reste
  en mémoire.
- Emojis, stickers et texte stylisé ne sont jamais proposés dans un mot de passe ou un code.
- Les photos du Studio restent dans les fichiers privés de l'application ; elle n'est pas
  sauvegardée sur Google Drive (`allowBackup="false"`, ADR-038).
- Garanties vérifiées par `PrivacyTest` à chaque build : aucune API réseau, de journalisation, de
  presse-papiers ou de télémétrie dans le code du clavier ; aucune permission Internet dans son
  manifeste ; seules les dépendances `androidx.core` et `androidx.customview` sont autorisées.
- Le clavier n'affiche jamais de publicité (ADR-047) et ne contacte pas le serveur pour vérifier
  un droit : il lit le jeton signé `rights.jwt` (ADR-044).
- **Limite honnête** : Android accorde les permissions par application, pas par processus.
  L'application Keyzavia ayant besoin d'Internet (catalogue, publicités), le processus du clavier
  pourrait techniquement y accéder. La garantie repose donc sur le code (vérifié par `PrivacyTest`
  et la revue) et sur la séparation des processus, pas sur une interdiction du système.

## Tests

| Commande (dans `mobile/android`) | Ce qui est vérifié |
|---|---|
| `gradlew :keyboard:testDebugUnitTest` | 87 tests JVM : dispositions, profils de champ, majuscules, moteur de frappe (correction, annulation, double espace), suggestions sur les vrais dictionnaires, mots appris et récents (dont leur effacement par l'app), emojis (catégories, tons, recherche), texte stylisé, favoris, packs de stickers (dont leur accès premium), les 44 thèmes du catalogue, réglages, géométrie, droits signés (signature, falsification, échéance), confidentialité |
| `gradlew :keyboard:connectedDebugAndroidTest` | 4 tests sur émulateur ou téléphone, avec de vrais appuis sur les touches : correction dans un champ texte ; ni suggestion ni correction dans un champ mot de passe ; ouverture du clavier aussi rapide que le clavier du système ; un appui (suggestions et dessin compris) sous 16 ms avec le thème le plus lourd |

## Performances mesurées (H17)

Mesures à jour, méthode (`npm run perf`) et profil d'entrée de gamme : [`docs/performance.md`](performance.md).
Le tableau ci-dessous date de l'Inc-3.

Émulateur Pixel, Android 13, x86_64, le 2026-12-09. Le clavier Google (Gboard) sert de référence
sur le même appareil.

| Mesure | Keyzavia | Gboard | Objectif H17 |
|---|---|---|---|
| Ouverture (médiane, de l'appui sur le champ à l'apparition du clavier) | 822 à 955 ms | 845 à 878 ms | < 300 ms |
| Mémoire, version optimisée (release), thème avec image | 44 à 47 Mo | 173 Mo | < 60 Mo |
| Mémoire, version de développement (debug) | 58 à 77 Mo | — | — |

- L'ouverture est aussi rapide que Gboard : sur cet émulateur lent, le temps est celui du
  système. Les 300 ms restent à confirmer sur un vrai téléphone d'entrée de gamme
  (`docs/manual-tasks.md`). Le test instrumenté échoue si Keyzavia devient plus de 20 % plus lent
  que le clavier du système.
- Mémoire : le dictionnaire (≈ 8 Mo pour le français) est lu en deux passes vers des tableaux de
  taille exacte ; l'image de fond n'est jamais décodée plus large que l'écran (≈ 3 Mo).
- La version de développement pèse plus lourd (code non optimisé, outils de débogage) : elle ne
  sert pas de référence.

Écran de test manuel (après `connectedDebugAndroidTest` ou `installDebugAndroidTest`) :

```powershell
adb shell am start -n com.keyzavia.keyboard.test/com.keyzavia.keyboard.TypingActivity
```

Activer le clavier de l'application de développement :

```powershell
adb shell ime enable com.keyzavia.app.dev/com.keyzavia.keyboard.KeyzaviaInputMethodService
adb shell ime set com.keyzavia.app.dev/com.keyzavia.keyboard.KeyzaviaInputMethodService
```
