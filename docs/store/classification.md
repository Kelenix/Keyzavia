# Classification et déclarations — Keyzavia

> Réponses pour la page « Contenu de l'application » de la Play Console (Règles et programmes).
> État au 10 décembre 2026, version `1.0.0`. Les libellés des questions de Google changent
> parfois : les réponses ci-dessous suivent le sens de chaque question.

## 1. Classification du contenu (questionnaire IARC)

### 1.1 Avant de commencer

- **Adresse e-mail** demandée par l'IARC : l'adresse de contact,
  `lionelkelenix@gmail.com` (tâche manuelle 11). Le certificat de classification y arrive.
- **Catégorie** : « Utilitaire, productivité, communication ou autre » (en anglais : *Utility,
  Productivity, Communication, or Other*). Keyzavia n'est ni un jeu, ni un réseau social, ni un
  service de contenus en streaming.

### 1.2 Réponses

| Thème de la question | Réponse | Pourquoi |
|---|---|---|
| Violence (réaliste, fantastique, sang) | **Non** | Thèmes, polices, sons et stickers décoratifs (INTAKE §8.1) |
| Contenu qui peut effrayer (horreur, peur) | **Non** | Voir la vigilance ci-dessous pour les thèmes d'Halloween |
| Sexualité, nudité | **Non** | Catégorie « Love » : cœurs et roses seulement (INTAKE §8.1) |
| Langage grossier | **Non** | Aucun texte grossier dans l'app. Le texte tapé par l'utilisateur ne fait pas partie du contenu de l'app |
| Drogues, alcool, tabac | **Non** | — |
| Humour grossier | **Non** | — |
| Jeux d'argent, réels ou simulés | **Non** | Aucun tirage au sort, aucune loterie. La vidéo récompensée donne un thème précis, choisi d'avance (ADR-046) |
| Les utilisateurs peuvent-ils échanger ou communiquer entre eux **dans l'app** ? | **Non** | Pas de messagerie, pas de profil public, pas de partage de thèmes entre utilisateurs. Un sticker part dans **une autre app** choisie par l'utilisateur (ADR-035) |
| L'app partage-t-elle la position de l'utilisateur avec d'autres ? | **Non** | Aucune permission de localisation |
| L'app permet-elle d'acheter des biens numériques ? | **Oui** | Thèmes, packs, « Supprimer les publicités », abonnement Keyzavia Plus (Google Play Billing) |
| Accès libre à Internet (navigateur, moteur de recherche) ? | **Non** | Les liens des notifications n'ouvrent que des écrans de l'app (ADR-056). Seules deux pages précises s'ouvrent hors de l'app : la politique de confidentialité et la page des abonnements de Google Play (`KeyboardChannel.kt`) |
| Contenu généré par les utilisateurs et visible par d'autres ? | **Non** | Les thèmes du Studio restent sur le téléphone (ADR-038) |
| Symboles haineux ou extrémistes | **Non** | — |

**Questionnaire rempli le 2026-12-11.** Google pose en plus une question absente du tableau :
« l'app présente-t-elle des contenus qui ne sont pas dans le téléchargement initial ? ». Réponse
**Oui** (catalogue de thèmes et stickers servis par le serveur), puis **Non** aux questions sur ce
contenu (violence, sexualité, langage, substances), **Non** aux achats aléatoires (boîtes à butin),
aux prix en argent, et à « produit d'actualités ou éducatif ».

**Résultat obtenu** : ESRB « Everyone », PEGI 3, USK 0, IARC 3+, Russie 3+, Corée du Sud 3+,
**Brésil 14 ans** (règle du Brésil pour les apps avec du contenu en ligne), mention « Achats
intégrés » partout.

**Résultat attendu (indicatif, c'est l'IARC qui décide)** : la classe la plus basse (PEGI 3,
USK 0, ESRB « Everyone », IARC 3+), avec la mention « Achats intégrés ». Google affiche en plus
« Contient des annonces » d'après la déclaration du § 3.

**Vigilance** : le catalogue de lancement (ADR-061) contient « Fête d'Halloween » : citrouilles,
chauves-souris et pleine lune dessinées, sans sang ni image effrayante. La réponse « Non » tient.
Il faudra refaire le questionnaire si un thème plus sombre est publié.

## 2. Public cible et contenu

| Question | Réponse | Pourquoi |
|---|---|---|
| Tranches d'âge visées | **13 à 15 ans, 16 à 17 ans, 18 ans et plus** | Public déclaré 13 ans et plus (ADR-015, décision Q3) ; `privacy.html` § 7 |
| Tranches de moins de 13 ans | **Ne pas cocher** | Sinon le programme Familles s'applique (règles strictes sur les publicités et les SDK) |
| La fiche pourrait-elle attirer des enfants sans le vouloir ? | **Non** | Fiche et visuels orientés adolescents et adultes (personnalisation, vie privée, abonnement). Vigilance : les catégories « Kawaii » et « Animals » existent ; ne pas mettre d'images enfantines dans l'icône, l'image de présentation ni les premières captures |

Conséquences déjà en place dans le code (`ads_providers.dart`, ADR-015, ADR-024, ADR-047) :

- l'âge est demandé à l'accueil de première utilisation (« moins de 18 ans » ou « 18 ans et
  plus ») ;
- avant 18 ans : publicités non personnalisées, traitement « adolescent » demandé au SDK, aucune
  statistique d'usage ;
- pour tous : publicités limitées à la classe « T » (adolescents) au plus
  (`MaxAdContentRating.t`).

## 3. Annonces

| Question | Réponse |
|---|---|
| L'app contient-elle des annonces ? | **Oui** |

Détail (ADR-047, INTAKE §13) :

- bannière en bas d'Explorer ; annonce native dans la galerie de stickers (étiquetée
  « Publicité ») ; interstitiel en quittant la page d'un thème, au plus un toutes les 4 minutes ;
  vidéo récompensée seulement à la demande ;
- **jamais dans le clavier** : il tourne dans un processus séparé, sans réseau ni SDK
  publicitaire ;
- aucune publicité pour un abonné Keyzavia Plus ni après l'achat « Supprimer les publicités » :
  le SDK n'est même pas démarré.

## 4. Identifiant publicitaire

| Question | Réponse |
|---|---|
| L'app utilise-t-elle un identifiant publicitaire ? | **Oui** |
| Finalités | **Publicité ou marketing**, **Statistiques**, **Prévention des fraudes, sécurité et conformité** |

Pourquoi :

- la permission `com.google.android.gms.permission.AD_ID` est dans l'APK de production. Elle est
  ajoutée par le SDK Google Mobile Ads (`play-services-ads-api` 25.5.0, rapport de fusion du
  manifeste `mobile/build/app/outputs/logs/manifest-merger-prod-release-report.txt`) ;
- le code de Keyzavia ne lit jamais cet identifiant : seul le SDK s'en sert, pour les finalités
  que Google donne pour son SDK (publicité, statistiques, prévention des fraudes) ;
- pour un mineur, l'app demande des annonces non personnalisées (§ 2).

La réponse doit rester cohérente avec le formulaire « Sécurité des données »
(`securite-des-donnees.md`, § 4.10).

## 5. Permissions et leur justification

Liste exacte de l'APK de production, lue dans le manifeste fusionné
`mobile/build/app/intermediates/merged_manifests/prodRelease/processProdReleaseManifest/AndroidManifest.xml`
et dans le rapport de fusion. Aucune ne demande de formulaire de déclaration dans la Play
Console.

| Permission | Ajoutée par | À quoi elle sert | Demandée à l'utilisateur ? |
|---|---|---|---|
| `INTERNET` | l'app (`app/src/main/AndroidManifest.xml`) | Catalogue, téléchargements, compte, vérification des achats, publicités. Le code du clavier n'en fait aucun usage (`PrivacyTest`) | Non (permission normale) |
| `ACCESS_NETWORK_STATE` | SDK Google Mobile Ads (aussi déclarée par WorkManager) | Savoir si le réseau est disponible : publicités, et vérification des nouveautés seulement avec réseau (ADR-056) | Non |
| `POST_NOTIFICATIONS` | l'app | Alertes de nouveautés. Demandée **seulement** quand l'utilisateur active « Me prévenir des nouveautés » (désactivé par défaut) ; un refus est respecté (ADR-056) | Oui, sur Android 13 et plus |
| `VIBRATE` | module clavier | Vibration à l'appui des touches (INTAKE §6.1) | Non |
| `com.google.android.gms.permission.AD_ID` | SDK Google Mobile Ads | Identifiant publicitaire (§ 4) | Non |
| `ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_TOPICS` | SDK Google Mobile Ads | Services publicitaires d'Android (Privacy Sandbox) utilisés par le SDK | Non |
| `com.android.vending.BILLING` | Google Play Billing Library 8.0.0 | Achats et abonnement | Non |
| `WAKE_LOCK` | SDK de mesure de Google (`play-services-measurement-sdk-api`, venu avec le SDK publicitaire) ; aussi déclarée par WorkManager | Garder le processeur éveillé pendant une tâche courte | Non |
| `FOREGROUND_SERVICE` | WorkManager 2.10.0 | Réservée par la bibliothèque aux longues tâches. Keyzavia n'en lance aucune : la vérification des nouveautés est une tâche courte (`NewsWorker.kt`). Aucun type de service de premier plan n'est déclaré, donc pas de déclaration « services de premier plan » | Non |
| `BIND_INPUT_METHOD` | protège le service du clavier (`keyboard/src/main/AndroidManifest.xml`) | Seul Android peut se lier au clavier. Ce n'est pas une permission demandée par l'app | L'utilisateur active lui-même le clavier dans les réglages d'Android |
| `com.keyzavia.app.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | `androidx.core` | Permission interne à l'app (niveau « signature ») | Non |

**Jamais demandées** : localisation, contacts, appareil photo, micro, stockage ou photos (le
Studio utilise le sélecteur de photos d'Android, qui ne donne accès qu'à la photo choisie,
ADR-038), liste des applis installées, accessibilité, alarmes exactes, SMS, appels.

**À vérifier sur un téléphone** : le SDK publicitaire retire `RECEIVE_BOOT_COMPLETED`, que
WorkManager déclare (rapport de fusion : « REJECTED from work-runtime »). Après un redémarrage
du téléphone, la vérification des nouveautés pourrait ne reprendre qu'à la prochaine ouverture
de l'app.

## 6. Paragraphe pour un clavier : ce que devient le texte tapé

La Play Console n'a pas, à notre connaissance au 10 décembre 2026, de formulaire propre aux
claviers. La règle de Google sur les données des utilisateurs demande d'être clair sur ce que
l'app fait des données sensibles. Pour un clavier, la donnée sensible est le texte tapé. Ce
paragraphe est à utiliser :

- dans la description de la fiche (sa version courte y est déjà, rubrique « Ta vie privée
  d'abord », `fiche.md`) ;
- en réponse à une question d'un examinateur Google ;
- il reprend ce que disent déjà l'accueil de première utilisation (écran « Ta vie privée
  d'abord ») et la politique de confidentialité (§ 2).

Comme Keyzavia ne collecte pas le texte tapé, aucun écran de consentement en plus n'est
nécessaire.

**Français**

> Keyzavia est un clavier Android. Quand tu l'actives, Android affiche, comme pour tout clavier,
> un avertissement : un clavier pourrait recueillir tout ce que tu tapes, y compris tes mots de
> passe et tes numéros de carte. Keyzavia ne le fait pas. Le clavier tourne dans un processus à
> part qui ne se connecte jamais à Internet. Il n'envoie rien, ne garde ni tes messages, ni tes
> mots de passe, ni ton presse-papiers, et n'écrit rien de ce que tu tapes dans les journaux du
> téléphone. Les suggestions et la correction sont calculées sur ton téléphone. Seuls les mots
> qu'il apprend et tes emojis et stickers récents restent sur ton téléphone, hors de toute
> sauvegarde en ligne. Dans un champ de mot de passe ou en navigation privée, il n'apprend rien.
> Tu peux couper l'apprentissage et tout effacer dans Profil › Confidentialité.

**English**

> Keyzavia is an Android keyboard. When you turn it on, Android shows the same warning as for
> any keyboard: a keyboard could collect everything you type, including passwords and card
> numbers. Keyzavia does not. The keyboard runs in a separate process that never connects to the
> Internet. It sends nothing, never keeps your messages, passwords or clipboard, and writes
> nothing you type to the phone's logs. Suggestions and corrections are computed on your phone.
> Only the words it learns and your recent emojis and stickers stay on your phone, outside any
> online backup. In a password field or in private browsing, it learns nothing. You can turn
> learning off and erase everything in Profile › Privacy.

**Italiano**

> Keyzavia è una tastiera Android. Quando la attivi, Android mostra lo stesso avviso previsto per
> ogni tastiera: una tastiera potrebbe raccogliere tutto ciò che scrivi, comprese password e
> numeri di carta. Keyzavia non lo fa. La tastiera funziona in un processo separato che non si
> collega mai a Internet. Non invia nulla, non conserva i tuoi messaggi, le password né gli
> appunti e non scrive nulla di ciò che digiti nei registri del telefono. Suggerimenti e
> correzioni sono calcolati sul telefono. Solo le parole che impara e le tue emoji e i tuoi
> sticker recenti restano sul telefono, fuori da ogni backup online. In un campo password o
> nella navigazione privata non impara nulla. Puoi disattivare l'apprendimento e cancellare
> tutto in Profilo › Privacy.

Preuves : `docs/keyboard.md` § Confidentialité ; `PrivacyTest.kt` ; ADR-031, ADR-034, ADR-038 ;
textes `privacyAndroidWarning`, `faqWarningA`, `faqPrivacyA` de l'app ; écran Confidentialité
(`privacy_screen.dart`, bouton `forgetWords`).

## 7. Accès à l'application (pour l'examen de Google)

| Question | Réponse |
|---|---|
| Certaines parties de l'application sont-elles soumises à des restrictions ? | **Oui**, avec les identifiants du compte examinateur (ADR-062) |

Pourquoi « Oui » (libellé changé par Google, constaté le 2026-12-11) : « Non » ne vaut plus que
si aucun contenu ne demande de paiement, et Keyzavia vend des thèmes et un abonnement. Google
demande alors des identifiants qui ouvrent tout, contenus payants compris, et refuse
d'enregistrer sans la déclaration qui le confirme.

À saisir dans « Ajouter des détails d'accès » :

| Champ | Valeur |
|---|---|
| Nom | `Reviewer account - full access` |
| Nom d'utilisateur | l'adresse du compte examinateur (tâche manuelle 16) |
| Mot de passe | le code fixe de 12 chiffres (tâche manuelle 16), saisi par l'utilisateur |
| Autres informations | le texte ci-dessous |
| Déclaration « accès complet, contenus payants compris » | cochée, après l'accord de l'utilisateur |

```text
The app works without an account. To see all paid content: open Profile > Account, enter the
email above, tap "Get a code", then type the password above as the code (no email needs to be
read). This account has Keyzavia Plus and every paid theme unlocked. To type with Keyzavia:
follow the in-app onboarding, enable Keyzavia in the Android keyboard settings, then select it
as the input method.
```

Le chemin exact dans l'app (« Profile > Account », « Get a code ») est à relire sur le `.aab`
envoyé avant d'enregistrer.

## 8. Autres déclarations de la même page

| Déclaration | Réponse |
|---|---|
| Politique de confidentialité | `https://keyzavia.kelenix.com/privacy.html` |
| Application d'actualités | **Non** (la boîte de réception ne donne que les nouveautés de l'app) |
| Application gouvernementale | **Non** |
| Fonctionnalités financières | **Aucune** (les achats intégrés ne comptent pas) |
| Applications de santé | **Non** |
| Sécurité des données | Voir `securite-des-donnees.md` |
