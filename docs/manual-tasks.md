# Tâches manuelles — Keyzavia

> Ce que Claude **ne peut pas** faire à ta place (comptes, paiements, signatures, appareil
> physique). Classées par moment où elles deviennent nécessaires. **Aucune n'est requise pour
> démarrer** : tout le développement local tourne avec Docker et des simulations.
> Les étapes détaillées seront complétées au moment de l'incrément concerné.

---

## Tâche 1 : Valider le plan de réalisation
- **Pourquoi** : mode PLAN_PUIS_VALIDATION ; rien n'est codé avant ton feu vert.
- **Quand** : maintenant.
- **Étapes** :
  1. Lire `docs/plan-de-realisation.md` (sections 1.5 hypothèses et 9 questions en priorité).
  2. Répondre à Q1-Q3, ou accepter les valeurs par défaut.
  3. Donner le feu vert (ou écrire **AUTONOME** pour enchaîner sans pause).
- **Coût** : aucun.
- **Vérification** : `PROJECT_STATE.md` passe en phase « Inc-1 ».

## Tâche 2 : Créer le dépôt GitHub (facultatif)
- **Pourquoi** : exécuter la CI (analyse, tests, build) à chaque push.
- **Quand** : Inc-1 (sinon, les vérifications restent locales).
- **Étapes** :
  1. Sur https://github.com/new, créer un dépôt **privé** `keyzavia` sans README.
  2. Me donner l'URL du dépôt.
  3. Dans Settings → Branches, protéger `main` (pull request obligatoire, pas de force-push).
- **Coût** : gratuit.
- **Vérification** : l'onglet Actions affiche une exécution verte après le premier push.

## Tâche 3 : Préparer un téléphone Android physique
- **Pourquoi** : §20 et §25 exigent des tests sur un vrai smartphone (apps tierces, redémarrage).
- **Quand** : Inc-3.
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

## Tâche 4 : Créer le compte Google Play Console
- **Pourquoi** : publication, création des produits et de l'abonnement, tests d'achats réels.
- **Quand** : **le plus tôt possible** (vérification d'identité de plusieurs jours) ; requis à
  l'Inc-9 pour les tests réels et à l'Inc-13 pour la soumission.
- **Étapes** :
  1. Aller sur https://play.google.com/console et créer un compte développeur (personnel ou
     organisation).
  2. Payer les frais d'inscription et terminer la vérification d'identité.
  3. Me dire quel type de compte tu as créé : pour un compte **personnel** récent, Google exige un
     test fermé avec au moins 12 testeurs pendant 14 jours avant la mise en production. Un compte
     **organisation** (numéro D-U-N-S requis) n'a pas cette contrainte.
- **Coût** : 25 USD, une seule fois.
- **Vérification** : tu peux créer une application vide dans la console.

## Tâche 5 : Configurer Google Cloud pour la vérification des achats
- **Pourquoi** : le backend vérifie chaque achat et reçoit les événements d'abonnement (RTDN).
- **Quand** : Inc-10 pour les tests réels, au plus tard Inc-13.
- **Étapes** :
  1. Créer un projet Google Cloud et y activer « Google Play Android Developer API ».
  2. Créer un compte de service et sa clé JSON ; ne jamais la mettre dans le dépôt.
  3. Dans Play Console → Utilisateurs et autorisations, inviter ce compte de service avec les
     droits sur les commandes et abonnements.
  4. Sur le serveur, encoder la clé en base64 et la mettre dans `GOOGLE_PLAY_SERVICE_ACCOUNT`
     (fichier `.env` du serveur, jamais dans l'application) ; vérifier
     `GOOGLE_PLAY_PACKAGE=com.keyzavia.app` (ADR-043).
  5. Google Cloud → Pub/Sub : créer un sujet, par exemple `play-notifications`.
  6. Dans les autorisations de ce sujet, ajouter
     `google-play-developer-notifications@system.gserviceaccount.com` avec le rôle « Diffuseur
     Pub/Sub » : c'est le compte avec lequel Google Play publie ses notifications.
  7. Créer pour ce sujet un abonnement de type « Push » vers
     `https://<serveur>/functions/v1/play-notifications?token=<PLAY_NOTIFICATIONS_TOKEN>`.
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

## Tâche 6 : Créer le compte AdMob
- **Pourquoi** : publicités réelles (en développement, on utilise les identifiants de test de Google).
- **Quand** : Inc-13.
- **Étapes** :
  1. Créer un compte sur https://admob.google.com.
  2. Ajouter l'application Android, puis 4 blocs d'annonces : bannière, native, interstitiel,
     vidéo récompensée.
  3. Activer la vérification côté serveur (SSV) du bloc récompensé avec l'URL
     `https://<ton serveur>/functions/v1/ad-reward` (ADR-046). Sur le serveur, laisser
     `ADMOB_SSV_KEYS_URL` sur les clés de Google
     (`https://www.gstatic.com/admob/reward/verifier-keys.json`).
  4. Dans « Confidentialité et messages », créer le message de consentement RGPD (formulaire
     affiché par l'application, ADR-047).
  5. Me donner l'identifiant de l'application (`ca-app-pub-…~…`) et ceux des 4 blocs : ils sont
     passés au build de production (`ADMOB_APP_ID`, `ADMOB_BANNER_ID`, `ADMOB_NATIVE_ID`,
     `ADMOB_INTERSTITIAL_ID`, `ADMOB_REWARDED_ID`). Sans eux, la version de production
     n'affiche aucune publicité.
- **Coût** : gratuit (génère des revenus).
- **Vérification** : une publicité réelle s'affiche sur un appareil de test déclaré.

## Tâche 7 : Créer le client OAuth Google (connexion Google facultative)
- **Pourquoi** : permettre « Se connecter avec Google » pour le compte facultatif.
- **Quand** : Inc-11 (sans lui, la connexion par code e-mail fonctionne seule).
- **Étapes** : écran de consentement OAuth, client Android avec l'empreinte SHA-1 de signature,
  client Web pour Supabase. Depuis l'Inc-11, le compte par code e-mail fonctionne seul ; le
  bouton Google s'ajoutera quand ce client existera (ADR-052).
- **Coût** : gratuit.
- **Vérification** : connexion Google réussie dans l'app de développement.

## Tâche 8 : Créer la clé d'envoi et compiler le fichier .aab (sur ta machine personnelle)
- **Pourquoi** : Google Play n'accepte qu'un fichier `.aab` signé par ta clé d'envoi. Google
  signe ensuite l'app pour les téléphones (« signature d'application Play »). Perdre cette clé
  oblige à demander sa réinitialisation à Google : garde-la précieusement.
- **Quand** : avant le premier envoi en test interne (checklist `docs/store/checklist.md`).
- **Étapes** :
  1. Installer Flutter 3.41 (canal stable), Android Studio (il fournit Java 17 et le SDK
     Android), puis `flutter doctor` jusqu'à ce que la partie Android soit verte.
  2. Récupérer le projet : `git clone https://github.com/TON-COMPTE/keyzavia.git`.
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

## Tâche 10 : Fournir un service d'envoi d'e-mails (SMTP)
- **Pourquoi** : codes de connexion et récupération du mot de passe administrateur en production.
- **Quand** : Inc-13.
- **Étapes** : créer un compte chez un fournisseur SMTP (offres gratuites disponibles), vérifier
  ton domaine d'envoi, me transmettre les paramètres via le fichier `.env` de production. Le
  modèle des e-mails de code (`web/public/email/code.html`) et leurs objets en trois langues
  (`docker-compose.yml`, service `auth`) sont à reprendre tels quels en production (ADR-052).
- **En attendant** : le serveur KVM 2 n'envoie aucun e-mail ; les codes de connexion ne partent pas
  (ADR-060).
- **Coût** : gratuit jusqu'à plusieurs centaines d'e-mails par jour selon le fournisseur.
- **Vérification** : un code de connexion arrive dans une vraie boîte mail.

## Tâche 11 : Fournir les informations légales (Q5)
- **Pourquoi** : politique de confidentialité, RGPD, fiche Google Play, contact de l'écran Aide
  de l'application.
- **Quand** : avant l'Inc-11 — **réponses données** : Kelenix, sous-domaine de kelenix.com,
  e-mail provisoire (ADR-051).
- **Reste à faire** : remplacer l'adresse provisoire `privacy@kelenix.invalid` par une vraie
  adresse de contact dans `web/public/privacy.html`, `web/public/delete-account.html` et l'écran
  Aide de l'application, avant la publication.
- **Coût** : aucun (un domaine coûte environ 10-15 €/an si tu en veux un).
- **Vérification** : les pages de confidentialité et de suppression de compte sont accessibles
  publiquement.

## Tâche 12 : Essayer le clavier sur un vrai téléphone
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

## Tâche 13 : Créer ton compte dans le back-office en production
- **Pourquoi** : en production, il n'y a pas de compte de démonstration. Le premier
  administrateur est créé par toi, sans que son mot de passe passe par une discussion (ADR-040).
- **Quand** : Inc-13, une fois `https://keyzavia-admin.kelenix.com` en ligne.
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
## Tâche 14 : Créer dans la Play Console les produits vendus dans le back-office
- **Pourquoi** : un thème « Achat » est relié dans le back-office à un identifiant de produit
  (`kz_...`). Google Play ne vendra que les produits qui existent aussi dans la Play Console, avec
  le même identifiant (ADR-041).
- **Quand** : Inc-9 pour les tests d'achats, puis à chaque nouveau thème vendu.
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
- **Produits déjà définis dans la démo** : l'abonnement `kz_plus`, `kz_remove_ads` (suppression
  des publicités), un produit `kz_theme_…` par thème premium, les packs `kz_pack_…` et
  `kz_stickers_…`.
- **Vérification** : le produit apparaît « Actif » dans la Play Console ; un achat réel de test
  (compte testeur de licence) passe par `purchase-verify` et apparaît dans « Mes achats ».
  En développement, les achats sont simulés sans Play Console (ADR-043) ; l'écran Keyzavia Plus
  y ajoute un panneau qui rejoue chaque événement de l'abonnement (ADR-049).

## Tâche 15 : Mettre en ligne les pages publiques (keyzavia.kelenix.com)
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
