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
     La valeur est dans le `.env` du serveur (créée par `npm run env`) et ne doit apparaître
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

## Tâche 8 : Générer et conserver la clé de signature
- **Pourquoi** : Google Play exige que chaque version soit signée par la même clé d'envoi.
- **Quand** : Inc-13.
- **Étapes** : fournies à l'Inc-13 (génération avec `keytool`, stockage hors dépôt, sauvegarde en
  deux endroits, inscription à la signature d'application Play).
- **Coût** : aucun.
- **Vérification** : `flutter build appbundle --flavor prod` produit un `.aab` signé.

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

## Tâche 13 : Ouvrir le back-office en production
- **Pourquoi** : en production, il n'y a ni comptes de démonstration ni Mailpit ; le premier
  administrateur et l'adresse du back-office doivent être créés par toi (ADR-040).
- **Quand** : Inc-13, avec l'hébergement (tâche 9) et l'envoi d'e-mails (tâche 10).
- **Étapes** :
  1. Choisir l'adresse du back-office (par exemple `https://admin.ton-domaine`), servie en HTTPS,
     et la mettre dans `ADMIN_URL` du `.env` de production : c'est la seule adresse acceptée par
     les liens de récupération du mot de passe.
  2. Créer ton compte : Studio Supabase → Authentication → Add user (ton e-mail, un mot de passe
     de 12 caractères au moins, « Auto confirm »).
  3. Dans Studio → SQL Editor, te donner le rôle de super administrateur (remplacer l'e-mail) :
     ```sql
     insert into public.administrators (user_id, role_id, display_name)
     select u.id, r.id, 'Ton nom' from auth.users u, public.roles r
     where u.email = 'ton@email' and r.slug = 'super_admin';
     ```
  4. Ouvrir le back-office, te connecter et scanner le QR code avec ton application
     d'authentification. Garder une copie de la clé affichée sous le QR code en lieu sûr.
  5. Ajouter les autres administrateurs de la même façon, avec le rôle `admin` (contenus et
     configuration) ou `super_admin` (gère aussi les administrateurs).
  6. Si un administrateur perd son téléphone : Studio → Authentication → son compte → supprimer
     son facteur MFA. Il configure un nouveau code à sa connexion suivante.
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
