# Formulaire « Sécurité des données » — Keyzavia

> Réponses à copier dans la Play Console (Règles et programmes › Contenu de l'application ›
> Sécurité des données). État au 10 décembre 2026, version `1.0.0`.
>
> Base : le code du dépôt, `web/public/privacy.html`, `docs/security-review.md`,
> `DECISION_LOG.md` (ADR-052 à ADR-056 surtout) et la page de Google sur le SDK publicitaire
> (« Google Play data disclosure », SDK Google Mobile Ads, mise à jour du 8 décembre 2026).
> Quand une réponse demande un choix, le fichier le dit.

## 1. Ce que Google appelle « collecter » et « partager »

- **Collecter** : une donnée quitte le téléphone (vers le serveur de Keyzavia ou vers un SDK
  intégré à l'app). Ce qui reste sur le téléphone n'est **pas** collecté et ne se déclare pas.
- **Partager** : une donnée part chez un tiers qui l'utilise pour lui-même. Un prestataire qui
  travaille **pour** Keyzavia (hébergeur, service d'envoi d'e-mails) n'est pas un partage.
- Ce que collecte un SDK intégré (AdMob, Google Play Billing) compte comme collecté par l'app.

## 2. Ce qui ne quitte jamais le téléphone (rien à déclarer)

| Donnée | Pourquoi elle reste sur le téléphone | Preuve |
|---|---|---|
| Texte tapé au clavier, mots de passe, messages | Le clavier tourne dans son propre processus, sans réseau ni journal | `docs/keyboard.md` § Confidentialité ; `PrivacyTest.kt` ; ADR-031 |
| Presse-papiers | Jamais lu par le clavier | `PrivacyTest.kt` (« never … reads the clipboard ») |
| Mots appris, emojis et stickers récents | Fichiers dans `noBackupFilesDir/keyboard/`, exclus des sauvegardes ; jamais synchronisés | ADR-034, ADR-055 |
| Recherche d'emojis et recherche dans le catalogue | Faites en mémoire sur le téléphone, jamais envoyées | ADR-025, ADR-034 |
| Photos et thèmes de Keyzavia Studio | Fichiers privés de l'app, `allowBackup="false"`, aucun code réseau dans le Studio | ADR-038 |
| Favoris d'emojis et de stickers | Fichier `favorites.json` du clavier | ADR-034, ADR-055 |
| Choix publicitaires (formulaire Google UMP) | Gardés par le SDK sur le téléphone ; le serveur de Keyzavia ne les reçoit pas | `ads_providers.dart` |

## 3. Questions générales du formulaire

| Question de la Play Console | Réponse | Justification |
|---|---|---|
| L'app collecte-t-elle ou partage-t-elle des données des types demandés ? | **Oui** | Voir § 4 |
| Toutes les données collectées sont-elles chiffrées en transit ? | **Oui** | Version de production : HTTPS seulement (`android/app/src/main/res/xml/network_security_config.xml`, `cleartextTrafficPermitted="false"`) ; le SDK AdMob chiffre en TLS (page de Google) ; Google Play Billing passe par l'app Play Store |
| Comment créer un compte dans l'app ? | **Nom d'utilisateur et autre méthode d'authentification** (adresse e-mail + code à usage unique) | ADR-052 : code à 6 chiffres valable 10 minutes, ni mot de passe ni lien. Le compte est facultatif. |
| Lien pour demander la suppression du compte | `https://keyzavia.kelenix.com/delete-account.html` | Fichier `web/public/delete-account.html`, ADR-054. **Ne marche qu'avec l'envoi d'e-mails en production** (tâche manuelle 10) : la page envoie un code. |
| Les utilisateurs peuvent-ils demander la suppression de leurs données ? | **Oui** | Dans l'app : Profil › Compte › « Supprimer mon compte », ou « Supprimer mes données » sans compte. Sur le web : page ci-dessus. |
| Suppression d'une partie des données sans supprimer le compte (question facultative) | **Non** (conseillé) | « Supprimer mes données » efface tout l'utilisateur anonyme. Couper les statistiques arrête l'envoi, mais n'efface pas les événements déjà reçus. |
| Validation indépendante de la sécurité (MASA) | **Non** | Aucun audit externe réalisé |
| Engagement Programme Familles | Sans objet | Public 13 ans et plus (ADR-015) |

## 4. Type de donnée par type de donnée

Légende des finalités (libellés de la Play Console) : **Fonctionnalité** = Fonctionnalité de
l'application ; **Statistiques** ; **Publicité** = Publicité ou marketing ; **Fraude** =
Prévention des fraudes, sécurité et conformité ; **Compte** = Gestion du compte.

« Éphémère » : **Non** pour toutes les données ci-dessous (elles sont gardées un temps).

### 4.1 Tableau récapitulatif

| Catégorie › type Play | Collectée | Partagée | Facultative | Finalités | Chiffrée en transit | Suppression possible |
|---|---|---|---|---|---|---|
| Position › Position approximative | Oui (SDK AdMob) | **Oui** (Google) | Non | Publicité, Statistiques, Fraude | Oui | Non par Keyzavia (données de Google) |
| Infos personnelles › Adresse e-mail | Oui | Non | **Oui** | Fonctionnalité, Compte | Oui | Oui |
| Infos personnelles › ID utilisateur | Oui | Non (voir 4.3) | Non | Fonctionnalité, Compte, Fraude | Oui | Oui |
| Infos personnelles › Autres infos (tranche d'âge) | Oui | Non (voir 4.4) | Non | Fonctionnalité, Fraude (conformité) | Oui | Oui |
| Infos financières › Historique des achats | Oui | Non | **Oui** | Fonctionnalité, Compte, Fraude, Statistiques | Oui | En partie (gardé sans lien avec la personne) |
| Activité › Interactions avec l'application | Oui | **Oui** (AdMob) | Non | Statistiques, Fonctionnalité, Publicité, Fraude | Oui | Oui pour Keyzavia ; non pour la part AdMob |
| Activité › Autres actions | Oui | Non | Non | Fonctionnalité, Compte, Fraude (preuve du consentement) | Oui | Oui |
| Infos et performances › Journaux de plantage | Oui (SDK AdMob) | **Oui** (Google) | Non | Statistiques, Publicité, Fraude | Oui | Non par Keyzavia |
| Infos et performances › Diagnostics | Oui (SDK AdMob) | **Oui** (Google) | Non | Statistiques, Publicité, Fraude | Oui | Non par Keyzavia |
| Infos et performances › Autres données de performances | Oui | Non | Non | Statistiques, Fonctionnalité | Oui | Oui |
| Identifiants de l'appareil ou autres | Oui | **Oui** (AdMob) | Non | Fonctionnalité, Statistiques, Publicité, Fraude | Oui | Oui pour l'identifiant d'installation ; identifiant publicitaire réinitialisable dans Android |

Pour la Play Console, une donnée est « partagée » pour les finalités de Google : Publicité,
Statistiques, Fraude (page « Google Play data disclosure » du SDK).

### 4.2 Position approximative

- **Quoi** : le SDK Google Mobile Ads lit l'adresse IP du téléphone, qui « peut servir à estimer
  la position générale de l'appareil » (page de Google).
- **Keyzavia** ne demande aucune permission de localisation et ne calcule aucune position.
- **Facultative : Non** : un utilisateur gratuit voit des publicités. Seuls Keyzavia Plus et
  « Supprimer les publicités » empêchent le démarrage du SDK (ADR-047).

### 4.3 Adresse e-mail et ID utilisateur

**Adresse e-mail**
- Seulement si l'utilisateur crée un compte (Profil › Compte). Gardée par le service
  d'authentification jusqu'à la suppression du compte.
- Avec elle part la langue de l'app (`locale`), pour écrire l'e-mail du code dans la bonne langue.
- Envoyée au service d'envoi d'e-mails (SMTP, pas encore choisi, tâche manuelle 10) : prestataire
  de Keyzavia, donc **pas un partage**.
- Source : `mobile/lib/features/account/data/account_api.dart` (`requestCode`).

**ID utilisateur**
- L'identifiant du compte sur le serveur de Keyzavia : créé automatiquement (session anonyme,
  ADR-006), puis le même si l'utilisateur ajoute un e-mail. Il relie favoris, réglages, droits
  et achats. **Facultative : Non.**
- Deux envois à Google, dans un but précis :
  - l'**empreinte SHA-256** de cet identifiant est donnée à Google Play au moment d'un achat
    (`applicationUserName`), pour la lutte contre la fraude (`billing_api.dart`, `accountId`) ;
  - l'identifiant est donné au SDK AdMob avec une vidéo récompensée ; AdMob le renvoie au serveur
    de Keyzavia pour prouver que la vidéo a été vue (vérification « SSV », ADR-046,
    `ads_providers.dart`).
- **Choix à faire** : ces deux envois servent au service rendu à Keyzavia (paiement, preuve de la
  récompense). Nous les classons en **non partagés** (prestataire). Si tu préfères la prudence,
  coche « Partagée » avec la finalité **Fraude** : c'est sans conséquence pour l'utilisateur.

### 4.4 Autres infos personnelles : la tranche d'âge

- « Moins de 18 ans » ou « 18 ans et plus », sans date de naissance (ADR-015). La question est
  obligatoire pour finir l'accueil de première utilisation (`onboarding_screen.dart`). Elle est
  envoyée au serveur (`profiles.age_range`, ADR-055).
- Elle sert à couper les statistiques et la publicité personnalisée avant 18 ans (le serveur le
  vérifie aussi, `record_events`).
- Pour un mineur, l'app demande au SDK publicitaire des annonces non personnalisées et le
  traitement « adolescent » (`tagForUnderAgeOfConsent`, `AgeRestrictedTreatment.teen`). Ce
  signal sert à respecter la loi : nous le classons en **non partagé**.

### 4.5 Historique des achats

- **Quoi** (serveur Keyzavia, tables `purchases`, `subscriptions`, `subscription_events`) :
  produit, date, état, numéro de commande Google, prix et devise quand Google les donne. Le jeton
  d'achat n'est jamais gardé, seulement son empreinte SHA-256.
- Les coordonnées bancaires restent chez Google Play : l'app ne les voit jamais. Ne **pas**
  déclarer « Infos de paiement ».
- **Facultative : Oui** (seulement après un achat).
- **Suppression** : à la suppression du compte, les achats restent pour la comptabilité, **sans
  personne rattachée** (`user_id … on delete set null`, ADR-054).
- La bibliothèque Google Play Billing correspond à ce type (guide Android « Declare your app's
  data use »).

### 4.6 Interactions avec l'application

Quatre sources :

1. **Compteurs d'activité de l'installation**, sans consentement (intérêt légitime) : premier et
   dernier jour d'utilisation, date d'activation du clavier (`record_activity`, table `devices`,
   ADR-053).
2. **Statistiques consenties**, seulement pour un adulte qui les a activées : `app_opened`,
   `theme_viewed` et `theme_applied` (avec l'identifiant du thème), `paywall_viewed`,
   `purchase_started` (avec l'identifiant du produit). Jamais de texte. Effacées après 13 mois
   (`purge-old-statistics`). Sources : `statistics.dart`, `record_events`.
3. **Historique des téléchargements** (quel contenu, quand), lié au compte : table `downloads`,
   fonction `content-download` ; **vidéos récompensées** vérifiées (identifiant de transaction
   AdMob, thème, dates) : table `ad_rewards`.
4. **SDK AdMob** : lancements de l'app, appuis, vues de vidéos (page de Google). C'est la part
   **partagée**.

**Facultative : Non** : seules les statistiques du point 2 sont facultatives ; les autres ne le
sont pas. La Play Console demande une seule réponse par type : répondre « Non ».

### 4.7 Autres actions

- Thèmes favoris (`favorites`), réglages du clavier synchronisés (`user_preferences.settings` :
  langues, hauteur, son, police des touches, vibration, suggestions, correction, majuscules,
  double espace, apprentissage activé ou non ; **aucun texte libre**, vérifié par
  `private.is_keyboard_settings`), historique des choix sur les statistiques (`consents`, une
  ligne par changement, preuve du consentement).
- **Facultative : Non** : ces données suivent aussi la session anonyme (ADR-055).

### 4.8 Journaux de plantage et diagnostics

- Collectés **seulement par le SDK AdMob** : plantages, temps de lancement, blocages, énergie
  (page de Google).
- Keyzavia n'a aucun outil de rapport de plantage à lui (ni Crashlytics, ni Sentry :
  `mobile/pubspec.yaml`).

### 4.9 Autres données de performances

- Versions de l'app et d'Android et langue de l'installation, envoyées avec les compteurs
  d'activité (`record_activity`), pour la compatibilité et le comptage.
- C'est la catégorie Play la plus proche ; il n'y en a pas d'exacte pour ces données.

### 4.10 Identifiants de l'appareil ou autres

- **Identifiant d'installation** de Keyzavia : un nombre tiré au hasard à l'installation, jamais
  un identifiant matériel (`core/storage/installation.dart`). Renouvelé après « Supprimer mes
  données ».
- **Identifiant publicitaire Android** et **App Set ID** : lus par le SDK AdMob (page de
  Google). Le code de Keyzavia ne les lit pas.

### 4.11 Types à déclarer « non collectés »

Nom (la colonne `display_name` existe mais l'app ne l'écrit jamais), adresse postale,
téléphone, origine, opinions, orientation, infos de paiement, solvabilité, autres infos
financières, santé, forme physique, e-mails, SMS, autres messages, photos, vidéos, audio,
fichiers, agenda, contacts, historique des recherches dans l'app, applis installées, autres
contenus créés par l'utilisateur, historique de navigation, position précise.

## 5. Suppression : ce qui part et ce qui reste

| Donnée | À la suppression (app ou page web) | Sans action |
|---|---|---|
| E-mail, profil (tranche d'âge), réglages, favoris, consentements, droits, vidéos récompensées, installations | Effacés (cascade depuis `auth.users`) | Utilisateur anonyme inactif depuis 13 mois : effacé chaque nuit (`purge_inactive_anonymous_users`) |
| Statistiques consenties | Effacées en premier (`account_delete_data`) | Effacées après 13 mois |
| Achats et abonnements | Gardés **sans personne rattachée** | Gardés (comptabilité) |
| Historique des téléchargements | Gardé **sans personne rattachée** (`downloads.user_id … on delete set null`) | Gardé |
| Données du SDK AdMob | Hors de portée de Keyzavia | Règles de Google ; l'utilisateur peut réinitialiser son identifiant publicitaire dans Android |
| Données sur le téléphone (mots appris, Studio) | Effacées en désinstallant l'app ; mots appris effaçables dans Profil › Confidentialité | — |

Un abonnement Keyzavia Plus n'est **pas** résilié par la suppression : l'app et la page web le
disent (ADR-054).

## 6. Incohérences trouvées entre la politique, le code et ce formulaire

Classées par gravité. **Mise à jour du 2026-12-10 (ADR-061)** : la politique et la page de
suppression ont été alignées sur le code (points 3 à 9). Restent ouverts les points 1 et 2,
qui attendent l'adresse de contact (tâche 11) et le service d'envoi d'e-mails (tâche 10).

### Bloquantes avant l'envoi

1. **Adresse de contact invalide.** `privacy.html` et `delete-account.html` donnent
   `privacy@kelenix.invalid`, qui ne peut recevoir aucun e-mail (ADR-051). La Play Console
   exige une adresse valide. L'écran Aide de l'app n'affiche aucune adresse de contact
   (`support_screen.dart`). → Tâche manuelle 11.
2. **Page de suppression sans e-mail.** `delete-account.html` envoie un code par e-mail. Sans
   service d'envoi en production (tâche manuelle 10, ADR-060 : « les codes e-mail ne partent
   pas »), l'URL de suppression déclarée à Google ne marche pas, et la création de compte non
   plus.

### Importantes (la politique promet ou omet quelque chose)

3. **Consentement à la publicité personnalisée.** La politique (§ 4) dit : « Ton accord est
   demandé avant toute publicité personnalisée. » Le code s'appuie sur le formulaire Google UMP
   (`ads_providers.dart`), qui ne s'affiche que là où un message est configuré dans AdMob (le
   message RGPD de la tâche 6 couvre l'Europe, le Royaume-Uni et la Suisse). Ailleurs, un adulte
   reçoit des publicités personnalisées sans question (`AdRequest(nonPersonalizedAds: false)`).
   → **Corrigé** : la politique dit désormais que l'accord est demandé dans l'UE, au Royaume-Uni et
   en Suisse, et qu'ailleurs la personnalisation se refuse dans les réglages Google du téléphone.
   Tu peux aller plus loin en configurant d'autres messages dans AdMob.
4. **Durée des données d'activité.** La politique (§ 3) dit « 13 mois après ta dernière
   utilisation ». Le code n'efface les installations (`devices`) qu'avec les utilisateurs
   **anonymes** inactifs (`purge_inactive_anonymous_users`). Pour un compte avec e-mail, elles
   restent jusqu'à la suppression du compte. → **Corrigé** dans la politique : avec un compte, jusqu'à sa suppression.
5. **Données absentes de la politique** (§ 3 et § 4), alors que le code les traite :
   - l'historique des téléchargements (contenu, date), gardé sans lien après suppression ;
   - les vidéos récompensées (transaction AdMob, thème, dates) ;
   - le numéro de commande, le prix et la devise des achats (la politique dit « produit, date,
     état ») ;
   - l'identifiant du compte donné à AdMob pour la vérification de la récompense, et son
     empreinte donnée à Google Play lors d'un achat ;
   - ce que collecte le SDK AdMob en plus de l'identifiant publicitaire : adresse IP (position
     approximative), interactions, diagnostics et plantages, App Set ID ;
   - l'événement « ouverture de l'application » (`app_opened`) parmi les statistiques
     consenties (la liste de la politique ne le cite pas) ;
   - les adresses IP vues par le serveur : journaux du serveur web, et service
     d'authentification qui, dans ses versions récentes, garde l'adresse IP de chaque session.
     **Vérifié** : nginx garde ses journaux 14 jours ; le journal d'audit de l'authentification
     n'enregistre aucune adresse IP ; les journaux Docker sont limités en taille.

   → **Corrigé** : ces données sont maintenant dans la politique (§ 3, § 4 et § 5).

### À vérifier

6. **Hébergement « dans l'Union européenne »** (politique § 5). Le dépôt ne dit pas où se trouve
   le serveur KVM 2 (ADR-060), ni le service d'envoi d'e-mails, pas encore choisi. → **Vérifié** :
   le serveur est chez Hostinger à Paris ; la politique le dit. Le service d'envoi d'e-mails
   devra aussi être en Europe (tâche 10).

### Mineures

7. **Téléchargements à la suppression.** ADR-054 dit qu'ils partent « en cascade ». Le schéma les
   garde sans lien (`downloads.user_id … on delete set null`). → **Corrigé** dans `data-model.md`
   et dans la politique ; l'ADR-054 reste tel qu'il a été décidé.
8. **Achats après suppression.** `delete-account.html` dit « Tes achats restent enregistrés chez
   Google Play, sans lien avec toi ». Le serveur de Keyzavia les garde aussi, détachés, comme le
   dit la politique (« détachés de toi »). → **Corrigé** sur la page.
9. **« Jamais un identifiant de ton téléphone »** (politique § 3) : vrai pour la session de
   Keyzavia, mais le SDK AdMob lit l'identifiant publicitaire et l'App Set ID. Le § 4 de la
   politique ne cite que l'identifiant publicitaire. → **Corrigé** : la politique cite les deux.
10. **ADR-031** dit « Pas de `ACCESS_NETWORK_STATE` ». L'APK de production l'a : le SDK Google
    Mobile Ads l'ajoute (rapport de fusion du manifeste). Sans effet sur ce formulaire ; l'ADR
    est à mettre à jour.

### Limite honnête (pas une incohérence)

« Le clavier ne se connecte jamais à Internet » est vrai dans le code et vérifié par
`PrivacyTest`. Mais Android donne la permission Internet à toute l'app, processus du clavier
compris. La garantie repose sur le code et ses tests, pas sur un blocage d'Android
(`docs/keyboard.md`, « Limite honnête »).
