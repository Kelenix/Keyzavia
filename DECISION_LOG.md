# Journal de décisions (DECISION_LOG)

> ADR léger. Chaque décision structurante prise par Claude **en autonomie** y est consignée :
> contexte → décision → alternatives écartées → conséquences. Permet de tracer et de contester.
> Le plus récent en haut. Plan validé le 2026-12-09 en mode AUTONOME
> (`docs/plan-de-realisation.md`).

---

## ADR-062 — Accès des examinateurs de Google Play : un compte à code fixe, tout le contenu payant en achats de test (§19)

- **Date** : 2026-12-11
- **Statut** : Accepté
- **Décideur** : l'utilisateur (« Oui, construis-le », après le refus de la Play Console) ;
  Claude (rôles backend-engineer, mobile-engineer, security-reviewer) pour la conception
- **Contexte** : le formulaire « Accès à l'application » de la Play Console a changé. Répondre
  « Non » ne vaut plus que si aucun contenu ne demande de paiement. Répondre « Oui » exige de
  déclarer que les identifiants fournis ouvrent **tout**, contenus payants compris, et Google
  refuse d'enregistrer sans cette déclaration. Or ses examinateurs ne peuvent ni payer, ni créer
  de compte, ni lire le code envoyé par e-mail. L'ancienne réponse (`classification.md` § 7) ne
  tenait donc plus.
- **Décision** :
  - **Un seul compte examinateur**, dont l'adresse et le code fixe sont deux réglages du serveur
    (`REVIEW_ACCESS_EMAIL`, `REVIEW_ACCESS_CODE`). Rien n'est dans le binaire ni dans le dépôt.
    Sans ces réglages, l'accès est éteint.
  - **Dans l'app, rien de visible** : l'examinateur passe par l'écran du compte, comme tout le
    monde. Quand le code saisi est refusé par le service d'authentification, l'app le présente à
    la fonction `review-access`. Si c'est le code du compte examinateur, la fonction répond par
    une connexion à usage unique ; sinon l'utilisateur voit « code incorrect », comme avant.
  - **Code de 12 chiffres au moins**, tiré au hasard sur le serveur par `set-review-access.sh`,
    que l'utilisateur lance lui-même. La fonction refuse un code plus court : un code fixe de
    6 chiffres se trouverait en essayant tout. Relancer le script change le code.
  - **Contenu payant** : à chaque connexion, `review_access_grant` donne au compte Keyzavia Plus
    pour un an et tous les produits en vente, par les fonctions d'achat existantes, dans
    l'environnement `test`. Ces lignes ne sont donc jamais des ventes. Un produit ajouté plus
    tard est couvert à la connexion suivante.
  - Si l'examinateur supprime le compte, il est recréé à la connexion suivante.
- **Alternatives écartées** :
  - cocher la déclaration sans accès réel : fausse déclaration à Google ;
  - un code ou un compte codé dans l'app : secret dans le binaire, impossible à changer sans
    nouvelle version ;
  - écrire le code à la main dans les tables du service d'authentification : dépend de son
    fonctionnement interne, et le code expire au bout de 10 minutes ;
  - des codes promotionnels Google Play : l'examinateur ne les utilise pas.
- **Conséquences** :
  - qui connaît l'adresse et le code a tout le contenu payant gratuitement, sur ce seul compte,
    sans aucun droit d'administration ; le code se change en une commande ;
  - un code refusé coûte une requête de plus au serveur ;
  - l'adresse doit être une vraie boîte : la demande de code lui envoie quand même un e-mail ;
  - le back-office montre ces achats avec l'étiquette « test » ;
  - le `.aab` doit contenir ce changement : à compiler après lui (tâche 8).
- **Impact** : métier (moyen : débloque la publication), financier (nul), sécurité (faible,
  borné à un compte).

---

## ADR-061 — Publication : catalogue de lancement, back-office et pages publiques en ligne, .aab compilé par l'utilisateur (§19, §29)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : l'utilisateur (sous-domaines de kelenix.com plutôt qu'un nouveau domaine ;
  compilation du `.aab` sur sa machine personnelle) ; Claude (rôles playstore-engineer,
  release-manager) pour le reste
- **Contexte** : Inc-13. L'ADR-060 prévoyait de retirer le catalogue de démonstration avant la
  publication. Or l'ADR-014 (décision utilisateur Q2) fait des visuels générés par code le contenu
  du MVP. Le back-office et les pages publiques n'étaient pas encore sur le serveur.
- **Décision** :
  - **Catalogue de lancement** : le catalogue généré (40 thèmes, 5 polices, 7 sons, 60 stickers,
    14 catégories, 3 collections, 16 produits) devient le contenu de lancement. Sur le serveur,
    ses lignes ne sont plus marquées `is_demo` (mise à jour faite sans déclencher le journal
    d'audit). Les deux actualités de démonstration sont archivées, donc récupérables dans le
    back-office. Il n'y a ni faux utilisateurs ni fausse activité.
  - **Back-office** `https://keyzavia-admin.kelenix.com` et **pages publiques**
    `https://keyzavia.kelenix.com` : ce sont les conteneurs `admin` et `web` de la pile
    serveur (127.0.0.1:8304 et 8305), derrière nginx et certbot. Il suffit de deux
    enregistrements DNS, sans nouveau domaine.
  - **Administrateurs** : créés par `create-admin.sh` (rôle `admin` ou `super_admin`), que
    l'utilisateur lance lui-même. L'e-mail et le mot de passe ne passent par aucune discussion, et
    le back-office n'a pas d'écran de création de compte. `reset-mfa.sh` sert pour un téléphone
    d'authentification perdu. La sauvegarde de nuit (`keyzavia-backup.sh`) est versionnée.
  - **Politique de confidentialité** alignée sur le comportement réel : accord pour la publicité
    personnalisée demandé là où Google l'affiche (UE, Royaume-Uni, Suisse), conservation de
    l'activité d'un compte jusqu'à sa suppression, données AdMob, journaux IP de 14 jours,
    serveur en France (vérifié).
  - **Signature** : la clé d'envoi est créée et gardée par l'utilisateur sur sa machine
    personnelle, où il compile le `.aab` (tâche 8). La signature d'application Play est utilisée.
  - **Permissions** : `FOREGROUND_SERVICE`, apportée par WorkManager et jamais utilisée, est
    retirée du manifeste.
- **Alternatives écartées** :
  - retirer le catalogue : l'app serait vide au lancement ;
  - back-office seulement en local : le contenu de production ne serait pas gérable ;
  - back-office sous un chemin du domaine de l'API : interface et API mélangées.
- **Conséquences** :
  - le contenu de production se gère dans le back-office en ligne ;
  - les produits vendus doivent exister dans la Play Console (tâche 14) ;
  - les codes e-mail et la récupération du mot de passe attendent le SMTP (tâche 10).
- **Impact** : métier (moyen), financier (nul).

---

## ADR-060 — Hébergement : backend sur le VPS KVM 2 (remplace l'ADR-045)

- **Date** : 2026-12-10
- **Statut** : Accepté — complété par l'ADR-061 (back-office en ligne, catalogue de lancement)
- **Décideur** : l'utilisateur (quitter Supabase Cloud pour son VPS, `docs/plan-migration-vps.md`) ;
  Claude (mise en œuvre)
- **Contexte** : l'utilisateur quitte Supabase Cloud pour son VPS Hostinger KVM 2, déjà payé. Le
  projet Cloud gratuit (ADR-045) n'avait ni les étapes 9 et 10, ni les crochets de blocage
  (ADR-040, plan Team), ni sauvegarde, et se mettait en pause après une semaine.
- **Décision** : la pile Supabase du dépôt en version serveur (`infrastructure/vps/`), dans
  `/opt/keyzavia` sur le KVM 2, derrière le nginx du serveur (HTTPS, certbot) à
  `https://keyzavia-api.kelenix.com`. Mêmes images, migrations et fonctions que
  `docker-compose.yml`, sans Kong (passerelle Caddy, qui n'expose jamais l'administration des
  comptes), sans Mailpit, Studio ni back-office. `KEYZAVIA_ENV=production` : simulations
  refusées. Déploiement depuis `main` uniquement (`git archive`), jamais depuis un dossier de
  travail. Comme l'ancien projet Cloud, elle reçoit les réglages et le catalogue de démonstration
  (thèmes, polices, stickers, sons et leurs fichiers) pour rester testable, mais ni faux
  utilisateurs, ni fausse activité, ni comptes administrateurs de test. Secrets générés sur place
  dans `/opt/keyzavia/.env` (droits 600) ; la moitié publique de la clé des droits va dans
  `mobile/env/kvm2.json` (ignoré par Git). Sauvegarde chaque nuit : base 14 jours, fichiers 7 jours.
- **Alternatives écartées** : rester sur le Cloud gratuit (limites ci-dessus, plan payant
  obligatoire avant la publication) ; copier les données du Cloud (2 comptes anonymes de test
  seulement, schéma en retard de deux étapes).
- **Conséquences** :
  - aucun coût en plus ; les crochets de blocage après 5 échecs (ADR-040) fonctionnent ;
  - l'app se construit avec `--dart-define-from-file=env/kvm2.json` ; les comptes anonymes du
    Cloud ne sont pas repris ;
  - pas encore de SMTP : les codes e-mail ne partent pas (tâche 10) ;
  - restent à brancher le compte de service Google Play (vérification des achats) et les
    notifications RTDN, sur `https://keyzavia-api.kelenix.com/functions/v1/play-notifications`
    (jeton `PLAY_NOTIFICATIONS_TOKEN` du `.env` du serveur) ;
  - le catalogue de démonstration (`is_demo`) sera retiré avant la publication (Inc-13) ;
  - le projet Cloud `tpgnbsganxpvgphnnzxz` a été supprimé le 2026-12-10, avec l'accord de
    l'utilisateur, une fois l'app essayée sur son téléphone ; une dernière copie de sa base est
    gardée sur le serveur (`/opt/backups/keyzavia/cloud-avant-suppression-2026-12-10`).
- **Impact** : financier (nul), technique (moyen).

---

## ADR-059 — Délai maximal des appels réseau de l'application (§25, résilience)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : mobile-architect, qa-engineer)
- **Contexte** : l'application n'avait aucun délai maximal. Un serveur qui accepte la connexion
  mais ne répond plus (surcharge, réseau mobile très faible) laissait un écran en attente sans
  fin, et un téléchargement dont le contenu s'arrête restait bloqué. L'INTAKE §25 demande de
  tester « serveur indisponible » et « téléchargement interrompu ».
- **Décision** : un client HTTP unique, `PatientClient` (`mobile/lib/core/backend/`), sert à
  toutes les requêtes de l'application : Supabase, téléchargements et images du catalogue. Il
  abandonne si la réponse ne commence pas dans les 30 s, ou si elle s'interrompt plus de 30 s.
  L'échec est une `ClientException`, que l'application traite déjà comme une absence de réseau :
  catalogue enregistré affiché, bouton Réessayer, téléchargement repris là où il s'est arrêté.
- **Alternatives écartées** : un délai par appel (oublis faciles, code répété) ; un délai total
  par requête (couperait un gros téléchargement lent mais régulier) ; 10 s (trop court sur un
  réseau 2G/3G de pays émergent pour un fichier de thème).
- **Conséquences** : aucune attente infinie ; aucun changement pour le clavier, qui ne fait aucun
  appel réseau (H15). Tests : `patient_client_test.dart`.

---

## ADR-058 — Barre de navigation flottante, « Créer » au centre, application bord à bord

- **Date** : 2026-12-10
- **Statut** : Accepté — choix visuel validé par l'utilisateur (variante B sur deux captures)
- **Décideur** : Claude (rôles : ui-designer, flutter-developer), variante choisie par l'utilisateur
- **Contexte** : à l'essai sur son téléphone (navigation par gestes), l'utilisateur trouve la barre
  du bas (`NavigationBar` Material) peu moderne. Il demande aussi d'enlever la « barre
  transparente » du bas de l'écran : le fond de la `NavigationBar` qui se prolongeait sous la
  poignée des gestes. Le système y ajoute en plus un voile sur Android 15+ en navigation à
  3 boutons. Avant Android 15, l'app ne passait pas sous les barres système.
- **Décision** :
  - **Barre flottante** (`FloatingNavBar`) : une pilule détachée des bords (marges de 12 dp,
    ombre, liseré), posée au-dessus de l'encart système du bas. L'onglet actif a une icône pleine
    et colorée, un libellé en gras et un petit trait animé. « Créer » est un bouton rond en dégradé
    bleu-menthe qui dépasse de la pilule, cerclé de la couleur de la page, et brille davantage quand
    son onglet est ouvert. Libellés existants (fr, en, it), réduits s'ils manquent de place,
    taille de texte plafonnée à 120 % dans la barre.
  - **Contenu sous la barre** : `Scaffold(extendBody: true)` dans la coquille. Les pages défilent
    jusqu'au bord de l'écran, sous la pilule. La hauteur de la barre arrive aux onglets comme marge
    du bas : les listes l'ajoutent à leur propre marge (`MediaQuery.paddingOf(context).bottom`).
    Elle arrive aussi comme encart (`viewPadding`), si bien que les boutons flottants et les
    messages des écrans restent au-dessus. La bannière publicitaire d'Explorer garde cette place
    même sans publicité.
  - **Bord à bord** : `SystemUiMode.edgeToEdge` au démarrage (Android 10–14 ; Android 15+ l'impose
    déjà) et un style système unique à la racine de l'app : barres d'état et de navigation
    transparentes, **sans voile** (`systemNavigationBarContrastEnforced: false`), icônes claires ou
    sombres selon le thème. L'onboarding perd son propre style, qui peignait la barre de navigation
    en noir.
- **Alternatives écartées** : variante A « pastille glissante » (capsule bleue qui glisse vers
  l'onglet ouvert), montrée à l'utilisateur, qui a préféré mettre la création en avant. Barre
  flottante sans contenu dessous (`extendBody: false`) : plus simple, mais le contenu se coupait net
  au-dessus de la barre et l'app n'était pas vraiment bord à bord. Flou d'arrière-plan
  (`BackdropFilter`) : coûteux sur les petits téléphones et sans effet sur les publicités natives
  (vues Android).
- **Conséquences** : tout nouvel écran affiché dans la coquille doit ajouter
  `MediaQuery.paddingOf(context).bottom` à la marge basse de sa liste (ou laisser `padding` à
  `null`), sinon sa fin reste sous la barre. En navigation à 3 boutons, ceux-ci flottent sur le
  contenu sans voile : leurs icônes suivent le thème, pas l'image qui passe dessous. Flutter
  n'offre le bord à bord qu'à partir d'Android 10. Sur Android 8 et 9, l'app s'arrête au-dessus
  de la barre de navigation, qui laisse voir le fond de la fenêtre (couleur du thème). Sur
  Android 7, cette barre reste noire.

---

## ADR-057 — Mesures de performance reproductibles sur un profil d'entrée de gamme (§24, H17)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : performance-engineer, qa-engineer)
- **Contexte** : §24 exige des mesures reproductibles et documentées ; H17 fixe un appui < 16 ms,
  une ouverture du clavier < 300 ms sur un téléphone d'entrée de gamme (2 Go), un clavier sous
  60 Mo et aucune saccade. Aucun téléphone physique n'est branché à ce stade.
- **Décision** :
  - **Profil de référence** : émulateur `Keyzavia_Entree` — 2 cœurs, 2 Go de mémoire, écran
    720 × 1600 à 320 dpi, Android 13, carte graphique simulée par le processeur. Il reproduit les
    contraintes de mémoire et de processeur d'un téléphone d'entrée de gamme.
  - **Une commande** : `npm run perf` mesure sur l'appareil branché le démarrage à froid
    (médiane de 5), la fluidité du défilement en mode profil (`flutter drive`), la mémoire de
    l'app et du clavier, la durée d'un appui et des suggestions (`KeyboardPerformanceTest`),
    l'ouverture du clavier comparée au clavier du système et la taille de l'APK. Elle écrit
    `mobile/build/perf/report.json` et le tableau de `docs/performance.md`.
  - **Seuils vérifiés par les tests** : `KeyboardPerformanceTest` échoue si l'appui dépasse 16 ms
    au 95e centile ; `opensAsFastAsTheSystemKeyboard` échoue si le clavier s'ouvre plus de 20 %
    plus lentement que celui du système.
  - **Limite assumée** : le temps de rendu graphique mesuré sur l'émulateur, sans vraie carte
    graphique, n'est pas représentatif ; seul le temps de construction des images compte ici. Le
    rendu et l'ouverture en moins de 300 ms se confirment sur un vrai téléphone (tâche
    manuelle 12), avec la même commande.
- **Alternatives écartées** : service de téléphones dans le nuage (Firebase Test Lab : compte et
  coût, données envoyées à un tiers) ; mesures à la main (non reproductibles).
- **Conséquences** : chaque régression de vitesse de frappe fait échouer un test ; les chiffres
  se comparent d'une version à l'autre avec le même appareil.

---

## ADR-056 — Notifications : boîte de réception, vérification en arrière-plan, rédaction dans le back-office (§11, §15, §17)

- **Date** : 2026-12-10
- **Statut** : Accepté — précise ADR-007
- **Décideur** : Claude (rôles : product-manager, mobile-architect)
- **Contexte** : H10 et ADR-007 prévoient des notifications de nouveautés sans Firebase. La table
  `notifications` existe (titre et texte traduits, lien interne, audience, période, statut) mais
  aucun écran ne permet de les rédiger ni de les lire.
- **Décision** :
  - **Back-office** : page « Notifications » (créer, modifier, programmer, publier, retirer), textes
    en français, anglais et italien, lien interne facultatif, audience (tous, gratuits, Plus), date
    de fin. Réservée aux administrateurs en `aal2`, journalisée comme le reste.
  - **App** : une cloche sur l'Accueil, avec un point tant qu'il y a du nouveau, ouvre la boîte de
    réception. Elle liste les notifications en cours pour l'audience de l'utilisateur (abonné :
    tous + Plus ; sinon tous + gratuits). Toucher une notification ouvre son lien.
  - **Arrière-plan** : une tâche Android WorkManager vérifie toutes les `checkIntervalHours`
    heures (`app_settings.notifications`, 12 par défaut), seulement avec du réseau. Elle lit les
    notifications publiques avec la clé publique : ni session, ni identifiant. La plus récente
    jamais vue devient une notification locale. Le réglage « Me prévenir des nouveautés » de la
    boîte de réception est **désactivé par défaut**. Android 13+ ne demande la permission
    `POST_NOTIFICATIONS` qu'au moment où l'utilisateur l'active. `newContent: false` arrête tout
    à distance.
  - La tâche vit dans le module de l'app, jamais dans celui du clavier (H15, `PrivacyTest`).
- **Alternatives écartées** : FCM (ADR-007) ; demander la permission au premier lancement
  (intrusif) ; plugin Flutter d'arrière-plan (moteur Dart à relancer en tâche de fond, plus
  fragile qu'une tâche Kotlin de quelques lignes).
- **Conséquences** : une nouveauté arrive au plus `checkIntervalHours` heures après sa
  publication. Android peut retarder la tâche (économie de batterie).
- **Impact** : fonctionnel (moyen).

---

## ADR-055 — Synchronisation des favoris, des réglages et des choix de confidentialité (§5, H11)

- **Date** : 2026-12-10
- **Statut** : Accepté — termine ADR-030
- **Décideur** : Claude (rôles : mobile-architect, backend-engineer)
- **Contexte** : le compte facultatif sert à « la synchronisation des préférences et la
  restauration des données compatibles » (§5). ADR-030 gardait favoris et choix sur le téléphone
  jusqu'à cette étape.
- **Décision** :
  - **Suivent la session, anonyme ou non** : thèmes favoris (`favorites`), réglages du clavier
    (`user_preferences.settings`, le document que l'app écrit pour le clavier, contrôlé champ par
    champ : aucun texte libre), tranche d'âge (`profiles.age_range`), accord aux statistiques
    (`consents`, une ligne par changement, preuve du consentement).
  - **Le téléphone fait foi** : chaque changement part tout de suite. Sans réseau, il est marqué
    « à envoyer » et repart au démarrage suivant.
  - **Connexion à un compte existant** : favoris réunis (ceux du téléphone + ceux du compte), et
    réglages du compte appliqués s'il en a. Les achats suivent par la restauration Google Play,
    qui les rattache à l'utilisateur connecté (Inc-9).
  - **Déconnexion** : nouvelle session anonyme. Les favoris du compte quittent le téléphone, les
    réglages du clavier restent, les droits sont relus par la restauration Google Play.
  - **Restent sur le téléphone** : favoris d'emojis et de stickers (ADR-034), mots appris, thèmes
    et photos du Studio.
  - Pas de synchronisation continue entre deux téléphones connectés en même temps : chacun
    envoie ses changements, et un téléphone reprend l'état du compte à sa connexion.
- **Alternatives écartées** : synchronisation continue en temps réel (Realtime, conflits à
  arbitrer, hors besoin) ; envoyer les mots appris (contraire à §19 : issus de la saisie).
- **Conséquences** : un changement fait hors ligne sur deux téléphones garde le dernier envoyé.
- **Impact** : fonctionnel (moyen).

---

## ADR-054 — Suppression du compte et des données (RGPD art. 17, Google Play)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : security-engineer, backend-engineer)
- **Contexte** : §19 exige la suppression des comptes et données associées. Google Play exige,
  pour une app qui permet de créer un compte, une suppression dans l'app **et** une page web.
- **Décision** :
  - **Dans l'app** : Profil › Compte › « Supprimer mon compte », ou « Supprimer mes données »
    sans compte. Une confirmation dit ce qui part et prévient qu'un abonnement Keyzavia Plus se
    résilie dans Google Play. L'app repart ensuite avec une session anonyme vide.
  - **Page web** `delete-account.html` : e-mail, puis code reçu (une adresse inconnue reçoit la
    même réponse, pour ne révéler aucun compte), puis confirmation.
  - **Fonction `account-delete`** : vérifie la session, refuse un compte administrateur (géré
    dans le back-office), efface les statistiques des installations de l'utilisateur, puis
    l'utilisateur. En cascade partent profil, installations, réglages, favoris, consentements,
    droits et téléchargements. Les achats et abonnements restent, **sans personne rattachée**
    (obligations comptables, restauration Google Play possible plus tard).
  - **Purge** : un utilisateur anonyme inutilisé depuis 13 mois (app désinstallée) est effacé
    chaque nuit, comme les statistiques. Les comptes avec e-mail restent jusqu'à leur
    suppression.
- **Alternatives écartées** : suppression sur demande par e-mail (délai, traitement manuel) ;
  effacer aussi les achats (perte du droit de restauration, obligations comptables).
- **Conséquences** : une suppression interrompue se termine en la relançant.
- **Impact** : légal (fort), irréversible pour l'utilisateur (voulu).

---

## ADR-053 — Statistiques : compteurs fonctionnels et événements consentis (§23, H9)

- **Date** : 2026-12-10
- **Statut** : Accepté — complète ADR-024 et ADR-042
- **Décideur** : Claude (rôles : security-engineer, product-manager)
- **Contexte** : §23 demande taux d'activation, rétention J1/J7/J30, thèmes consultés,
  téléchargés et appliqués, conversion, abonnements actifs et désabonnement, en ne collectant
  que les événements nécessaires et autorisés.
- **Décision** :
  - **Compteurs fonctionnels, sans consentement** (ADR-024) : `record_activity` tient une ligne
    par installation (versions, langue, premier et dernier jour, date d'activation du clavier).
    Ils donnent installations, actifs, activation et rétention.
  - **Événements, seulement pour un adulte qui a dit oui** : `record_events` vérifie la session,
    que l'installation est la sienne, l'accord en cours et l'âge ; 50 événements par envoi,
    1000 par jour et par installation, datés de moins de 3 jours. Noms et propriétés sont ceux
    de la liste blanche (aucun texte saisi). L'app n'envoie que `app_opened`, `theme_viewed`,
    `theme_applied`, `paywall_viewed` et `purchase_started`, par paquets, sans réessayer un paquet
    refusé.
  - **L'app déclare son installation** au démarrage, quand le clavier est activé ou désactivé,
    et à chaque changement d'utilisateur ou d'installation (connexion, déconnexion, suppression) :
    `record_events` n'accepte que les installations déclarées par l'utilisateur.
  - **Indicateurs** : taux d'activation = installations de la période au clavier activé ÷
    installations ; rétention JN = part des installations de la période (décalée de N jours)
    revues au moins N jours après leur premier jour ; thèmes consultés et appliqués comptés sur
    les seuls événements consentis (le tableau de bord dit sur combien d'appareils) ;
    désabonnement = abonnements terminés dans la période ÷ abonnements ayant donné accès pendant
    la période. La popularité « appliqué » d'un thème vient des mêmes événements.
- **Alternatives écartées** : outil d'analytics tiers (données envoyées ailleurs, H10) ; insertion
  directe dans `analytics_events` par l'app (aucun contrôle de quota ni de consentement).
- **Conséquences** : thèmes consultés et appliqués sous-estiment l'usage réel (seulement les
  adultes consentants). Google Play Console et AdMob restent la référence financière (§23).
- **Impact** : légal (moyen), fonctionnel (faible).

---

## ADR-052 — Compte facultatif par code e-mail ; connexion Google en attente (§5, ADR-006)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : mobile-architect, security-engineer)
- **Contexte** : le plan prévoit « Google ou code e-mail ». La connexion Google demande un client
  OAuth (tâche manuelle 7), absent pour l'instant ; le plan prévoit ce repli.
- **Décision** :
  - Profil › Compte : l'utilisateur saisit son e-mail et reçoit un **code à 6 chiffres** valable
    10 minutes. Pas de mot de passe ni de lien à ouvrir dans un navigateur.
  - **Ajouter un e-mail** à la session anonyme la convertit : même utilisateur, rien ne bouge
    (achats, droits, favoris).
  - **Adresse déjà utilisée** : l'app propose de se connecter à ce compte avec un code, puis
    applique ADR-055.
  - **E-mails** : modèle unique `web/public/email/code.html` (code dans l'objet et le texte),
    dans la langue de l'app (`locale` des métadonnées de l'utilisateur), lu par le service
    d'authentification. Un code ne sert qu'une fois ; envois et essais sont limités par le
    service d'authentification.
  - **Connexion Google** : ajoutée quand le client OAuth existera (tâche 7). La session anonyme se
    lie de la même façon (`linkIdentity`).
  - **Client d'authentification de l'app en flux « implicite »** : avec des codes, aucune page ne
    revient vers l'app, donc aucun vérificateur PKCE à garder. Le flux PKCE, par défaut dans le
    client Dart, exigeait un stockage dédié et bloquait la demande de code avant tout envoi
    (constaté sur l'émulateur, couvert depuis par `account_api_test.dart`).
- **Alternatives écartées** : lien magique (s'ouvre souvent dans un autre navigateur que l'app) ;
  mot de passe (à retenir, à réinitialiser, plus de surface d'attaque).
- **Conséquences** : en production, il faut un SMTP réel et le modèle d'e-mail recopié dans le
  service d'authentification (tâche manuelle).
- **Impact** : fonctionnel (moyen).

---

## ADR-051 — Responsable de traitement, contact et pages publiques (Q5)

- **Date** : 2026-12-10
- **Statut** : Accepté — réponse de l'utilisateur à Q5
- **Décideur** : utilisateur (Q5), mise en œuvre Claude
- **Contexte** : §19 demande une politique de confidentialité accessible depuis l'app et à une
  adresse publique ; Google Play exige aussi une page de suppression de compte.
- **Décision** :
  - Responsable de traitement : **Kelenix**.
  - E-mail de contact **provisoire** `privacy@kelenix.invalid` : le domaine `.invalid` ne peut
    recevoir aucun e-mail. Il est à remplacer avant publication (tâche manuelle).
  - Adresse publique : **sous-domaine de kelenix.com** (`https://keyzavia.kelenix.com`).
  - Pages statiques dans `web/` : `privacy.html`, `delete-account.html`, en français, anglais et
    italien, la langue suivant le navigateur ou `?lang=`. Servies localement par le service
    Docker `web` (port 3002), qui fournit aussi le modèle d'e-mail.
  - Profil › Confidentialité ouvre la politique ; l'adresse vient de la configuration de build
    (`WEB_URL`).
- **Alternatives écartées** : GitHub Pages (prévu au plan ; le sous-domaine Kelenix a été choisi) ;
  politique intégrée dans l'app seulement (Google Play exige une URL).
- **Conséquences** : mise en ligne du sous-domaine, adresse de contact réelle, et vérification
  que l'hébergement est bien dans l'Union européenne (la politique l'affirme) : tâches manuelles
  validées par l'utilisateur.
- **Impact** : légal (fort).

---

## ADR-050 — Écran Premium et avantages de Keyzavia Plus (INTAKE §11, §12.1, §14)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : product-manager, ui-ux-designer)
- **Contexte** : le parcours d'abonnement de §14 (avantages → offre → paiement Google Play →
  validation → activation) doit rester non intrusif. Google Play exige d'annoncer clairement le
  renouvellement automatique et la façon de résilier.
- **Décision** :
  - L'écran Premium (`/premium`) présente les avantages de §12.1 : thèmes premium, polices et
    sons, packs de stickers, aucune publicité, Studio sans limite, nouveautés premium. Il affiche
    le prix lu chez Google Play, « par mois », et le bouton S'abonner.
  - Il donne aussi les mentions : renouvellement automatique chaque mois, résiliation à tout
    moment dans Google Play, accès gardé jusqu'à la fin du mois payé, achats définitifs conservés
    sans abonnement (§12.3). Il propose « Gérer mon abonnement » (la page des abonnements de
    Google Play) et « Restaurer mes achats ».
  - Pour un abonné, il montre l'état : date de renouvellement, date de fin après résiliation,
    problème de paiement (grâce, suspension) ou paiement en attente.
  - On y accède par le bouton Keyzavia Plus de l'accueil, le Profil, « Découvrir Keyzavia Plus »
    sur un contenu premium verrouillé et l'avertissement « Inclus avec Keyzavia Plus » du Studio.
    Aucune fenêtre surgissante.
  - Un abonné n'a plus les limites gratuites du Studio (ADR-039). « Mes achats » montre
    l'abonnement en tête de liste.
  - En développement seulement, l'écran porte le panneau de simulation de l'abonnement (ADR-049).
- **Alternatives écartées** : un tableau comparatif Free / Plus (illisible sur un téléphone) ;
  proposer Plus en plein écran au lancement (intrusif, §14).
- **Conséquences** : les textes de l'écran sont traduits (fr, en, it). L'offre n'apparaît que si
  Google Play vend le produit (`kz_plus`, tâche 14).
- **Impact** : fonctionnel, financier, légal (mentions d'abonnement).

---

## ADR-049 — Notifications Google Play (RTDN) et simulation de l'abonnement

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : backend-engineer, security-engineer)
- **Contexte** : un renouvellement, une résiliation ou un remboursement se produisent chez Google
  Play, sans que l'application soit ouverte. Google les signale par des notifications en temps
  réel (RTDN) via Pub/Sub. En développement, il faut pouvoir rejouer chaque cas sans compte
  Google.
- **Décision** :
  - La fonction `play-notifications` reçoit les notifications de Pub/Sub (mode « push »). Son URL
    porte un jeton secret (`PLAY_NOTIFICATIONS_TOKEN`, généré dans `.env`), comparé en temps
    constant. Le nom du package est vérifié.
  - Une notification n'est qu'un signal : le serveur relit l'état chez Google Play avant
    d'écrire, si bien qu'une fausse notification ne peut rien accorder.
  - Pour un abonnement, chaque type de notification devient un événement (ADR-048). Un jeton
    encore inconnu est ignoré : l'application le fera vérifier.
  - Un achat annulé ou remboursé (`voidedPurchaseNotification`) est marqué remboursé et ses
    droits révoqués ; cela vaut pour les achats définitifs comme pour l'abonnement.
  - La notification de test de la Play Console est seulement journalisée.
  - La fonction répond 200 quand le message est traité ou sans objet, et 500 sur une erreur
    passagère, pour que Pub/Sub réessaie. L'identifiant du message rend chaque événement unique.
  - Simulation (développement seulement, ADR-008) :
    - `mock-play` vend aussi l'abonnement, avec un paiement normal, en attente ou refusé.
    - L'état « côté Google » est gardé dans un dossier privé du stockage (`mock-play`), créé par
      la simulation elle-même.
    - `mock-play/event` fait vivre l'abonnement, puis envoie la notification comme Google : renouveler, paiement
      refusé (grâce), suspendre, rétablir, résilier, réactiver, expirer, payer ou abandonner un
      paiement en attente, rembourser, révoquer.
    - Le panneau de simulation de l'application n'existe que dans la variante `dev` (`lib/dev/`).
    - `npm run test:subscriptions` rejoue chaque scénario de bout en bout.
- **Alternatives écartées** :
  - Vérifier le jeton OIDC de Pub/Sub : plus de code pour le même résultat, puisque le serveur
    relit l'état chez Google.
  - Interroger Google Play pour chaque abonnement à intervalle fixe : quota de l'API, retard.
  - Une table de simulation dans la base : elle existerait aussi en production.
  - L'horloge accélérée des testeurs Google : scénarios lents et non reproductibles.
- **Conséquences** : en production, il faut créer le sujet Pub/Sub et son abonnement « push »
  vers `…/functions/v1/play-notifications?token=…` (tâche 5).
- **Impact** : financier (remboursements), sécurité.

---

## ADR-048 — Keyzavia Plus : cycle de vie de l'abonnement et droits (INTAKE §12.3)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : backend-engineer, mobile-architect)
- **Contexte** : le MVP vend Keyzavia Plus au mois. §12.3 liste dix situations à gérer :
  souscription, renouvellement, annulation, expiration, paiement en attente, paiement refusé,
  remboursement, restauration, période de grâce et révocation. Le clavier fonctionne sans réseau
  (ADR-044) et sert tous les jours sans que l'application soit ouverte.
- **Décision** :
  - **Offre** : une seule, `kz_plus`, mensuelle à renouvellement automatique. L'hebdomadaire et
    l'annuelle sont des évolutions.
  - **Source de vérité** : Google Play. Le serveur lit l'état de l'abonnement (API
    `subscriptionsv2`) quand l'application le fait vérifier et à chaque notification (ADR-049).
    Il ne croit jamais l'application. Il acquitte l'abonnement : sans cela, Google le rembourse
    au bout de 3 jours.
  - **États de Google Play** :

    | État chez Google Play | État enregistré | Accès à Plus |
    |---|---|---|
    | actif | `active` | oui |
    | période de grâce | `grace_period` | oui, jusqu'à la fin de la grâce |
    | résilié | `canceled` | jusqu'à la fin du mois payé |
    | suspendu | `on_hold` | non |
    | en pause | `paused` | non |
    | expiré, ou paiement en attente abandonné | `expired` | non |
    | paiement en attente | `pending` | non |
    | révoqué ou remboursé | `revoked` | non, droit révoqué |
  - **Droit `plus`** : un seul par abonnement. Sa fin est l'échéance donnée par Google tant que
    l'accès dure, et le moment présent sinon. Les achats définitifs et la suppression des
    publicités ne dépendent jamais de l'abonnement (§12.3).
  - **Événements** : chacun est noté une fois dans `subscription_events`. Le numéro de commande
    identifie un paiement, l'identifiant de notification identifie les autres événements. Le prix
    de référence est gardé quand l'API ne donne pas le prix payé.
  - **Paiement en attente** : il est enregistré, sans droit, pour qu'une notification puisse le
    terminer sans l'application.
  - **Réabonnement** : un jeton qui en remplace un autre (`linkedPurchaseToken`) reste au même
    utilisateur.
  - **Hors ligne** : tant que l'abonnement est actif avec renouvellement automatique, la copie
    signée garde Plus jusqu'à sa propre échéance (30 jours), au lieu de s'arrêter à la date de
    renouvellement. Dès qu'il est résilié, en grâce ou suspendu, elle s'arrête à la date de
    Google.
  - **Fin de Plus** :
    - Le clavier repasse seul au dernier thème gratuit (ADR-044). L'application suit et prévient
      l'utilisateur.
    - Elle remet aussi la police et le son du thème quand ceux choisis étaient réservés.
    - Le clavier n'affiche plus un pack de stickers premium sans droit.
    - Les thèmes déjà créés dans le Studio restent à l'utilisateur ; seules la création d'un
      nouveau thème et les options Plus retrouvent les limites gratuites.
- **Alternatives écartées** :
  - Croire le résultat d'achat transmis par l'application : falsifiable.
  - Arrêter Plus à la date de renouvellement dans la copie hors ligne : un abonné qui n'ouvre pas
    l'application perdrait ses thèmes chaque mois.
  - Une actualisation des droits en arrière-plan (WorkManager) : plus lourde, gardée pour plus
    tard.
- **Conséquences** :
  - Un abonné qui résilie puis n'ouvre plus l'application peut garder Plus dans le clavier
    jusqu'à 30 jours. Ce sont des contenus cosmétiques.
  - En production, il faut les notifications Google Play (tâche 5) et le produit `kz_plus` dans
    la Play Console (tâche 14).
- **Impact** : financier, fonctionnel, légal (droits des abonnés).

---

## ADR-047 — Publicités : emplacements, consentement et règles (INTAKE §13)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : product-manager, security-engineer)
- **Contexte** : INTAKE §13 fixe quatre formats et leurs règles : jamais pendant la frappe ni dans
  le clavier, jamais pour un abonné ou après la suppression des publicités, interstitiels
  espacés et jamais au milieu d'une action importante, consentement respecté, publicités de test
  en développement. Les utilisateurs ont 13 ans ou plus, avec une tranche d'âge (Q3).
- **Décision** :
  - **Emplacements** : bannière adaptative en bas d'**Explorer** (boutique de thèmes) ; publicité
    **native** dans la galerie de **stickers** (3ᵉ position, étiquetée « Publicité ») ;
    **interstitiel** en quittant la page d'un thème ; **vidéo récompensée** seulement à la
    demande, sur la page d'un thème premium éligible.
  - **Interstitiel** : au plus un toutes les 4 min (`app_settings.ads.interstitialMinIntervalSeconds`,
    240 par défaut), compté depuis le démarrage, jamais pendant un achat ou un téléchargement.
  - **Consentement** : Google UMP avant toute demande de publicité (formulaire si nécessaire),
    « Choix publicitaires » dans Confidentialité quand la réglementation l'exige. Pour un
    utilisateur mineur : publicités non personnalisées, traitement « adolescent », contenus
    classés T au plus.
  - **Sans publicité** : achat « Supprimer les publicités » ou Keyzavia Plus → le SDK n'est même
    pas initialisé (ni consentement, ni requête), vidéo récompensée comprise.
  - Chaque format peut être coupé à distance (`app_settings.ads`). Le clavier (processus séparé,
    sans réseau) n'affiche jamais de publicité.
  - **Identifiants** : publicités de test de Google en `dev` ; en `prod`, `ADMOB_*_ID` passés au
    build (`--dart-define`), sans valeur par défaut : sans eux, aucune publicité.
- **Alternatives écartées** : interstitiel au lancement (interrompt l'utilisateur) ; publicité
  dans le clavier (interdit par §13 et par la confidentialité du clavier) ; vidéo récompensée
  pour un utilisateur sans publicité (ce serait une publicité de plus).
- **Conséquences** : la permission `AD_ID` et les API Attribution / Topics arrivent avec le SDK
  Google ; elles devront être déclarées dans « Sécurité des données » (Inc-13). Les règles
  testables (intervalle, pas de pub sans consentement ou après suppression) sont couvertes par
  `billing_test.dart`.

---

## ADR-046 — Vidéo récompensée vérifiée par le serveur (SSV)

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Note** : le numéro ADR-045 est pris par la décision d'hébergement de la branche
  `chore/supabase-cloud` (pas encore fusionnée).
- **Décideur** : Claude (rôles : backend-engineer, security-engineer)
- **Contexte** : INTAKE §13 : débloquer certains thèmes premium 24 h après une vidéo regardée
  volontairement, vérifier la récompense avant d'accorder le droit, prévenir à l'expiration et
  revenir au dernier thème gratuit. L'application ne doit pas pouvoir s'accorder un droit seule.
- **Décision** :
  - La vidéo est demandée avec l'identifiant de l'utilisateur et le thème visé. AdMob appelle
    ensuite `ad-reward` (vérification côté serveur) ; la signature ECDSA est contrôlée avec les
    clés publiées par Google (`ADMOB_SSV_KEYS_URL`), puis `billing_record_reward` accorde le
    thème.
  - Règles en base, en une transaction : thème publié, premium et `reward_eligible` ; au plus
    `rewards.dailyLimit` (3) récompenses sur 24 h glissantes, pour `rewards.durationHours` (24) ;
    une seule fois par transaction AdMob (AdMob réessaie) ; un verrou par utilisateur empêche
    deux vidéos simultanées de dépasser la limite.
  - L'application attend la confirmation du serveur (jusqu'à 12 s) avant d'annoncer le déblocage.
    À l'échéance, elle remet le dernier thème gratuit et le dit (ADR-044).
  - En développement, les publicités de test n'appellent jamais notre serveur : `mock-admob`
    joue le rôle d'AdMob (liste de clés et rappel signé de la même façon).
- **Alternatives écartées** : se fier au rappel `onUserEarnedReward` de l'application (falsifiable) ;
  limite comptée par jour calendaire (contournable autour de minuit).
- **Conséquences** : en production, renseigner l'URL de rappel SSV dans AdMob et
  `ADMOB_SSV_KEYS_URL` ; `mock-admob` est refusé dès que `KEYZAVIA_ENV=production` (ADR-008).

---

## ADR-045 — Hébergement : projet Supabase Cloud « Keyzavia » (Paris)

- **Date** : 2026-12-10
- **Statut** : Remplacé par l'ADR-057 (2026-12-10)
- **Décideur** : l'utilisateur (création du projet, puis passage au plan gratuit) ; Claude
  (configuration)
- **Contexte** : l'utilisateur veut essayer l'application sur son téléphone avec une vraie base,
  sans câble ni serveur sur son PC. Q4 (hébergement) restait ouverte.
- **Décision** : projet Supabase Cloud `Keyzavia` (`tpgnbsganxpvgphnnzxz`), région Paris
  (`eu-west-3`). Créé le 2026-12-10 dans l'organisation « Application Mobile » (plan Pro, calcul
  Micro), il a été transféré le même jour, à la demande de l'utilisateur, dans l'organisation
  gratuite « Kelenix's Org » (calcul Nano) : l'abonnement Pro ne doit rien coûter de plus.
  L'adresse, la référence et les clés n'ont pas changé : l'APK déjà construit reste valable. Il reçoit les
  migrations et les fonctions des étapes terminées, les réglages et le catalogue de démonstration
  (thèmes, polices, stickers et leurs fichiers), mais ni faux utilisateurs, ni fausse activité, ni
  comptes administrateurs de test. Configuration versionnée dans `backend/supabase/config.toml`,
  alignée sur la pile Docker : connexion anonyme, liaison manuelle des comptes, code e-mail à
  6 chiffres valable 10 minutes, mots de passe de 12 caractères, TOTP, API limitée au schéma
  `public`. Les fonctions vérifient elles-mêmes leur appelant (`verify_jwt = false`).
- **Alternatives écartées** : téléphone relié au PC par `adb reverse` (câble obligatoire, PC
  allumé) ; VPS auto-hébergé (maintenance) ; rester dans l'organisation Pro (environ 10 USD/mois
  de calcul en plus, le crédit de calcul inclus étant déjà pris par les autres projets).
- **Conséquences** :
  - aucun coût ; en contrepartie, limites du plan gratuit : pause automatique après une semaine
    sans activité (le relancer avec « Restore » dans le tableau de bord), pas de sauvegarde
    quotidienne, 500 Mo de base et 1 Go de fichiers. Il faudra repasser sur un plan payant avant
    la publication (Inc-13) ;
  - le compte Supabase est à sa limite de deux projets gratuits actifs (Keyzavia et Melodya) ;
  - les hooks de vérification du mot de passe et du code TOTP (blocage après 5 échecs,
    ADR-040) exigent le plan Team : le back-office ne doit pas viser ce projet avant une
    solution (plan Team ou blocage côté back-office) ;
  - l'envoi d'e-mails intégré de Supabase ne livre que les membres de l'organisation et quelques
    messages par heure : un SMTP (tâche 10) est nécessaire avant d'ouvrir les comptes à d'autres ;
  - le catalogue de démonstration (`is_demo`) sera remplacé par le vrai catalogue avant la
    publication (Inc-13).
- **Impact** : financier (nul), technique (moyen).

---

## ADR-044 — Droits hors ligne : jeton signé vérifié par le clavier

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : mobile-architect, security-engineer)
- **Contexte** : un thème acheté doit rester utilisable hors ligne, mais le clavier n'a pas de
  réseau (H15) et ses fichiers ne doivent pas suffire à utiliser un thème premium : copier un
  thème ou modifier un fichier ne doit pas débloquer quoi que ce soit.
- **Décision** :
  - La fonction `entitlements` renvoie les droits en vigueur et leur copie signée : un jeton
    compact ES256 (ECDSA P-256, `kid` `rights-1`) valable 30 jours, avec pour chaque droit sa
    portée (`plus`, `remove_ads`, `content`), le contenu visé, sa source et sa fin.
  - L'application le range dans ses préférences et le remet au clavier (`rights.jwt`). À côté d'un
    thème qui demande un droit, elle écrit `theme/license.json` et garde le thème gratuit qu'il
    remplace dans `fallback/`.
  - Le clavier vérifie la signature avec la clé publique inscrite dans le manifeste au build
    (`RIGHTS_PUBLIC_KEY`), l'échéance du jeton et celle du droit. Sans droit valable, il affiche le
    thème de secours. Une horloge reculée est neutralisée par un repère « plus grande heure
    vue ».
  - L'application renouvelle le jeton à chaque démarrage en ligne (avec la restauration des
    achats). À l'échéance d'un droit, elle le constate sur place, sans réseau, et rend le thème
    gratuit.
- **Alternatives écartées** : Ed25519 (indisponible avant Android 13, minSdk 24) ; HMAC (le
  secret serait dans l'APK) ; demander au serveur à chaque ouverture du clavier (pas de réseau
  dans le clavier, et inutilisable hors ligne).
- **Conséquences** : un utilisateur hors ligne plus de 30 jours retombe sur ses thèmes gratuits
  jusqu'à sa prochaine connexion. La clé privée (`RIGHTS_SIGNING_KEY`) ne vit que dans les
  fonctions serveur ; changer de clé demandera un nouveau `kid` et une nouvelle version de
  l'application.

---

## ADR-043 — Achats Google Play vérifiés par le serveur, simulés en développement

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : backend-engineer, security-engineer)
- **Contexte** : INTAKE §12.2 et §14 : vérifier chaque achat côté serveur avant d'accorder un
  droit, l'acquitter, restaurer les achats ; aucun vrai paiement pendant le développement
  (ADR-008).
- **Décision** :
  - L'application passe par Play Billing (`in_app_purchase`) puis envoie le jeton d'achat à
    `purchase-verify`. Celle-ci interroge l'API Google Play Developer (compte de service), refuse
    un achat annulé, remboursé ou d'un autre produit, l'enregistre une seule fois par jeton
    (`billing_record_purchase`, appelable seulement par le rôle de service), accorde ses droits,
    l'acquitte, puis répond avec le jeton de droits (ADR-044). Un achat « en attente » ne donne
    rien tant qu'il n'est pas payé.
  - **Restaurer** = renvoyer les achats que Google Play connaît : l'opération est idempotente et
    rattache l'achat à l'utilisateur qui le présente (nouveau téléphone, réinstallation).
  - **Développement** : `mock-play` joue la boîte de dialogue de Google Play (« Achat simulé :
    aucun paiement réel ») et signe un jeton que `purchase-verify` vérifie comme un vrai. Ce code
    n'existe que dans la variante `dev` de l'application (`lib/dev/`) et le serveur refuse les
    simulations en production (ADR-008).
  - Le prix affiché vient du magasin ; faute de prix payé dans l'API, le prix de référence du
    produit est conservé avec sa provenance.
- **Alternatives écartées** : se fier au résultat de l'achat côté application (falsifiable) ;
  RevenueCat ou autre intermédiaire payant ; compte Google Play de test obligatoire pour
  développer.
- **Conséquences** : en production, il faut le compte de service Google Play
  (`GOOGLE_PLAY_SERVICE_ACCOUNT`) et les produits créés dans la Play Console (tâches 5 et 14).
  « Mes achats » liste les achats vérifiés ; les remboursements et révocations arrivent avec
  les notifications Google Play (RTDN) à l'Inc-10.

---

## ADR-042 — Tableau de bord du back-office : définitions des indicateurs

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôle : product-manager)
- **Contexte** : INTAKE §15.2 demande installations, utilisateurs actifs, claviers activés,
  téléchargements, achats, abonnements, conversion et thèmes populaires, avec des filtres de
  période. Ces mots doivent avoir un sens unique pour être comparés d'un mois à l'autre.
- **Décision** : une seule fonction `admin_dashboard(days)` (session `aal2` obligatoire), périodes
  7, 30, 90 et 365 jours comptées en jours entiers jusqu'à aujourd'hui :
  - **installations** : appareils vus pour la première fois dans la période ;
  - **actifs** aujourd'hui / sur 30 jours / sur la période : utilisateurs anonymes distincts vus ;
  - **claviers activés** : appareils dont le clavier a été activé dans la période ;
  - **téléchargements** : thèmes téléchargés (une ligne par téléchargement) ;
  - **achats** : achats à l'état « acheté » ; **abonnements actifs** : actifs, en délai de grâce
    ou résiliés mais pas encore expirés, à l'instant présent ;
  - **conversion** : acheteurs (achat ou abonnement commencé dans la période) ÷ actifs de la
    période ; **thèmes en ligne** : publiés ou programmés dont la date est passée.
  Chaque carte explique sa définition au survol. Les comptes sont anonymes : aucune donnée
  personnelle n'est affichée.
- **Alternatives écartées** : outil d'analytics externe (données envoyées à un tiers, H10) ;
  calcul dans le navigateur (il faudrait lire toutes les lignes brutes).
- **Conséquences** : les chiffres de l'Inc-9 (achats réels) et de l'Inc-11 (statistiques
  consenties) s'ajouteront à ces mêmes définitions.
- **Impact** : fonctionnel (faible).

---

## ADR-041 — Back-office : préparation et publication des contenus

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôles : backend-architect, security-engineer)
- **Contexte** : INTAKE §15.3-15.4 et §15.7 : créer, prévisualiser, publier tout de suite ou à
  une date, archiver ; fichiers validés ; « thème publié depuis l'admin et visible dans l'app sans
  nouvelle version ». Exigence : « Ne pas permettre à un administrateur de modifier
  arbitrairement le statut d'un paiement réel ».
- **Décision** :
  - **Images faites dans le navigateur** avec le moteur partagé `shared/theme-schema` (celui des
    thèmes de démonstration) : aperçu 1080 px et miniature 540 px en PNG, avec la vraie police du
    thème intégrée à l'image. Le fond choisi est réduit à 1 440 px et ré-encodé en JPEG (aucune
    donnée cachée conservée). Les aperçus sont publics (`catalog`), le fond reste un contenu
    payant (`content`, servi par `content-download`, ADR-032).
  - **Fichiers vérifiés par leur contenu**, jamais par leur nom : PNG, JPEG, WebP, TTF ou OTF
    seulement. Une police dont la licence interdit l'intégration (fsType « restricted ») est
    refusée ; sa famille et sa licence sont lues dans le fichier.
  - **Versions** : un brouillon ou un thème programmé réécrit ses images ; un thème publié ou
    archivé dont l'apparence change passe à la version n + 1 (les téléphones voient la mise à
    jour, les fichiers de la version précédente restent pour ceux qui l'ont installée). La ligne
    du thème est mise à jour en dernier : elle ne désigne jamais des fichiers absents.
  - **Règles dans la base** (pas seulement dans l'écran) : un thème publié ou programmé doit avoir
    ses images ; une police en ligne, son aperçu ; un pack de stickers en ligne, sa couverture ;
    l'identifiant est figé après la première publication.
  - **Statuts** : Programmer (date ; la tâche planifiée de la base publie à l'heure dite), Publier,
    Archiver, Remettre en ligne, chacun confirmé. Rien n'est supprimé depuis le back-office :
    archiver retire du catalogue sans rien retirer à ceux qui l'ont déjà.
  - **Produits** : l'éditeur crée ou relie le produit Google Play d'un thème vendu seul ; il ne
    touche jamais aux packs qui contiennent plusieurs contenus. Les achats et abonnements sont en
    lecture seule : ni écran ni règle d'accès ne permet de les modifier.
  - **Stickers** : PNG de 512 px au plus ; la couverture du pack est nommée d'après son contenu
    (empreinte), pour que les téléphones la rechargent quand elle change.
- **Alternatives écartées** : images faites par une Edge Function (moteur de rendu et polices à
  installer côté serveur, pour le même résultat) ; suppression définitive des contenus (casserait
  les thèmes déjà installés et l'historique des achats).
- **Conséquences** : publier ne demande aucune nouvelle version de l'application (vérifié sur
  l'émulateur). Les produits doivent aussi exister dans la Play Console
  (`docs/manual-tasks.md`).
- **Impact** : fonctionnel, sécurité, financier (moyen).

---

## ADR-040 — Back-office : connexion à deux facteurs, blocage et en-têtes de sécurité

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôle : security-engineer)
- **Contexte** : INTAKE §15.1 : authentification administrateur, double authentification, limite
  des tentatives, récupération de mot de passe, rôles. Le back-office peut publier dans
  l'application de tous les utilisateurs.
- **Décision** :
  - **E-mail + mot de passe, puis code TOTP** (application d'authentification), obligatoire :
    il est configuré à la première connexion. Toute écriture et toute lecture sensible demandent
    une session `aal2` dans les règles RLS ; sans le code, on ne lit que sa propre ligne
    d'administrateur. Un compte sans rôle actif est déconnecté aussitôt.
  - **Blocage par compte** : 5 échecs en 15 minutes (mot de passe ou code) bloquent l'étape,
    même avec le bon mot de passe, par les crochets de GoTrue (`password_attempt_hook`,
    `totp_attempt_hook`).
  - **Session** : fermée après 30 minutes d'inactivité ; tout ce qui a été lu est effacé de la
    mémoire à la déconnexion. Récupération par e-mail avec un message neutre (n'indique pas si le
    compte existe) ; nouveau mot de passe de 12 caractères au moins.
  - **Rôles** : `admin` gère le contenu et la configuration ; seul `super_admin` gère les
    administrateurs et les rôles.
  - **Service** : image nginx sans droits root ; `/config.js` ne contient que l'adresse de l'API
    et la clé publique. En-têtes : CSP stricte (`script-src 'self'`, aucune page tierce, aucun
    cadre), `nosniff`, `no-referrer`, `noindex`. Port lié à 127.0.0.1.
- **Alternatives écartées** : code par SMS (coût, détournement de carte SIM) ; blocage par
  adresse IP dans Kong (adresses partagées, contournable) ; session dans un cookie via un serveur
  dédié (un service de plus pour le MVP ; la CSP limite le risque de la session du navigateur).
- **Conséquences** : un administrateur qui perd son téléphone doit être réinitialisé par un
  super administrateur (procédure dans `docs/manual-tasks.md`).
- **Impact** : sécurité (fort).

---

## ADR-039 — Studio : limites gratuites lues dans `app_settings`, réglages « avancés » définis

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôle : product-manager)
- **Contexte** : H6 limite la version gratuite du Studio à 3 thèmes, 2 couleurs de dégradé,
  3 formes de touches et aucun effet avancé. Keyzavia Plus (Inc-10) n'existe pas encore et le
  back-office (Inc-8) doit pouvoir changer ces valeurs sans nouvelle version de l'application.
- **Décision** : l'application lit `free_limits` dans `app_settings`, téléchargé avec le
  catalogue (valeurs de H6 si le catalogue n'a jamais été reçu) : `customThemes` (3),
  `gradientColors` (2), `keyShapes` (arrondie, carrée, pilule), `advancedEffects` (faux),
  `radialGradients` (faux, clé facultative). Sont « avancés » les effets Halo et Onde ; Aucun et
  Rebond restent libres. Le dégradé circulaire suit les dégradés multicolores. Un réglage réservé
  porte le badge Plus et explique « Inclus avec Keyzavia Plus » ; il ne s'enregistre pas. La limite
  de thèmes est vérifiée en touchant « Créer un thème » et de nouveau à l'enregistrement. Couleurs,
  transparence, bordure, ombre, luminosité, police gratuite, son et vibration sont libres.
- **Alternatives écartées** : valeurs écrites en dur (un changement de limite demanderait une
  nouvelle version) ; tout débloquer jusqu'à l'Inc-10 (le parcours gratuit ne serait pas testé).
- **Conséquences** : l'Inc-10 n'aura qu'à lever ces limites pour un abonné. Un thème créé reste
  utilisable même si les limites baissent ensuite. Les polices et sons premium du Studio suivent
  les mêmes droits que dans Polices et Sons (ADR-036).
- **Impact** : fonctionnel, financier (faible).

---

## ADR-038 — Studio : aperçu par le vrai clavier, photos qui ne quittent jamais le téléphone

- **Date** : 2026-12-10
- **Statut** : Accepté
- **Décideur** : Claude (rôle : mobile-architect)
- **Contexte** : INTAKE §9 décrit 12 étapes (photo, couleur ou dégradé → recadrage → luminosité →
  couleurs → forme → transparence → bordures → police → sons et vibrations → essai → enregistrer
  → appliquer). Exigence : « Ne jamais transmettre une photo personnelle sans consentement
  explicite » ; H11 : les thèmes du Studio restent sur l'appareil.
- **Décision** :
  - **Aperçu** : la vue Kotlin du clavier elle-même (`KeyboardPreview`) est affichée dans
    l'éditeur par une `PlatformView` (`keyzavia/keyboard_preview`). Chaque réglage s'y voit
    aussitôt, les touches s'essaient (texte affiché au-dessus, gardé en mémoire, jamais
    enregistré), le son et la vibration du thème jouent. L'image du thème (`picture.png`,
    540 px comme le catalogue) est dessinée par cette même vue à l'enregistrement.
  - **Photo** : sélecteur de photos d'Android (`ACTION_PICK_IMAGES`, sinon
    `ACTION_GET_CONTENT`), **sans aucune permission** : l'application ne voit que la photo choisie.
    Elle est copiée réduite (2 048 px au plus, redressée selon l'EXIF), puis recadrée en JPEG à la
    taille du clavier par Android. Aucun code du Studio n'utilise le réseau.
  - **Rangement** : un dossier par thème dans les fichiers privés (`files/studio/<id>/` :
    `studio.json` écrit en dernier, `photo.jpg`, `background.jpg`, `picture.png`) ; les
    brouillons dans le cache, effacés en quittant l'éditeur. Appliquer copie `background.jpg` et
    `theme.json` (format ADR-005) dans le dossier du clavier, comme un thème téléchargé.
  - **Sauvegarde** : `android:allowBackup="false"` : ni les photos ni les autres données de
    l'application ne partent dans la sauvegarde Google Drive.
- **Alternatives écartées** : aperçu redessiné en Flutter (deux rendus à garder identiques, l'essai
  des touches et du son impossible) ; permission `READ_MEDIA_IMAGES` (accès à toute la galerie,
  inutile) ; recadrage en Dart (décodage lent et gourmand en mémoire pour une grande photo) ;
  sauvegarde Google en excluant seulement le Studio (règles différentes selon les versions
  d'Android, facile à casser).
- **Conséquences** : après une réinstallation, les réglages et les thèmes créés sont perdus ;
  le transfert d'appareil à appareil d'Android 12+ peut encore copier les données vers le nouveau
  téléphone de l'utilisateur (sans serveur). L'aperçu n'existe que sur Android (iOS hors MVP). La
  police et le son choisis dans Polices et Sons passent toujours avant ceux du thème (ADR-036) : le
  Studio le signale et propose de revenir à ceux du thème.
- **Impact** : légal (confidentialité), fonctionnel.

---

## ADR-037 — Aperçus des thèmes : clavier français et vraie barre d'outils

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : ui-ux-designer)
- **Contexte** : ADR-021 prévoyait de mettre à jour avec l'Inc-6 les aperçus générés des thèmes. Ils
  montraient une barre d'outils provisoire (menu, emoji, sticker, palette, réglages), une touche
  emoji au lieu de la virgule et des lettres QWERTY. Un aperçu est une seule image pour les trois
  langues de l'application.
- **Décision** : le générateur (`shared/theme-schema/src/render-svg.ts`) dessine la barre du vrai
  clavier (emoji, sticker, « Aa », thèmes, langue, réglages), la rangée du bas
  `?123 , espace . Entrée` et la disposition demandée avec son badge de langue (AZERTY → FR,
  QWERTY → EN). Les aperçus du catalogue (`npm run demo`) sont rendus en AZERTY : le français est la
  première langue du MVP (INTAKE §6.2).
- **Alternatives écartées** : une image par langue (trois fois plus de fichiers à produire, stocker
  et télécharger, alors que la fiche du thème permet déjà d'essayer le vrai clavier, ADR-029).
- **Conséquences** : une personne qui écrit en anglais ou en italien voit des miniatures AZERTY ;
  son clavier suit ses langues. Après une modification du générateur : `npm run demo` puis
  `npm run reset`.
- **Impact** : fonctionnel (faible).

---

## ADR-036 — Polices et sons : police des touches et texte stylisé séparés, choix au-dessus du thème

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : product-manager)
- **Contexte** : §10 et §11 demandent des polices sans jamais laisser croire que Keyzavia change la
  police des autres applications, et des sons de touches. Android ne permet à aucun clavier de
  changer la police d'une autre application.
- **Décision** :
  - L'écran Polices sépare deux choses. **Police des touches** : elle dessine les touches de
    Keyzavia ; une police téléchargée est copiée dans `fonts/<slug>.ttf` et nommée dans
    `settings.json` (`keyFont`), elle passe avant celle du thème. **Texte stylisé** : le bouton
    « Aa » du clavier remplace les lettres tapées par des caractères Unicode (Gras, Italique,
    Calligraphie, Bulles, Machine à écrire, Contour) ; l'écran en donne les limites (certaines
    applications affichent des carrés, les lecteurs d'écran les lisent mal).
  - Un son choisi est copié dans `sounds/<slug>.wav` et nommé dans `settings.json` (`sound.id`) ; il
    passe avant celui du thème et active le son des touches. L'écran Sons le fait écouter dans
    l'application, pas dans le clavier.
  - Emojis, stickers et « Aa » n'apparaissent que dans les champs de texte ordinaires : jamais dans
    un mot de passe, un code ou un champ de chiffres.
  - L'application supprime la police ou le son que ni le thème ni les réglages n'utilisent plus.
  - Polices, sons et packs premium sont visibles avec la mention « Inclus dans Keyzavia Plus » ; le
    serveur refuse leur téléchargement sans droit (achats et abonnement : Inc-9 et Inc-10). Les
    licences OFL des polices du catalogue sont livrées dans l'application (À propos › Licences).
- **Alternatives écartées** : une option « changer la police partout » (impossible sans accès root,
  trompeuse, motif de refus sur Google Play).
- **Conséquences** : le texte stylisé reste du texte : il arrive dans toutes les applications, mais
  n'y est pas toujours lisible, ce que l'écran dit à côté des styles.
- **Impact** : fonctionnel (moyen), légal (faible).

---

## ADR-035 — Stickers : image insérée dans le champ, sinon partage vers l'application

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : mobile-architect)
- **Contexte** : §10 demande d'envoyer un sticker « dans les applications compatibles, sinon via le
  partage ». Le clavier n'a ni réseau (H15) ni presse-papiers (§19).
- **Décision** :
  - Si le champ accepte les images PNG (`EditorInfoCompat.getContentMimeTypes`), le clavier insère le
    sticker avec `InputConnectionCompat.commitContent` : il arrive en pièce jointe (vérifié dans
    Google Messages). Sinon il ouvre l'écran de partage de l'application en cours (`ACTION_SEND`
    vers son package), ou le sélecteur du système si elle ne reçoit pas d'images.
  - Le fichier est prêté par un `FileProvider` propre au clavier (`<applicationId>.stickers`, non
    exporté) limité au dossier `keyboard/stickers/` : l'application qui reçoit ne peut lire que ce
    sticker. Avant Android 7.1 (API 25), le clavier accorde lui-même ce droit de lecture.
  - Onglets : Favoris, Récents, puis un onglet par pack (9 au plus, les plus récents d'abord). Les
    images sont décodées hors du fil principal à la taille d'une case et gardées dans un cache
    limité à 1/8 de la mémoire du clavier. Sans pack, le panneau n'affiche que l'invitation à en
    télécharger.
- **Alternatives écartées** : passer par le presse-papiers (interdit, §19) ; écrire l'image dans la
  galerie (permission de stockage, fichiers laissés sur le téléphone) ; envoyer le sticker par le
  serveur (le clavier n'a pas de réseau).
- **Conséquences** : dans une application qui refuse les images dans son champ, l'utilisateur passe
  par le partage et choisit à nouveau la conversation. WhatsApp, Telegram et Instagram ne sont pas
  sur l'émulateur : à essayer sur un vrai téléphone (`docs/manual-tasks.md`).
- **Impact** : fonctionnel (moyen), sécurité (faible).

---

## ADR-034 — Favoris, récents et recherche des emojis et stickers : sur l'appareil seulement

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : security-engineer)
- **Contexte** : §10 demande favoris, récents et recherche ; §19 interdit d'enregistrer les frappes
  et les conversations.
- **Décision** :
  - Favoris : choisis dans l'application, écrits dans `favorites.json` (emojis ; stickers sous la
    forme `pack/sticker`). Le clavier les montre dans son premier onglet.
  - Récents : le clavier garde les 32 derniers emojis et les 32 derniers stickers envoyés, dans
    `noBackupFilesDir/keyboard/` (exclu des sauvegardes). Rien n'est retenu quand l'apprentissage
    est coupé ou interdit par le champ (navigation privée). « Effacer les mots appris et les
    récents » (Profil › Clavier) efface tout ensemble.
  - Recherche d'emojis : tapée avec les lettres du clavier, gardée en mémoire seulement, jamais
    écrite ni envoyée.
- **Alternatives écartées** : récents synchronisés avec le compte (donnée d'usage envoyée sans
  nécessité) ; historique des recherches (texte tapé conservé).
- **Conséquences** : les récents ne suivent pas l'utilisateur sur un autre téléphone.
- **Impact** : sécurité (faible), légal (faible).

---

## ADR-033 — Emojis : données Unicode et CLDR figées, dessinées par la police du téléphone

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : mobile-architect)
- **Contexte** : H14 (police emoji du système, métadonnées CLDR). Le clavier n'a pas de réseau
  (H15) ; l'application et le clavier doivent montrer les mêmes emojis.
- **Décision** : `npm run emoji` (`infrastructure/scripts/emoji/build-emoji.mjs`) produit
  `mobile/assets/emoji/` depuis `emoji-test.txt` d'Unicode 17.0 et les annotations CLDR 49
  (français, anglais, italien), versions figées pour un résultat reproductible. Ce sont des fichiers
  texte (environ 1 900 emojis, 9 catégories, jusqu'à 5 tons de peau, noms et mots-clés) lus par
  l'application et par le clavier (ressources Flutter de l'APK). Les emojis sont dessinés par la
  police du téléphone ; ceux qu'elle ne sait pas dessiner sont masqués (même test `hasGlyph` dans
  l'application et le clavier). Licence Unicode v3 livrée et affichée dans À propos.
- **Alternatives écartées** : embarquer une police emoji (environ 10 Mo de plus, et un dessin
  différent de celui que voit le destinataire) ; télécharger ces données à l'usage (le clavier n'a
  pas de réseau).
- **Conséquences** : nouvelle version d'Unicode = changer les deux versions dans le script, puis
  `npm run emoji`. Téléchargement des sources autorisé par l'utilisateur le 2026-12-09.
- **Impact** : technique (faible), légal (faible).

---

## ADR-032 — Une seule fonction de téléchargement pour tous les contenus : `content-download`

- **Date** : 2026-12-09
- **Statut** : Accepté — modifie ADR-027
- **Décideur** : Claude (rôle : backend-engineer)
- **Contexte** : ADR-027 a créé `theme-download`. L'Inc-6 ajoute trois contenus téléchargeables
  (packs de stickers, polices, sons) qui ont les mêmes besoins : vérifier le droit, compter le
  téléchargement, URL signées, empreinte SHA-256.
- **Décision** : `theme-download` devient `content-download` (`POST {kind, slug}`, `kind` =
  `theme`, `sticker_pack`, `font` ou `sound`), avec les règles d'ADR-027. Côté application, un seul
  `ContentDownloader` (dossier `.staging`, reprise, contrôle SHA-256, espace libre, `package.json`
  écrit en dernier). Rangement : thèmes dans `files/themes/<slug>/` ; packs de stickers directement
  dans `files/keyboard/stickers/<slug>/`, où le clavier les lit ; polices et sons dans
  `files/content/fonts|sounds/<slug>/`, copiés dans le dossier du clavier quand on les choisit.
- **Alternatives écartées** : une fonction par type de contenu (quatre copies du contrôle des droits
  à maintenir) ; contenus gratuits en fichiers publics (pas de compte des téléchargements, deux
  chemins différents à maintenir).
- **Conséquences** : un seul endroit pour la règle des droits et un seul code de téléchargement
  testé.
- **Impact** : technique (moyen), sécurité (faible).

---

## ADR-031 — Permission Internet pour l'application, trafic en clair limité au serveur local

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : security-engineer)
- **Contexte** : le catalogue (Inc-5) exige le réseau. Android accorde les permissions par
  application : le processus du clavier en hérite (limite déjà décrite dans `docs/keyboard.md`).
  En développement, le serveur Docker est joint en HTTP sur `10.0.2.2`.
- **Décision** : `INTERNET` déclarée dans le manifeste de l'application seulement ; le manifeste du
  clavier n'en déclare aucune et `PrivacyTest` interdit toute API réseau dans son code et ses
  dépendances. `network_security_config` refuse le trafic en clair ; la variante `dev` l'autorise
  uniquement pour `10.0.2.2`, `localhost` et `127.0.0.1`. Pas de `ACCESS_NETWORK_STATE` : l'absence de
  connexion se déduit de l'échec de la requête.
- **Alternatives écartées** : clavier dans un APK séparé sans Internet (deux applications à
  installer et à activer) ; HTTP en clair autorisé partout en dev (risque de fuite vers la prod).
- **Conséquences** : la garantie « le clavier ne contacte jamais Internet » repose sur le code et
  ses tests, à rappeler dans la fiche « Sécurité des données » (Inc-13).
- **Impact** : sécurité (moyen).

---

## ADR-030 — Favoris et choix de confidentialité gardés sur l'appareil jusqu'à l'Inc-11

- **Date** : 2026-12-09
- **Statut** : Accepté — modifie ADR-024
- **Décideur** : Claude (rôle : security-engineer)
- **Contexte** : ADR-024 prévoyait d'envoyer la tranche d'âge et le consentement aux statistiques
  au serveur avec la session anonyme (Inc-5). Aucune fonction serveur ne s'en sert avant les
  statistiques et le compte (Inc-11). Le serveur a déjà `favorites`, `profiles` et `consents`.
- **Décision** : les favoris (`favorites.themes`) et les choix de confidentialité restent dans les
  préférences de l'appareil. Ils seront envoyés en Inc-11, avec la liaison du compte et les
  statistiques qui les utilisent.
- **Alternatives écartées** : envoi dès maintenant (donnée personnelle conservée sans usage,
  contraire à la minimisation, RGPD art. 5.1.c).
- **Conséquences** : les favoris ne suivent pas encore l'utilisateur d'un téléphone à l'autre ;
  l'Inc-11 envoie l'état local au premier lien avec le serveur.
- **Impact** : légal (faible).

---

## ADR-029 — Fiche d'un thème : aperçu image, essai du vrai clavier, premium sans bouton

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : product-manager)
- **Contexte** : §8.2 demande un aperçu réel. Afficher le vrai clavier dans la page (vue native
  intégrée) n'est utile qu'avec un thème modifiable, c'est-à-dire dans le Studio (Inc-7). Les
  achats et l'abonnement arrivent en Inc-9 et Inc-10.
- **Décision** : la fiche montre l'aperçu `preview.png`, rendu depuis la configuration exacte du
  thème par le générateur ; dès que le thème est appliqué, un champ « Essaie le clavier ici » ouvre
  le vrai clavier. Un thème premium affiche « Inclus dans Keyzavia Plus » avec un cadenas, sans
  bouton, jusqu'à l'Inc-9/10. Un thème aussi inclus dans l'application (ADR-023) s'applique sans
  téléchargement : sa copie est mise à jour avec l'application.
- **Alternatives écartées** : clavier natif intégré dès l'Inc-5 (vue Android dans Flutter, coûteuse
  pour un résultat identique à l'image) ; bouton « Débloquer » qui ne mène nulle part.
- **Conséquences** : la vue native du clavier est construite en Inc-7 et réutilisée ici.
- **Impact** : fonctionnel (faible).

---

## ADR-028 — Tendances : téléchargements des 7 derniers jours

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : backend-engineer)
- **Contexte** : §11 demande une section « Tendances » distincte de « Populaires » (total des
  téléchargements). `downloads` n'est lisible que par son propriétaire (RLS).
- **Décision** : fonction `public.theme_trends(days default 7)`, `security definer`, qui ne renvoie
  que des comptes par thème (jamais d'utilisateur), pour les thèmes publiés, période bornée à 1-90
  jours, 50 lignes au plus. L'app trie « Tendances » par ce compte puis par popularité.
- **Alternatives écartées** : colonne recalculée par `pg_cron` (une tâche de plus pour la même
  information) ; lecture de `downloads` ouverte à tous (exposerait l'activité de chacun).
- **Conséquences** : testée par `04_catalog.sql` (5 tests pgTAP).
- **Impact** : technique (faible).

---

## ADR-027 — Téléchargement des thèmes : fonction `theme-download`, reprise et installation atomique

- **Date** : 2026-12-09
- **Statut** : Accepté — modifié par ADR-032 (la fonction s'appelle `content-download`)
- **Décideur** : Claude (rôle : backend-engineer + flutter-engineer)
- **Contexte** : §8.2 et §18 : téléchargement repris après coupure, intégrité vérifiée, espace
  disque géré, thème utilisable hors ligne ; les fichiers du bucket `content` sont privés.
- **Décision** :
  - Edge Function `theme-download` (`POST {slug}`, session de l'utilisateur) : vérifie le droit
    (gratuit ; premium avec droit `plus` ou `content` ; achat avec droit `content`), puis renvoie la
    configuration et, pour chaque fichier (fond, son, police non embarquée), une URL signée de
    10 minutes, son SHA-256 et sa taille. Le son et la police suivent les droits du thème.
    Téléchargement compté une fois par utilisateur, thème et version.
  - L'app télécharge dans `themes/.staging/<slug>-v<version>` : reprise par en-tête `Range` sur un
    fichier `.part`, contrôle de taille et de SHA-256 (fichier abîmé supprimé), espace demandé
    = 2 × taille + 20 Mo, `package.json` écrit en dernier puis renommage du dossier.
  - La taille annoncée d'un thème (`themes.size_bytes`) compte le fond, le son et la police.
- **Alternatives écartées** : URLs publiques (contenus premium copiables) ; archive ZIP par thème
  (pas de reprise partielle, décompression sur un téléphone d'entrée de gamme).
- **Conséquences** : un thème n'apparaît dans « Mes thèmes » qu'une fois complet ; un thème
  premium acheté reste utilisable hors ligne (jetons hors ligne signés en Inc-9).
- **Impact** : sécurité et fonctionnel (moyen).

---

## ADR-026 — Session anonyme : package `supabase` en Dart et stockage chiffré

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : security-engineer + flutter-engineer)
- **Contexte** : ADR-006 et ADR-023 : session anonyme ouverte avec le catalogue. `supabase_flutter`
  impose `app_links` et un stockage de session en préférences non chiffrées.
- **Décision** : package `supabase` (Dart pur) ; session gardée dans le Keystore Android
  (`flutter_secure_storage`). Au démarrage, la session est reprise **sans réseau** ; un jeton expiré
  est renouvelé à la requête suivante ; une nouvelle identité anonyme n'est créée que s'il n'y a
  aucune session enregistrée, et elle est enregistrée avant toute autre requête.
- **Alternatives écartées** : `supabase_flutter` (dépendances inutiles, session non chiffrée) ;
  nouvelle session à chaque démarrage hors ligne (les droits rattachés seraient perdus).
- **Conséquences** : URL et clé publique du serveur passées à la compilation
  (`--dart-define-from-file=env/dev.json`, créé par `npm run env`) ; sans elles, l'app fonctionne
  avec ses thèmes inclus et affiche « Catalogue indisponible ».
- **Impact** : sécurité (moyen).

---

## ADR-025 — Catalogue hors ligne : copie JSON et cache d'images sur l'appareil

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : flutter-engineer)
- **Contexte** : le plan prévoyait `drift` (SQLite) pour le cache. Le catalogue complet tient en
  quelques dizaines de Ko et se lit en entier.
- **Décision** : la dernière réponse du serveur est enregistrée telle quelle dans
  `files/catalog/catalog.json` (écriture atomique) ; recherche, filtres et tris se font en mémoire.
  L'app affiche d'abord la copie enregistrée puis la rafraîchit (au lancement, et au retour dans
  l'app après 30 minutes) ; hors ligne, une bannière donne la date de la copie. Les miniatures et
  aperçus déjà vus sont gardés dans le cache Android (`cache/catalog/`), que le système peut vider.
- **Alternatives écartées** : `drift` (schéma, migrations et génération de code pour une seule
  liste) ; `cached_network_image` (dépendances pour un besoin couvert en 20 lignes).
- **Conséquences** : à revoir si le catalogue dépasse quelques milliers de thèmes (pagination).
- **Impact** : technique (faible).

---

## ADR-024 — Statistiques d'usage : jamais pour les mineurs, désactivées par défaut

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : security-engineer)
- **Contexte** : H9 soumet les statistiques comportementales à un consentement explicite à l'étape
  2 de l'onboarding ; ADR-015 y place la question de tranche d'âge. L'âge du consentement numérique
  varie selon les pays (13 à 16 ans, RGPD art. 8) et l'application ne vérifie pas l'âge.
- **Décision** : l'interrupteur « statistiques » n'apparaît qu'après « 18 ans et plus » et reste
  **désactivé par défaut**. Pour « moins de 18 ans », il n'est pas proposé et la valeur est forcée à
  « non » (aussi si la tranche d'âge est changée plus tard dans Confidentialité). Choix stockés sur
  l'appareil ; envoyés au serveur avec la session anonyme (Inc-5) et utilisés en Inc-11.
- **Alternatives écartées** : demander le consentement aux mineurs (exige l'accord des parents
  selon les pays) ; interrupteur activé par défaut (consentement non valable au sens du RGPD).
- **Conséquences** : pas de statistiques comportementales sur les mineurs ; les compteurs issus
  des données fonctionnelles (installations, téléchargements, achats) restent disponibles (H9).
- **Impact** : légal (moyen).

---

## ADR-023 — Premier thème sans réseau ; session anonyme avec le catalogue

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : product-manager)
- **Contexte** : l'onboarding doit mener « de l'installation au clavier actif avec un premier
  thème, sans compte » (§7). Le catalogue en ligne arrive avec Inc-5 et le serveur (Inc-2) n'est
  pas encore vérifié. Le plan plaçait aussi la session anonyme Supabase (ADR-006) dans Inc-4.
- **Décision** : 6 thèmes gratuits (Blanc pur, Graphite, Vagues fluides, Brise de sakura, Brume des
  montagnes, Baiser cerise), avec leurs sons, sont copiés dans l'application par le générateur de démo
  (`mobile/assets/starter-themes`, 474 Ko) : l'étape 5 de l'onboarding et « Mes thèmes » les
  proposent hors ligne. La session anonyme est ouverte avec le catalogue (Inc-5), premier écran
  qui en a besoin (favoris, droits, achats).
- **Alternatives écartées** : télécharger le premier thème (l'onboarding échoue sans réseau) ;
  session anonyme dès Inc-4 (aucun écran ne s'en sert encore, et le serveur n'est pas vérifié).
- **Conséquences** : l'onboarding fonctionne en mode avion ; l'application grossit de 474 Ko ; les
  thèmes inclus restent les mêmes fichiers que ceux du catalogue (un seul générateur).
- **Impact** : fonctionnel (faible).

---

## ADR-022 — Performances du clavier mesurées par rapport au clavier du système

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : performance-engineer)
- **Contexte** : H17 fixe l'ouverture du clavier à moins de 300 ms et sa mémoire à moins de 60 Mo.
  L'émulateur de développement est lent (12 s pour démarrer l'application) : un seuil absolu y
  échouerait quel que soit le clavier.
- **Décision** : le test instrumenté compare l'ouverture de Keyzavia à celle du clavier du système
  sur le même appareil et échoue au-delà de 300 ms **et** de 20 % de plus que lui. La mémoire est
  mesurée sur la version release. Les valeurs absolues sont validées sur un vrai téléphone
  d'entrée de gamme (tâche manuelle).
- **Alternatives écartées** : seuil absolu (faux échecs sur émulateur) ; aucune mesure (régressions
  invisibles).
- **Conséquences** : mesures du 2026-12-09 dans `docs/keyboard.md` (ouverture équivalente à
  Gboard, 44 à 47 Mo contre 173 Mo pour Gboard).
- **Impact** : technique (faible).

---

## ADR-021 — Barre d'outils du clavier : emojis, stickers et polices avec Inc-6

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : product-manager)
- **Contexte** : §6.2 prévoit une barre d'outils (emojis, stickers, polices, thèmes, langue,
  réglages). Les contenus emojis, stickers et polices sont livrés par Inc-6.
- **Décision** : Inc-3 livre Thèmes (ouvre l'app sur Explorer), Langue et Réglages (ouvre l'app sur
  Profil). Les trois autres boutons arrivent avec leurs contenus en Inc-6, en même temps que la mise
  à jour des aperçus de thèmes générés (virgule, rangée AZERTY, barre d'outils).
- **Alternatives écartées** : boutons visibles mais inactifs (frustrant, refusé en revue Play).
- **Conséquences** : aucun bouton sans fonction dans le clavier.
- **Impact** : fonctionnel (faible, temporaire).

---

## ADR-020 — Dictionnaires AOSP et correction automatique prudente

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : mobile-engineer)
- **Contexte** : §6.1 (suggestions, correction, apprentissage) et §19 (rien ne quitte l'appareil) ;
  hypothèse H13.
- **Décision** : listes de mots AOSP LatinIME (Apache 2.0) en anglais, français et italien (91 000 à
  140 000 mots avec fréquences), converties en texte `mot<TAB>fréquence` et embarquées dans le
  clavier. Correction par distance d'édition pondérée par la disposition (une touche voisine coûte
  moins cher), appliquée seulement si le meilleur candidat devance nettement le suivant ; jamais
  sur un mot en majuscules ou à casse mixte (sigles, marques) ; un mot valide n'est remplacé que par
  sa variante accentuée nettement plus fréquente (« ecole » → « école », mais « a », « ou », « la »
  restent). Effacer annule la correction et apprend le mot.
- **Alternatives écartées** : Hunspell (pas de fréquences, suggestions mal classées) ; moteur natif
  AOSP en C++ (JNI, taille, maintenance) ; service en ligne (interdit par §19).
- **Conséquences** : pas de prédiction du mot suivant dans le MVP ; ≈ 8 Mo de mémoire pour le
  dictionnaire actif ; seuils réglables dans `Suggester` selon les retours.
- **Impact** : fonctionnel (moyen) / légal (faible, licence respectée — `docs/licenses.md`).

---

## ADR-019 — Données de démonstration générées, idempotentes et désactivables

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : backend-engineer)
- **Contexte** : §22 (contenus et utilisateurs de démo clairement identifiés) et §31 (simulations
  impossibles à activer en production).
- **Décision** : un générateur Node (`npm run demo`) produit images, stickers, sons, aperçus de
  polices, un manifeste des fichiers et le SQL du catalogue (identifiants UUID déterministes).
  Utilisateurs et activité sont écrits à la main en SQL. Chaque ligne porte `is_demo`, chaque
  transaction `environment = mock`. L'activité de démo est reconstruite à chaque exécution,
  relativement à la date du jour. Le service `migrate` refuse `DEMO_DATA=true` en production.
- **Alternatives écartées** : dump SQL figé (dates périmées, illisible en revue) ; données créées
  via l'API (lent, dépend de services démarrés).
- **Conséquences** : `npm run reset` restaure la démo à tout moment ; les fichiers générés sont
  versionnés (16 Mo) pour que `docker compose up` suffise sans étape de génération.
- **Impact** : technique (faible).

---

## ADR-018 — Polices du catalogue livrées non modifiées

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : security-engineer / licences)
- **Contexte** : Comfortaa, Orbitron et Playfair Display déclarent des noms réservés (Reserved
  Font Name) dans leur licence OFL : une version modifiée (sous-ensemble, instance statique) ne
  peut pas garder ce nom.
- **Décision** : ces polices (et Pacifico) sont distribuées telles que publiées par leurs auteurs,
  fichiers variables complets, avec leur texte de licence. Seule Inter, embarquée dans l'app et
  sans nom réservé, reste réduite.
- **Alternatives écartées** : renommer les polices modifiées (confusion pour l'utilisateur) ;
  sous-ensemble malgré tout (non conforme).
- **Conséquences** : ~950 Ko téléchargés à la demande. L'OFL interdisant de vendre une police
  seule, les polices premium ne sont pas vendues à l'unité : elles sont incluses dans Keyzavia Plus.
  Leurs textes de licence sont affichés dans l'écran « À propos » de l'app.
- **Impact** : légal (faible, conforme).

---

## ADR-017 — Stickers en PNG (écart à l'hypothèse H12)

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : mobile-architect)
- **Contexte** : H12 prévoyait des stickers WebP. L'insertion directe (`commitContent`) et le
  partage Android acceptent PNG partout ; WebP n'est exigé que pour les packs WhatsApp, hors
  périmètre.
- **Décision** : stickers PNG 512×512 avec transparence (35 Ko en moyenne). Le bucket accepte aussi
  WebP pour une évolution ultérieure.
- **Alternatives écartées** : WebP (dépendance d'encodage supplémentaire, compatibilité
  d'insertion moindre sur les anciennes applications).
- **Conséquences** : aucune pour l'utilisateur.
- **Impact** : technique (faible, réversible).

---

## ADR-016 — Historique des commandes d'abonnement (`subscription_events`)

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Décideur** : Claude (rôle : backend-engineer)
- **Contexte** : le modèle §16 a une table `subscriptions` (état courant). Chaque renouvellement
  Google Play est pourtant une transaction (revenu, statistiques §15.6), et les notifications
  temps réel (RTDN) peuvent arriver plusieurs fois.
- **Décision** : table ajoutée `subscription_events` : une ligne par commande ou changement d'état,
  `order_id` et `notification_id` uniques (traitement idempotent).
- **Alternatives écartées** : réécrire `subscriptions` à chaque événement (revenus des
  renouvellements perdus) ; journal générique (requêtes de statistiques complexes).
- **Conséquences** : le chiffre d'affaires = achats + commandes d'abonnement.
- **Impact** : technique / financier (moyen).

---

## ADR-015 — Public cible : 13 ans et plus, avec tranche d'âge

- **Date** : 2026-12-09
- **Statut** : Accepté (décision utilisateur, Q3)
- **Décideur** : utilisateur, sur recommandation de Claude (rôle : security-engineer)
- **Contexte** : le brand kit vise les adolescents ; RGPD (âge du consentement numérique variable
  selon les pays), politiques Google Play et AdMob.
- **Décision** : public déclaré 13 ans et plus. L'étape « confidentialité » de l'onboarding demande
  « moins de 18 ans / 18 ans et plus » (aucune date de naissance stockée). Les mineurs reçoivent
  uniquement des publicités non personnalisées et l'indicateur AdMob correspondant est transmis.
- **Alternatives écartées** : 18+ (exclut le public visé) ; tous âges (programme Familles,
  contraintes fortes).
- **Conséquences** : une question de plus à l'onboarding, sans écran supplémentaire ; revenu
  publicitaire plus faible sur les mineurs.
- **Impact** : légal / métier (fort).

---

## ADR-014 — Visuels du MVP générés par code

- **Date** : 2026-12-09
- **Statut** : Accepté (décision utilisateur, Q2)
- **Décideur** : utilisateur, sur recommandation de Claude (rôle : ui-ux-designer)
- **Contexte** : §22 exige 40 thèmes distincts et 60 stickers, originaux ou correctement licenciés ;
  le brand kit demande 6 variantes de logo.
- **Décision** : visuels vectoriels originaux produits par des scripts versionnés (SVG puis
  PNG/WebP), fidèles à la palette et à la typographie de la marque.
- **Alternatives écartées** : génération IA payante (coût, licences variables) ; designer externe
  (délai).
- **Conséquences** : style graphique et géométrique ; tout visuel reste remplaçable depuis le
  back-office sans nouvelle version de l'app.
- **Impact** : financier (nul) / métier (moyen).

---

## ADR-013 — Identifiant d'application : `com.keyzavia.app`

- **Date** : 2026-12-09
- **Statut** : Accepté (décision utilisateur, Q1)
- **Décideur** : utilisateur, sur recommandation de Claude (rôle : mobile-architect)
- **Contexte** : l'identifiant devient définitif à la première publication sur Google Play.
- **Décision** : `com.keyzavia.app` (variante de développement : `com.keyzavia.app.dev`, installable
  à côté de la version de production).
- **Alternatives écartées** : `com.keyzavia.keyboard` (moins général).
- **Conséquences** : utilisé par Android, Play Console, AdMob et OAuth.
- **Impact** : irréversible après publication.

---

## ADR-012 — Organisation du dépôt

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : mobile-architect)
- **Contexte** : l'arborescence §21 de l'INTAKE est « indicative » ; Flutter impose `android/`
  dans le projet et Gradle veut les modules Android à côté de l'app.
- **Décision** :
  ```text
  keyzavia/
  ├── mobile/                 # projet Flutter
  │   ├── lib/                #   application (§21 mobile/application)
  │   ├── android/app/        #   hôte Android de l'app
  │   ├── android/keyboard/   #   module Kotlin du clavier (§21 mobile/keyboard)
  │   ├── assets/             #   ressources embarquées (§21 mobile/resources)
  │   └── test/, integration_test/
  ├── backend/supabase/       # migrations, données de démo, Edge Functions, tests pgTAP
  ├── admin/                  # back-office React
  ├── shared/theme-schema/    # format de thème + rendu SVG partagés
  ├── assets/                 # sources : branding, themes, fonts, stickers, sounds
  ├── infrastructure/         # docker, database, storage, scripts, mock-services
  ├── tests/                  # tests de bout en bout transverses
  ├── docs/
  └── docker-compose.yml, .env.example, .gitignore, README.md
  ```
- **Alternatives écartées** : copie littérale de §21 (incompatible avec la structure Flutter/Gradle).
- **Conséquences** : chaque dossier de §21 a un équivalent identifiable.
- **Impact** : technique (faible, réversible).

---

## ADR-011 — Versions Android ciblées

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : mobile-architect)
- **Contexte** : cible entrée et milieu de gamme, marchés africains inclus ; exigence Google Play
  sur le niveau d'API cible.
- **Décision** : `minSdk 24` (Android 7.0), `targetSdk 36`.
- **Alternatives écartées** : minSdk 21 (coût de compatibilité élevé pour une part de marché
  marginale) ; minSdk 26 (exclut des appareils encore répandus sur les marchés visés).
- **Conséquences** : couverture très large ; quelques réglages (intensité de vibration) dépendent
  du matériel.
- **Impact** : technique / métier (faible).

---

## ADR-010 — Cache local de l'application : drift (SQLite)

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : state-management-engineer)
- **Contexte** : catalogue disponible hors ligne, favoris, registre des téléchargements, reprise.
- **Décision** : drift (SQLite typé, migrations, testable). Les données nécessaires au clavier sont
  écrites séparément, via le pont natif (ADR-002).
- **Alternatives écartées** : Hive/Isar (maintenance incertaine, requêtes moins riches) ; fichiers
  JSON (pas de requêtes, risques de corruption).
- **Conséquences** : génération de code (déjà utilisée avec freezed).
- **Impact** : technique (réversible avec effort).

---

## ADR-009 — Droits hors connexion : jetons signés par le serveur

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : security-engineer)
- **Contexte** : §18 exige une « gestion sécurisée de la validité hors connexion des droits
  premium » ; le clavier ne fait aucun appel réseau.
- **Décision** : le serveur délivre des jetons de droits signés (Ed25519) avec une date
  d'expiration ; la clé publique est embarquée ; l'app et le clavier vérifient localement. À
  expiration, retour automatique au dernier thème gratuit.
- **Alternatives écartées** : simple booléen local (trivial à falsifier) ; vérification en ligne à
  chaque usage (casse le hors connexion).
- **Conséquences** : la clé privée vit uniquement dans les secrets des Edge Functions.
- **Impact** : sécurité (fort).

---

## ADR-008 — Simulations isolées du code de production

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : backend-engineer / security-engineer)
- **Contexte** : §20 et §31 : simulations clairement identifiées, impossibles à activer en
  production, aucun paiement réel en local.
- **Décision** : double verrou. (1) Le code de simulation n'est compilé que dans la variante `dev`
  de l'app. (2) Le backend refuse de démarrer si les simulations sont activées dans un environnement
  de production. Toute donnée simulée est marquée `environment = mock`.
- **Alternatives écartées** : interrupteur de configuration à l'exécution (risque d'activation
  accidentelle).
- **Conséquences** : deux variantes à construire (`dev`, `prod`).
- **Impact** : sécurité / financier (fort).

---

## ADR-007 — Notifications sans Firebase dans le MVP

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : system-design)
- **Contexte** : §11 et §17 demandent des notifications de nouveautés et promotions ; FCM ajoute
  une dépendance Firebase et un compte supplémentaire.
- **Décision** : boîte de réception dans l'app + vérification périodique en arrière-plan qui
  déclenche une notification locale.
- **Alternatives écartées** : FCM (dépendance et configuration supplémentaires pour un besoin
  non urgent).
- **Conséquences** : délai de quelques heures pour les notifications ; FCM ajoutable plus tard sans
  changer le modèle de données.
- **Impact** : technique (réversible).

---

## ADR-006 — Session anonyme = installation pseudonymisée

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : backend-engineer)
- **Contexte** : compte facultatif (§5), mais favoris, droits et achats doivent être rattachés à
  quelqu'un, avec RLS.
- **Décision** : connexion anonyme Supabase automatique au premier lancement ; le compte facultatif
  (Google ou code e-mail) convertit cette session sans perte. La restauration des achats passe
  aussi par Google Play.
- **Alternatives écartées** : identifiant d'appareil maison (pas de RLS native, plus de code) ;
  compte obligatoire (interdit par §5 et §7).
- **Conséquences** : aucune friction ; RLS identique pour tous.
- **Impact** : technique / métier (moyen).

---

## ADR-005 — Format de thème unique et versionné

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : system-design)
- **Contexte** : le même thème est lu par le clavier (Kotlin), l'app (Dart), l'admin (TypeScript)
  et le générateur de démo ; publier sans nouvelle version de l'app (§8.3).
- **Décision** : un JSON Schema versionné dans `shared/theme-schema/`, validé par la base et par
  chaque lecteur ; champs inconnus ignorés.
- **Alternatives écartées** : un format par plateforme (divergences garanties).
- **Conséquences** : toute évolution du format passe par une nouvelle version du schéma.
- **Impact** : technique (moyen).

---

## ADR-004 — Back-office : React + Vite + TypeScript + Mantine

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : system-design)
- **Contexte** : §15 : back-office web privé, simple, avec tableaux, formulaires, graphiques et
  aperçu des thèmes.
- **Décision** : application React compilée, servie par nginx dans Docker ; Mantine fournit
  tableaux, formulaires et graphiques ; supabase-js pour l'accès aux données (RLS + MFA).
- **Alternatives écartées** : Flutter Web (moins adapté aux tableaux et formulaires d'admin) ;
  Next.js (rendu serveur inutile pour une admin privée) ; framework d'admin générique (abstraction
  de plus).
- **Conséquences** : deuxième langage (TypeScript), déjà nécessaire pour les Edge Functions.
- **Impact** : technique (réversible avec effort).

---

## ADR-003 — Backend : Supabase auto-hébergé dans Docker

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : mobile-architect / backend-engineer)
- **Contexte** : la stack du projet impose Supabase ; l'INTAKE impose
  `docker compose up -d --build` et un environnement local indépendant de la production.
- **Décision** : sous-ensemble des conteneurs Supabase officiels (Postgres, GoTrue, PostgREST,
  Storage, Edge Runtime, Kong ; Studio en option) dans notre propre `docker-compose.yml`, plus
  admin, simulations et Mailpit. Logique métier sensible dans les Edge Functions ; tâches
  planifiées avec `pg_cron`.
- **Alternatives écartées** : `supabase start` (n'est pas `docker compose`) ; backend sur mesure
  (Node + Postgres + MinIO : plus de code à écrire et sécuriser, s'écarte de la stack).
- **Conséquences** : production possible sur Supabase Cloud ou sur un VPS avec le même compose (Q4).
- **Impact** : technique / financier (moyen).

---

## ADR-002 — Clavier natif Kotlin, application Flutter

- **Date** : 2026-12-09
- **Statut** : Accepté (plan validé le 2026-12-09)
- **Décideur** : Claude (rôle : mobile-architect / performance-engineer)
- **Contexte** : §24 exige une réactivité immédiate, un démarrage rapide et une faible consommation
  sur entrée de gamme ; un IME est créé et détruit très souvent.
- **Décision** : le clavier est un `InputMethodService` Kotlin avec rendu Canvas, dans le même APK
  que l'app Flutter. Les aperçus de l'app (détails d'un thème, Studio) affichent la vraie vue native
  du clavier (PlatformView). Le module clavier n'a ni dépendance réseau ni dépendance publicitaire.
- **Alternatives écartées** : clavier en Flutter (moteur de ~30-50 Mo et démarrage lent à chaque
  ouverture) ; Jetpack Compose dans l'IME (gestion du cycle de vie plus fragile, aucun gain ici).
- **Conséquences** : deux langages côté mobile (Dart, Kotlin) ; un seul moteur de rendu du clavier.
- **Impact** : technique (fort, difficile à changer ensuite).

---

## ADR-001 — Gestion d'état : Riverpod

- **Date** : 2026-12-09
- **Statut** : Accepté (stack du projet)
- **Décideur** : Claude (rôle : mobile-architect / state-management-engineer)
- **Contexte** : besoin d'une gestion d'état Flutter testable, sûre et scalable.
- **Décision** : Riverpod.
- **Alternatives écartées** : Bloc (plus verbeux pour un MVP), Provider seul (moins sûr à la
  compilation), setState (ne passe pas à l'échelle), GetX (couplage et magie implicite).
- **Conséquences** : état découplé de `BuildContext`, providers testables.
- **Impact** : technique (réversible avec effort).

---

## ADR-000 — Modèle d'enregistrement

- **Date** : 2026-12-09
- **Statut** : Accepté
- **Contexte** : établit le format des décisions.
- **Décision** : ce gabarit pour toute décision ayant un impact sur l'architecture, les
  dépendances, la sécurité, le coût ou le comportement produit.
- **Conséquences** : traçabilité complète ; l'utilisateur peut revenir sur tout choix.
