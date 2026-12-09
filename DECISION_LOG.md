# Journal de décisions (DECISION_LOG)

> ADR léger. Chaque décision structurante prise par Claude **en autonomie** y est consignée :
> contexte → décision → alternatives écartées → conséquences. Permet de tracer et de contester.
> Le plus récent en haut. Plan validé le 2026-12-09 en mode AUTONOME
> (`docs/plan-de-realisation.md`).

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
