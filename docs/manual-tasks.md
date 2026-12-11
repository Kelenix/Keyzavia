# Tâches manuelles — Keyzavia

> Tâches hors du code : comptes, services en ligne, signature, téléphone. Depuis le 10 décembre
> 2026, **Claude fait tout ce qui se fait en ligne** : serveur, Resend, AdMob, Google Cloud,
> Play Console. Il travaille dans ton Chrome, où tu es déjà connecté.
>
> Il te reste seulement ce que Claude n'a pas le droit de faire :
> - te connecter, taper un mot de passe ou un code de vérification ;
> - payer et vérifier ton identité ;
> - accepter des conditions ou des déclarations légales : Claude te les montre, tu dis oui ;
> - coller une clé secrète sur le serveur, avec une commande qu'il te donne, pour qu'elle ne
>   passe jamais par la discussion ;
> - créer la clé de signature et compiler le `.aab`, sur ta machine personnelle ;
> - essayer l'application sur ton téléphone.

> **Un seul compte Google** pour tous les services : `lionelkelenix@gmail.com` (dans Chrome,
> le 4e compte, `authuser=3`). Claude n'en utilise aucun autre sans te le dire.

## Où on en est (mis à jour le 2026-12-11)

| Tâche | Sujet | État | Qui fait la suite |
|-------|-------|------|-------------------|
| 1 | Valider le plan | ✅ fait | — |
| 2 | Dépôt GitHub | ✅ fait (`Kelenix/Keyzavia`) | — |
| 3 | Téléphone en débogage USB | ⬜ facultatif | Toi, seulement pour les mesures de la tâche 12 |
| 4 | Compte Google Play Console | ✅ décidé le 2026-12-11 : compte développeur **Kelenix Tech** (celui de tes autres apps, compte **personnel**, `/u/2/` dans Chrome). L'application `com.keyzavia.app` y est créée ; fiche en brouillon (fr, en, it), visuels envoyés, catégorie et politique de confidentialité enregistrées ; formulaires annonces, identifiant publicitaire, gouvernement, finance, santé et sécurité des données enregistrés | Accès à l'application et public cible enregistrés le 2026-12-11. Toi : dire si les visuels sont faits avec l'IA, statut de commerçant, donner l'adresse de contact (tâche 11) |
| 5 | Google Cloud (vérification des achats) | ⬜ à faire | Claude, puis toi : une commande pour la clé |
| 6 | AdMob (app, 4 blocs, consentement) | ✅ fait le 2026-12-11 (identifiants dans la tâche) | Toi : les copier dans `env/prod.json` (tâche 8) |
| 7 | Connexion avec Google | ⏸️ plus tard, facultatif | — |
| 8 | Clé d'envoi et `.aab` signé | ⬜ à faire | **Toi**, sur ta machine personnelle, après la tâche 6 |
| 9 | Hébergement de production | ✅ fait (KVM 2) | — |
| 10 | E-mails (Resend) | ✅ fait le 2026-12-11, code de connexion livré à l'adresse d'essai de Resend | Conseillé : un essai dans une vraie boîte (tâche 12) |
| 11 | Adresse de contact | ✅ fait le 2026-12-11 : `lionelkelenix@gmail.com`, dans la politique en ligne et sur la fiche | — |
| 12 | Essai sur un vrai téléphone | ⬜ conseillé | Toi, avec Claude |
| 13 | Ton compte du back-office | ✅ fait, connexion réussie | — |
| 14 | Produits et abonnement dans la Play Console | ⬜ après le 1er `.aab` envoyé | Claude |
| 15 | Pages publiques en ligne | ✅ fait (HTTPS) | Le code de suppression attend la tâche 10 |
| 16 | Compte des examinateurs de Google Play | ✅ fait le 2026-12-11 : code créé, identifiants collés et enregistrés dans la Play Console | Changer le code : relancer la commande, puis mettre la Play Console à jour |

### Ordre de la suite

1. **Toi** : choisir l'adresse de contact (tâche 11) et changer le mot de passe du back-office
   (tâche 13).
2. **Claude** : brancher Resend (tâche 10), puis créer l'app et les blocs dans AdMob
   (tâche 6). Il te donne les identifiants AdMob pour `env/prod.json`.
3. **Claude** : créer l'application dans la Play Console, remplir la fiche et les formulaires
   (`docs/store/checklist.md`, étapes 2 à 4). Il te demande ton accord avant chaque
   déclaration.
4. **Toi** : créer la clé d'envoi, puis compiler le `.aab` sur ta machine (tâche 8).
5. **Toi ou Claude** : envoyer le `.aab` en test interne. Pour que Claude s'en charge, copie le
   fichier sur ce PC.
6. **Claude** : créer les produits et l'abonnement (tâche 14), puis brancher Google Cloud
   (tâche 5).
7. **Ensemble** : essais en test interne sur ton téléphone. Ensuite, le test fermé si ton
   compte est personnel (12 testeurs pendant 14 jours), puis la production.

---

## Tâche 1 : Valider le plan de réalisation — ✅ faite le 2026-12-09
- **Pourquoi** : mode PLAN_PUIS_VALIDATION ; rien n'est codé avant ton feu vert.
- **Quand** : maintenant.
- **Étapes** :
  1. Lire `docs/plan-de-realisation.md` (sections 1.5 hypothèses et 9 questions en priorité).
  2. Répondre à Q1-Q3, ou accepter les valeurs par défaut.
  3. Donner le feu vert (ou écrire **AUTONOME** pour enchaîner sans pause).
- **Coût** : aucun.
- **Vérification** : `PROJECT_STATE.md` passe en phase « Inc-1 ».

## Tâche 2 : Créer le dépôt GitHub — ✅ faite (`https://github.com/Kelenix/Keyzavia`)
- **Pourquoi** : exécuter la CI (analyse, tests, build) à chaque push.
- **Quand** : Inc-1 (sinon, les vérifications restent locales).
- **Étapes** :
  1. Sur https://github.com/new, créer un dépôt **privé** `keyzavia` sans README.
  2. Me donner l'URL du dépôt.
  3. Dans Settings → Branches, protéger `main` (pull request obligatoire, pas de force-push).
- **Coût** : gratuit.
- **Vérification** : l'onglet Actions affiche une exécution verte après le premier push.

## Tâche 3 : Préparer un téléphone Android physique (facultatif)
- **Pourquoi** : §20 et §25 exigent des tests sur un vrai smartphone (apps tierces, redémarrage).
  L'APK s'installe déjà à la main sur ton téléphone ; le débogage USB sert seulement aux mesures
  automatiques de la tâche 12.
- **Quand** : avant la tâche 12.
- **Étapes** :
  1. Paramètres → À propos du téléphone → appuyer 7 fois sur « Numéro de build ».
  2. Paramètres → Options pour les développeurs → activer « Débogage USB ».
  3. Brancher le téléphone en USB et accepter l'autorisation de débogage affichée.
  4. Installer sur le téléphone les apps à tester (WhatsApp, Instagram, Telegram, Messenger, Gmail).
- **Coût** : aucun.
- **Vérification** :
  ```powershell
  & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
  ```
  affiche ton téléphone avec l'état `device`.

## Tâche 4 : Créer le compte Google Play Console — ✅ existe déjà
- **État** : ton compte existe déjà ; il publie Journal de Langue, Flirt Coach et Histoires du
  Soir. **Reste à me dire** s'il est personnel ou d'organisation : un compte personnel doit
  passer par le test fermé (12 testeurs pendant 14 jours) avant la production.
- **Pourquoi** : publication, création des produits et de l'abonnement, tests d'achats réels.
- **Étapes suivies à la création** (pour mémoire) :
  1. Aller sur https://play.google.com/console et créer un compte développeur (personnel ou
     organisation).
  2. Payer les frais d'inscription et terminer la vérification d'identité.
  3. Me dire quel type de compte tu as créé : pour un compte **personnel** récent, Google exige un
     test fermé avec au moins 12 testeurs pendant 14 jours avant la mise en production. Un compte
     **organisation** (numéro D-U-N-S requis) n'a pas cette contrainte.
- **Coût** : 25 USD, une seule fois.
- **Vérification** : tu peux créer une application vide dans la console.

## Tâche 5 : Configurer Google Cloud pour la vérification des achats ✅ (2026-12-11)
- **Qui** : Claude, dans ton Chrome. **Toi** : envoyer la clé JSON sur le serveur avec la
  commande qu'il te donnera, pour qu'elle ne passe pas par la discussion.
- **Pourquoi** : le backend vérifie chaque achat et reçoit les événements d'abonnement (RTDN).
  Sans elle, un achat réel est refusé : le serveur répond « service indisponible » (503).
- **Quand** : après la création des produits (tâche 14), avant les essais d'achat.
- **État au 2026-12-11** : fait par Claude, dans Brave, avec `lionelkelenix@gmail.com` côté
  Google Cloud : projet `keyzavia`, API Google Play Android Developer et Pub/Sub activées, compte
  de service `keyzavia-play@keyzavia.iam.gserviceaccount.com` invité dans la Play Console (app
  Keyzavia seulement : données financières, commandes et abonnements), sujet
  `projects/keyzavia/topics/play-notifications` avec le rôle « Diffuseur Pub/Sub » pour Google
  Play, notifications en temps réel enregistrées dans la Play Console (abonnements et achats
  annulés, ce que le serveur traite), abonnement Push `play-notifications-push` sans expiration,
  clé JSON (`keyzavia-2461b86e4cd0`) encodée dans le `.env` du serveur par l'utilisateur.
  Vérifié : la notification de test de la Play Console donne
  `play-notifications: test notification received` dans les journaux du serveur.
- **Étapes** :
  1. Créer un projet Google Cloud et y activer « Google Play Android Developer API ».
  2. Créer un compte de service et sa clé JSON ; ne jamais la mettre dans le dépôt.
  3. Dans Play Console → Utilisateurs et autorisations, inviter ce compte de service avec les
     droits sur les commandes et abonnements.
  4. Sur le serveur, encoder la clé en base64 et la mettre dans `GOOGLE_PLAY_SERVICE_ACCOUNT`
     de `/opt/keyzavia/.env` (jamais dans l'application) ; vérifier
     `GOOGLE_PLAY_PACKAGE=com.keyzavia.app` (ADR-043).
  5. Google Cloud → Pub/Sub : créer un sujet, par exemple `play-notifications`.
  6. Dans les autorisations de ce sujet, ajouter
     `google-play-developer-notifications@system.gserviceaccount.com` avec le rôle « Diffuseur
     Pub/Sub » : c'est le compte avec lequel Google Play publie ses notifications.
  7. Créer pour ce sujet un abonnement de type « Push » vers
     `https://keyzavia-api.kelenix.com/functions/v1/play-notifications?token=<PLAY_NOTIFICATIONS_TOKEN>`.
     La valeur est dans le `.env` du serveur (créée par `npm run env` en local, par `infrastructure/vps/create-env.mjs` sur le serveur) et ne doit apparaître
     nulle part ailleurs ; sans elle, le serveur refuse la notification (ADR-049).
  8. Play Console → Monétiser → Configuration de la monétisation → Notifications en temps réel
     pour les développeurs : saisir le nom complet du sujet
     (`projects/<projet>/topics/play-notifications`), puis enregistrer.
- **Coût** : gratuit à ce volume.
- **Vérification** : le bouton « Envoyer une notification de test » de Play Console fait
  apparaître `play-notifications: test notification received` dans les journaux du backend.
  Une notification ne fait que signaler un changement : le serveur relit toujours l'état de
  l'abonnement auprès de Google Play avant d'écrire.

## Tâche 6 : Configurer AdMob pour Keyzavia — ✅ faite le 2026-12-11
- **Fait** : application « Keyzavia » (Android) et 4 blocs créés dans le compte AdMob de
  `lionelkelenix@gmail.com` ; AdMob a validé l'adresse de vérification du serveur (SSV) ; le
  message de consentement européen de Keyzavia est publié (créé par AdMob, anglais et 31 autres
  langues). Identifiants pour `env/prod.json` (ce ne sont pas des secrets) :
  ```json
  "ADMOB_APP_ID": "ca-app-pub-9632132563049560~6263781043",
  "ADMOB_BANNER_ID": "ca-app-pub-9632132563049560/2324536034",
  "ADMOB_NATIVE_ID": "ca-app-pub-9632132563049560/9893256053",
  "ADMOB_INTERSTITIAL_ID": "ca-app-pub-9632132563049560/6072209358",
  "ADMOB_REWARDED_ID": "ca-app-pub-9632132563049560/2683628685"
  ```
- **Reste** : le compte AdMob est encore en cours de validation par Google ; les annonces sont
  limitées tant que l'app n'est pas reliée à sa fiche Google Play (à faire après la publication).
- **Qui** : Claude, dans ton Chrome, avec `lionelkelenix@gmail.com`.
- **Pourquoi** : publicités réelles (en développement, on utilise les identifiants de test de Google).
- **Quand** : avant la compilation du `.aab` (tâche 8), qui a besoin des identifiants.
- **Étapes** :
  1. Compte AdMob : déjà fait.
  2. Ajouter l'application Android, puis 4 blocs d'annonces : bannière, native, interstitiel,
     vidéo récompensée.
  3. Activer la vérification côté serveur (SSV) du bloc récompensé avec l'URL
     `https://keyzavia-api.kelenix.com/functions/v1/ad-reward` (ADR-046). Sur le serveur, laisser
     `ADMOB_SSV_KEYS_URL` sur les clés de Google
     (`https://www.gstatic.com/admob/reward/verifier-keys.json`).
  4. Dans « Confidentialité et messages », créer le message de consentement RGPD (formulaire
     affiché par l'application, ADR-047).
  5. Noter l'identifiant de l'application (`ca-app-pub-…~…`) et ceux des 4 blocs : ce ne sont
     pas des secrets. Claude te les donne pour `env/prod.json` (tâche 8). Ils sont passés au
     build de production (`ADMOB_APP_ID`, `ADMOB_BANNER_ID`, `ADMOB_NATIVE_ID`,
     `ADMOB_INTERSTITIAL_ID`, `ADMOB_REWARDED_ID`). Sans eux, la version de production
     n'affiche aucune publicité.
- **Coût** : gratuit (génère des revenus).
- **Vérification** : une publicité réelle s'affiche sur un appareil de test déclaré.

## Tâche 7 : Créer le client OAuth Google (connexion Google facultative) — ⏸️ plus tard
- **Pourquoi** : permettre « Se connecter avec Google » pour le compte facultatif.
- **Quand** : Inc-11 (sans lui, la connexion par code e-mail fonctionne seule).
- **Étapes** : écran de consentement OAuth, client Android avec l'empreinte SHA-1 de signature,
  client Web pour Supabase. Depuis l'Inc-11, le compte par code e-mail fonctionne seul ; le
  bouton Google s'ajoutera quand ce client existera (ADR-052).
- **Coût** : gratuit.
- **Vérification** : connexion Google réussie dans l'app de développement.

## Tâche 8 : Créer la clé d'envoi et compiler le fichier .aab — toi, sur ta machine personnelle
- **Pourquoi** : Google Play n'accepte qu'un fichier `.aab` signé par ta clé d'envoi. Google
  signe ensuite l'app pour les téléphones (« signature d'application Play »). Perdre cette clé
  oblige à demander sa réinitialisation à Google : garde-la précieusement.
- **Quand** : après la tâche 6 (identifiants AdMob), avant le premier envoi en test interne
  (checklist `docs/store/checklist.md`, étape 5). Ensuite, envoie-le toi-même dans la Play
  Console, ou copie-le sur ce PC pour que Claude l'envoie.
- **Étapes** :
  1. Installer Flutter 3.41 (canal stable), Android Studio (il fournit Java 17 et le SDK
     Android), puis `flutter doctor` jusqu'à ce que la partie Android soit verte.
  2. Récupérer le projet : `git clone https://github.com/Kelenix/Keyzavia.git`.
  3. Créer la clé, une seule fois pour toute la vie de l'app (`keytool` est fourni par
     Android Studio, dans `jbr\bin`) :
     ```powershell
     keytool -genkeypair -v -keystore $env:USERPROFILE\keyzavia-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
     ```
     Note les deux mots de passe dans ton gestionnaire de mots de passe. Copie le fichier
     `keyzavia-upload.jks` à deux endroits sûrs (par exemple une clé USB et un coffre en ligne),
     jamais dans Git.
  4. Créer le fichier `mobile/android/key.properties` (ignoré par Git), avec des `/` dans le chemin :
     ```
     storePassword=mot de passe du fichier
     keyPassword=mot de passe de la clé
     keyAlias=upload
     storeFile=C:/Users/ton-nom/keyzavia-upload.jks
     ```
  5. Créer le fichier `mobile/env/prod.json` (ignoré par Git). Reprends les trois valeurs de
     `mobile/env/kvm2.json` de ce PC : ce sont des clés publiques, faites pour être dans l'app,
     pas des secrets. Ajoute ensuite tes identifiants AdMob (tâche 6). Sans eux, l'app n'affiche
     aucune publicité.
     ```json
     {
       "SUPABASE_URL": "https://keyzavia-api.kelenix.com",
       "SUPABASE_ANON_KEY": "(celle de kvm2.json)",
       "RIGHTS_PUBLIC_KEY": "(celle de kvm2.json)",
       "ADMOB_APP_ID": "ca-app-pub-…~…",
       "ADMOB_BANNER_ID": "ca-app-pub-…/…",
       "ADMOB_NATIVE_ID": "ca-app-pub-…/…",
       "ADMOB_INTERSTITIAL_ID": "ca-app-pub-…/…",
       "ADMOB_REWARDED_ID": "ca-app-pub-…/…"
     }
     ```
  6. Compiler, depuis le dossier `mobile` :
     ```powershell
     flutter pub get
     flutter build appbundle --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
     ```
     Le fichier est `build\app\outputs\bundle\prodRelease\app-prod-release.aab`.
  7. Vérifier la signature :
     `keytool -printcert -jarfile build\app\outputs\bundle\prodRelease\app-prod-release.aab`
     doit afficher ton certificat, et non « Android Debug ». Sans `key.properties`, la compilation
     utilise la clé de test, que Google Play refuse.
  8. À chaque nouvelle version : augmenter `version: 1.0.0+1` dans `mobile/pubspec.yaml`. Le
     nombre après le `+` doit toujours augmenter (2, 3, 4…).
  9. Au premier envoi, accepter la « signature d'application Play » proposée par la Play Console.
- **Coût** : aucun.
- **Vérification** : la Play Console accepte le fichier `.aab` en test interne.

## Tâche 9 : Choisir et créer l'hébergement de production (Q4) — ✅ faite le 2026-12-10
- **Choix** : ton serveur Hostinger KVM 2 (`ocd-vps`), API à `https://keyzavia-api.kelenix.com`
  (ADR-060). L'ancien projet Supabase Cloud (ADR-045) a été supprimé le 2026-12-10.
- **Coût** : aucun en plus du serveur.
- **Sauvegarde** : chaque nuit à 04:05 dans `/opt/backups/keyzavia` (base 14 jours, fichiers 7 jours).
- **Mise à jour du serveur** : `infrastructure/vps/README.md`.
- **Vérification** : l'APK construit avec `env/kvm2.json` charge le catalogue sur un téléphone
  en Wi-Fi ou en 4G.

## Tâche 10 : Brancher l'envoi d'e-mails (Resend)
- **Qui** : Claude, dans ton Chrome (tableau de bord Resend), puis sur le serveur. **Toi** :
  coller la clé d'envoi sur le serveur avec la commande qu'il te donnera.
- **Pourquoi** : les codes de connexion, la suppression du compte depuis la page web et la
  récupération du mot de passe du back-office envoient un e-mail. Sans e-mails, Google refuse
  la page de suppression du compte : **la publication en dépend**.
- **Quand** : maintenant.
- **Étapes** :
  1. Dans Resend, vérifier le domaine `kelenix.com`. Ses enregistrements DNS Resend existent
     déjà chez Squarespace (`resend._domainkey`, sous-domaine `send`) : le domaine est
     probablement déjà vérifié pour le site kelenix.com.
  2. Créer une clé d'envoi limitée à ce domaine, nommée `keyzavia-kvm2`.
  3. Sur le serveur, dans `/opt/keyzavia/.env` : `SMTP_HOST=smtp.resend.com`,
     `SMTP_PORT=465`, `SMTP_USER=resend`, `SMTP_SENDER_EMAIL` (par exemple
     `noreply@kelenix.com`) et `SMTP_PASS` = la clé, collée par toi. Puis redémarrer le
     service `auth`.
  4. Le modèle des e-mails de code (`web/public/email/code.html`) et leurs objets en trois
     langues (`docker-compose.yml`, service `auth`) servent tels quels (ADR-052).
- **Fait le 2026-12-11** : `kelenix.com` vérifié dans Resend ; clé `keyzavia-kvm2` (envoi
  seulement, domaine `kelenix.com`) créée et collée par toi avec
  `ssh -t ocd-vps /opt/keyzavia/set-smtp-key.sh` (expéditeur `noreply@kelenix.com`, ancien
  fichier gardé dans `.env.avant-smtp`). Essai : un code de connexion demandé pour
  `delivered@resend.dev` est marqué « Delivered » dans Resend, avec l'objet « Your Keyzavia
  code » ; le compte d'essai a été effacé. Pour changer la clé : relancer le script.
- **Reste** : recevoir un code dans une vraie boîte et essayer la page de suppression avec un
  vrai compte (avec l'application, tâche 12).
- **Avant le 2026-12-11** : le serveur KVM 2 n'envoyait aucun e-mail ; les codes ne partent pas (ADR-060).
- **Coût** : gratuit jusqu'à 3 000 e-mails par mois et 100 par jour (offre gratuite de Resend).
- **Vérification** : un code de connexion arrive dans une vraie boîte mail, et la page
  `https://keyzavia.kelenix.com/delete-account.html` envoie son code.

## Tâche 11 : Choisir l'adresse de contact — ✅ faite le 2026-12-11 (`lionelkelenix@gmail.com`)
- **Pourquoi** : la loi (RGPD) et Google exigent une adresse où les utilisateurs écrivent pour
  leurs données. Elle s'affiche dans la politique de confidentialité et sur la fiche Google
  Play.
- **Déjà décidé** (Q5, ADR-051) : responsable Kelenix, pages sur `keyzavia.kelenix.com`.
- **Reste à faire** :
  1. **Toi** : choisir une adresse qui reçoit vraiment les e-mails. Par exemple une adresse
     `@kelenix.com` dédiée, ou un alias de ta boîte Google Workspace, comme
     `privacy@kelenix.com`.
  2. **Claude** : remplacer `privacy@kelenix.invalid` dans `web/public/privacy.html` (3
     langues) et dans le dossier `docs/store/`, puis remettre les pages en ligne.
     L'application ne contient pas cette adresse : pas besoin de recompiler.
- **Coût** : aucun avec ton domaine kelenix.com.
- **Vérification** : un e-mail envoyé à l'adresse arrive dans ta boîte ; la politique en ligne
  l'affiche.

## Tâche 12 : Essayer le clavier sur un vrai téléphone — toi, avec Claude
- **Pourquoi** : l'émulateur est trop lent pour valider l'ouverture du clavier en moins de 300 ms
  (H17) ; un vrai téléphone, idéalement d'entrée de gamme, donne la mesure réelle.
- **Quand** : quand tu veux, avant la publication (Inc-13). L'Inc-12 a été mesurée sur un
  émulateur d'entrée de gamme (ADR-057) ; un vrai téléphone confirme le rendu graphique et
  l'ouverture du clavier.
- **Étapes** :
  1. Activer le mode développeur et le débogage USB du téléphone, puis le brancher au PC.
  2. Me le dire : j'installe l'application et je lance les tests du clavier dessus.
  3. Suivre l'accueil de l'application (activation et choix du clavier) : les écrans de réglages
     d'Android changent selon la marque du téléphone (Samsung, Xiaomi…).
  4. Taper quelques messages (SMS, WhatsApp…) et me dire ce qui gêne.
  5. Dans WhatsApp, Telegram, Instagram et Gmail : envoyer un emoji et un sticker depuis le clavier
     (ADR-035). Noter pour chaque application si le sticker arrive directement dans la conversation
     ou passe par l'écran de partage. L'émulateur n'a que Google Messages, où l'insertion directe
     fonctionne.
  6. Dans Créer : faire un thème avec une vraie photo prise par le téléphone (grande, en portrait),
     la recadrer, l'enregistrer et l'appliquer (ADR-038). Le sélecteur de photos change selon la
     version d'Android et la marque.
  7. Me laisser lancer `npm run perf` (efface les données de l'application de développement) et
     les vérifications sur appareil de `docs/qa/test-plan.md` : mode avion, serveur arrêté,
     fermeture forcée pendant un téléchargement, redémarrage, mise à jour, rotation.
- **Coût** : aucun.
- **Vérification** : le test `opensAsFastAsTheSystemKeyboard` passe sur le téléphone avec une
  ouverture médiane inférieure à 300 ms ; dans `docs/performance.md`, le rendu des images au
  défilement passe sous 16 ms ; un sticker part dans chacune des applications essayées ;
  la photo du thème créé apparaît droite et bien cadrée dans le clavier.

## Tâche 13 : Créer ton compte dans le back-office en production — ✅ faite le 2026-12-10
- **État** : compte super-administrateur créé ; connexion réussie le 2026-12-10.
- **Reste à faire (toi)** : **changer ton mot de passe**. Il était visible en clair sur une
  capture d'écran envoyée dans la discussion. Relance le script avec la même adresse (étape 4)
  et choisis un mot de passe que tu n'utilises nulle part ailleurs.
- **Pourquoi** : en production, il n'y a pas de compte de démonstration. Le premier
  administrateur est créé par toi, sans que son mot de passe passe par une discussion (ADR-040).
- **Étapes** :
  1. Dans un terminal de ce PC :
     ```powershell
     ssh -t ocd-vps /opt/keyzavia/create-admin.sh
     ```
     Le script demande l'e-mail, le nom affiché et un mot de passe de 12 caractères au moins.
     Le mot de passe ne s'affiche pas pendant la frappe.
  2. Ouvrir `https://keyzavia-admin.kelenix.com`, te connecter et scanner le QR code avec ton
     application d'authentification. Garde une copie de la clé affichée sous le QR code en lieu sûr.
  3. Ajouter les autres administrateurs avec le même script : il demande le rôle, `admin` pour les
     contenus et la configuration, `super_admin` pour gérer aussi les administrateurs. Le
     back-office n'a pas d'écran pour créer un compte : personne ne choisit un mot de passe à la
     place d'un autre.
  4. Mot de passe oublié : relancer le script avec la même adresse ; il remplace le mot de passe.
     L'envoi d'un e-mail de récupération attend la tâche 10.
  5. Téléphone d'authentification perdu : effacer le code de ce compte ; un nouveau QR code
     s'affiche à la connexion suivante :
     ```powershell
     ssh -t ocd-vps /opt/keyzavia/reset-mfa.sh
     ```
- **Coût** : aucun.
- **Vérification** : connexion réussie avec le code à 6 chiffres ; le journal d'audit du
  back-office montre ton nom sur ta première action.

## Tâche 14 : Créer dans la Play Console les produits vendus dans le back-office ✅ (2026-12-11)
- **Qui** : Claude, dans ton Chrome.
- **Pourquoi** : un thème « Achat » est relié dans le back-office à un identifiant de produit
  (`kz_...`). Google Play ne vendra que les produits qui existent aussi dans la Play Console, avec
  le même identifiant (ADR-041).
- **Quand** : la Play Console n'autorise les produits qu'après l'envoi d'un premier `.aab`
  (tâche 8), puis à chaque nouveau thème vendu.
- **Étapes** :
  1. Play Console → ton application → Monétiser → Produits intégrés → Créer un produit.
  2. Reprendre exactement l'identifiant affiché dans l'onglet Vente du thème, puis un nom et un
     prix.
  3. Activer le produit.
  4. Pour Keyzavia Plus (Inc-10) : Monétiser → Abonnements → créer l'abonnement `kz_plus` avec
     une offre de base mensuelle à renouvellement automatique (2,99 USD ; Google propose les prix
     locaux). Garder la période de grâce et la suspension de compte activées : l'application les
     gère et invite l'utilisateur à corriger son moyen de paiement (ADR-048). Activer l'offre.
- **Coût** : aucun (Google prélève sa commission sur chaque vente).
- **Fait le 2026-12-11**, après l'envoi du premier `.aab` (avant, la Play Console refuse la
  création). Les 16 produits du serveur de production sont actifs, mêmes identifiants et noms
  français : `kz_plus` (abonnement, offre `monthly`, 2,99 USD), `kz_remove_ads` (5,99 USD),
  10 thèmes `kz_theme_…` (1,49 USD), `kz_pack_electric` et `kz_pack_holidays` (2,99 USD),
  `kz_pack_luxe` (1,99 USD), `kz_stickers_hello_words` (0,99 USD).
- **Comment ils sont réglés** : prix de référence en USD appliqués à tous les pays (Google
  calcule les prix locaux, par exemple 6,49 € pour 5,99 USD en France) ; option d'achat `buy`,
  compatible avec les anciennes versions (le serveur vérifie par `purchases/products`) ;
  abonnement avec 4 avantages affichés, 7 jours de grâce et suspension de compte automatique.
  Attention : le champ de prix lit la virgule comme séparateur décimal (« 5.99 » donne 599).
- **Pour un nouveau thème vendu** : même procédure, avec l'identifiant de l'onglet Vente.
- **Produits déjà définis dans la démo** : l'abonnement `kz_plus`, `kz_remove_ads` (suppression
  des publicités), un produit `kz_theme_…` par thème premium, les packs `kz_pack_…` et
  `kz_stickers_…`.
- **Vérification** : le produit apparaît « Actif » dans la Play Console ; un achat réel de test
  (compte testeur de licence) passe par `purchase-verify` et apparaît dans « Mes achats ».
  En développement, les achats sont simulés sans Play Console (ADR-043) ; l'écran Keyzavia Plus
  y ajoute un panneau qui rejoue chaque événement de l'abonnement (ADR-049).

## Tâche 15 : Mettre en ligne les pages publiques (keyzavia.kelenix.com) — ✅ faite le 2026-12-10
- **État** : `https://keyzavia.kelenix.com/privacy.html` et `/delete-account.html` sont en
  ligne en HTTPS ; serveur à Paris (Hostinger). Reste : l'envoi du code de suppression attend
  la tâche 10, et l'adresse de contact la tâche 11. Les adresses sont saisies dans la Play
  Console par Claude (checklist, étape 4).
- **Pourquoi** : Google Play exige une politique de confidentialité et une page de suppression de
  compte accessibles publiquement ; l'application ouvre la politique depuis Profil ›
  Confidentialité (ADR-051, ADR-054).
- **Quand** : avant la publication (Inc-13), une fois l'hébergement choisi (tâche 9).
- **Étapes** :
  1. Créer l'entrée DNS du sous-domaine `keyzavia.kelenix.com` vers l'hébergement choisi.
  2. Y servir le dossier `web/` (image Docker `web` du dépôt, ou ses fichiers derrière un
     serveur HTTPS) avec `SUPABASE_URL` et `SUPABASE_ANON_KEY` de production.
  3. Vérifier que l'hébergement des données est bien dans l'Union européenne, comme la politique
     l'annonce.
  4. Renseigner dans la Play Console : Règles › Confidentialité `https://keyzavia.kelenix.com/privacy.html`
     et Sécurité des données › Suppression de compte
     `https://keyzavia.kelenix.com/delete-account.html`.
- **Coût** : aucun avec l'hébergement déjà prévu.
- **Vérification** : les deux adresses s'ouvrent en HTTPS ; un code de suppression arrive par
  e-mail pour un compte de test.

## Tâche 16 : Ouvrir le compte des examinateurs de Google Play — toi, une commande

- **Pourquoi** : Google veut des identifiants qui ouvrent tout le contenu payant, et ses
  examinateurs ne peuvent ni payer ni lire un e-mail (ADR-062). Le code fixe est un secret : il
  est tiré sur le serveur et ne passe par aucune discussion.
- **Avant** : rien. Le serveur a reçu cette version le 2026-12-11 (migration `review_access`,
  fonction `review-access`, script).
- **Étapes** :
  1. Choisis une adresse e-mail à toi, qui existe (elle reçoit un e-mail à chaque connexion de
     l'examinateur). Ce n'est pas forcément l'adresse de contact de la tâche 11.
  2. Dans un terminal de ce PC :

     ```powershell
     ssh -t ocd-vps /opt/keyzavia/set-review-access.sh
     ```

  3. Le script affiche l'adresse et un code de 12 chiffres. Dans la Play Console, « Contenu de
     l'application » › « Accès à l'application » › « Ajouter des détails d'accès » : Claude
     remplit le nom et les instructions (`docs/store/classification.md` § 7) ; **toi**, tu
     colles l'adresse et le code, puis tu confirmes la déclaration.
  4. Ferme le terminal. Ne colle le code nulle part ailleurs.
- **Changer le code** : relance la même commande, puis mets la Play Console à jour.
- **Coût** : aucun.
- **Vérification** : dans l'app (version qui contient ce changement), Profil › Compte, l'adresse,
  « Recevoir un code », puis le code de 12 chiffres : le compte s'ouvre avec Keyzavia Plus et les
  thèmes payants débloqués.
