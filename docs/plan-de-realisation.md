# Plan de réalisation — Keyzavia

> **Statut : Validé le 2026-12-09 (mode AUTONOME).**
> Date : 2026-12-09 · Sources : `INTAKE.md` + captures de référence (brand kit, maquette d'accueil,
> layout de back-office).
> Ce document répond à la section 31 de l'INTAKE : exigences, architecture, modèle de données,
> contraintes du clavier Android, plan d'implémentation, dépendances externes, blocages.

---

## 1. Compréhension du besoin

### 1.1 Objectif

Livrer **Keyzavia** : un **vrai clavier système Android** (IME), monétisable sur Google Play, avec
son application compagnon (boutique de thèmes, Keyzavia Studio, emojis, stickers, polices, achats,
abonnement Keyzavia Plus, publicités AdMob), un **backend centralisé** et un **back-office web
privé**, le tout exécutable en local avec Docker.
Différenciation : collections culturelles africaines, designs internationaux, **confidentialité
stricte** (aucune frappe collectée, jamais).

### 1.2 Périmètre MVP (INTAKE §26)

| Bloc | Contenu |
|---|---|
| Clavier | IME Android réel ; FR (AZERTY), EN et IT (QWERTY) ; suggestions et correction locales ; emojis ; sons ; vibrations ; hauteur ; portrait/paysage ; barre d'outils |
| Application | Splash, onboarding 7 étapes avec détection d'activation, 22 écrans (§11), navigation 5 onglets, modes clair et sombre |
| Contenus | 30 thèmes gratuits + 10 premium, 14 catégories, 5 polices, 2 packs de stickers (60 stickers), sons de frappe, favoris |
| Studio | Création de thème depuis photo, couleur ou dégradé, aperçu réel, limites gratuites |
| Monétisation | AdMob (bannière, native, interstitiel plafonné, vidéo récompensée 24 h) ; Google Play Billing : achats unitaires, 3 packs, suppression des pubs, Plus mensuel, restauration |
| Backend | Catalogue, ressources, comptes facultatifs, vérification des achats et abonnements, droits d'accès, configuration distante, notifications, statistiques, confidentialité |
| Back-office | Connexion renforcée, tableau de bord, thèmes et catégories, polices et stickers, achats (lecture seule), configuration |
| Local | `docker compose up -d --build`, données de démonstration (§22), simulations identifiées des services externes |
| Transverse | Hors connexion (§18), sécurité (§19), tests (§25), documentation (§29) |

### 1.3 Hors périmètre (§26–27) — rien de cela n'est développé sans ta validation

Génération de thèmes par IA, reconnaissance vocale, traduction, stickers animés, marketplace et
partage communautaire, iOS, site vitrine, application web publique, abonnements hebdomadaire et
annuel, langues ES/DE/PT/africaines.
L'architecture les prévoit sans les coder : ajouter une langue = un fichier de disposition + un
dictionnaire ; ajouter une offre = un produit dans le catalogue.

### 1.4 Tensions relevées dans le cahier des charges, et arbitrage proposé

| Tension | Arbitrage proposé |
|---|---|
| Stack « Flutter » (CLAUDE.md) vs clavier « immédiat » sur entrée de gamme | **Hybride** : application en Flutter, **clavier en Kotlin natif**. Un moteur Flutter dans un clavier coûte ~30-50 Mo et un démarrage lent à chaque ouverture : incompatible avec §24. (ADR-002) |
| Stack « Supabase » vs `docker compose up -d --build` | **Supabase auto-hébergé** (sous-ensemble des conteneurs officiels) dans notre `docker-compose.yml`. Le même code tourne en production. (ADR-003) |
| Arborescence §21 (« indicative ») | Conservée dans l'esprit, adaptée aux contraintes Flutter/Gradle : le module clavier vit dans `mobile/android/keyboard/`. (ADR-012) |
| « Montant et devise » des transactions (§15.5) | L'API Google Play ne renvoie pas toujours le prix : on stocke celui de la commande quand il est disponible, sinon celui de l'offre affichée au client, avec la source indiquée. |
| Mesurer « Claviers activés » et la rétention sans pister l'utilisateur | Compteurs issus des données fonctionnelles toujours disponibles ; événements comportementaux seulement avec consentement (H9). |

### 1.5 Hypothèses (comblent des trous de l'INTAKE, à confirmer avec ton feu vert)

| # | Hypothèse |
|---|---|
| H1 | Interface en **français, anglais, italien** (langue du téléphone, repli sur l'anglais). |
| H2 | Android uniquement : **minSdk 24** (Android 7.0), **targetSdk 36** (exigence Google Play en vigueur). |
| H3 | Aucun compte obligatoire : chaque installation reçoit une **session anonyme** (= « installation pseudonymisée ») qui porte favoris et droits. Le compte facultatif (Google ou code par e-mail) convertit cette session sans perte. |
| H4 | Types d'accès : `free` ; `premium` = inclus dans Plus **et** achetable à l'unité (+ déblocage 24 h si « éligible récompense ») ; `purchase` = achat unitaire uniquement, hors Plus. |
| H5 | La suppression définitive des pubs ne débloque **aucun** contenu premium (§12.3). |
| H6 | Limites gratuites par défaut, modifiables dans le back-office (§15.6) : 3 thèmes personnels ; dégradés 2 couleurs (dégradés multicouleurs et radiaux réservés à Plus) ; 3 formes de touches sur 8 ; effets avancés réservés à Plus ; 3 sons gratuits. |
| H7 | Récompense : 1 thème débloqué 24 h par vidéo, 3 récompenses par jour au maximum (configurable), validée côté serveur. |
| H8 | Interstitiels : au plus 1 toutes les 4 minutes, jamais pendant l'onboarding, un achat, le Studio ou un téléchargement (configurable). |
| H9 | Statistiques comportementales soumises à **consentement explicite** (étape 2 de l'onboarding). Les compteurs issus des données fonctionnelles (installations, téléchargements, achats) restent disponibles sans consentement. |
| H10 | Notifications : boîte de réception dans l'app + notification locale après une vérification périodique. Pas de Firebase/FCM dans le MVP. |
| H11 | Les thèmes du Studio restent **sur l'appareil** (non synchronisés dans le MVP). Synchronisés via le compte : préférences, favoris, droits. |
| H12 | Stickers statiques WebP 512×512 : insertion directe si l'application cible l'accepte, sinon partage Android. |
| H13 | Dictionnaires : listes de fréquences sous licence libre (Apache 2.0). Les mots appris restent **en local**, l'apprentissage est désactivé en navigation privée et dans les champs sensibles, et l'utilisateur peut tout effacer. |
| H14 | Emojis : police emoji du système (rien d'embarqué) ; métadonnées Unicode CLDR pour les catégories et la recherche en FR/EN/IT. |
| H15 | **Le clavier (IME) ne fait aucun appel réseau.** Seule l'application parle au backend. C'est vérifié par un test automatisé. |
| H16 | Back-office : rôles `admin` et `super_admin`, double authentification (TOTP) obligatoire pour tous. |
| H17 | Objectifs de performance chiffrés (traduction de « immédiate » et « rapide ») : traitement d'un appui < 16 ms ; ouverture du clavier < 300 ms sur un profil d'entrée de gamme (2 Go de RAM) ; mémoire < 60 Mo quand seul le clavier est actif ; aucune saccade pendant la frappe. |
| H18 | Google Play exige deux pages publiques (politique de confidentialité, demande de suppression de compte) : une page statique hébergée gratuitement. Ce n'est pas un site vitrine. |
| H19 | L'étape 2 de l'onboarding (confidentialité) contient aussi la question « moins de 18 ans / 18 ans et plus » (Q3, ADR-015) : pas d'écran supplémentaire. |

---

## 2. Architecture générale

### 2.1 Diagramme des composants

```mermaid
flowchart TB
  subgraph Phone["Smartphone Android"]
    App["App Keyzavia — Flutter<br/>Boutique · Studio · Achats · Pubs"]
    IME["Clavier système — Kotlin<br/>InputMethodService"]
    Local[("Stockage local<br/>thèmes · préférences · droits signés")]
    App -- "pont MethodChannel" --> Local
    IME -- "lecture seule" --> Local
    App -. "aperçu réel (PlatformView)" .-> IME
  end

  subgraph Docker["Backend — Docker en local"]
    Kong["Passerelle API (Kong)"]
    Auth["Auth (GoTrue)"]
    Rest["API REST (PostgREST + RLS)"]
    Fn["Edge Functions (Deno/TS)<br/>achats · abonnements · récompenses<br/>téléchargements · statistiques"]
    Sto["Stockage objet (Supabase Storage)"]
    DB[("PostgreSQL + pg_cron")]
    Admin["Back-office (React)"]
    Mock["Simulations (dev)<br/>Play API · RTDN · AdMob SSV"]
    Mail["Mailpit (dev)"]
  end

  App --> Kong
  Admin --> Kong
  Kong --> Auth & Rest & Fn & Sto
  Auth & Rest & Fn & Sto --> DB
  Fn -- "dev" --> Mock
  Fn -- "prod" --> GP["Google Play Developer API · RTDN"]
  App --> Billing["Google Play Billing"]
  App --> AdMob["AdMob + UMP"]
  Auth --> Mail
```

Le clavier ne dépend **d'aucun** service distant : il lit des fichiers locaux préparés par
l'application. Serveur arrêté, mode maintenance, absence de réseau : la saisie fonctionne toujours.

### 2.2 Choix techniques

| Composant | Technologie | Pourquoi |
|---|---|---|
| Application | Flutter 3.41 / Dart 3.11, Riverpod, go_router, freezed | Stack du projet (CLAUDE.md) |
| Cache local de l'app | drift (SQLite) | Catalogue hors ligne, favoris, registre des téléchargements ; requêtes typées et migrations |
| Clavier | Kotlin, `InputMethodService`, vue personnalisée dessinée sur Canvas | Latence minimale, mémoire maîtrisée, aucun moteur Flutter dans le chemin de frappe |
| Aperçus fidèles | La vraie vue du clavier intégrée dans l'app (PlatformView) | Un seul moteur de rendu : ce que tu vois dans le Studio est exactement le clavier |
| Achats | `in_app_purchase` (Google Play Billing) + vérification serveur | Seul moyen autorisé pour du contenu numérique |
| Publicités | `google_mobile_ads` + UMP (consentement) | AdMob demandé ; UMP couvre le RGPD |
| Backend | Supabase auto-hébergé : Postgres, GoTrue, PostgREST, Storage, Edge Runtime, Kong | Stack du projet ; RLS obligatoire |
| Tâches planifiées | `pg_cron` dans Postgres | Expirations, purges, agrégats : pas de conteneur Worker |
| Back-office | React + Vite + TypeScript, Mantine (UI, tableaux, formulaires, graphiques), TanStack Query, supabase-js | Interface d'admin pro avec un minimum de code ; servi par nginx |
| Simulations | Petit service Node/TypeScript | Imite l'API Google Play, les notifications d'abonnement et les callbacks AdMob |
| Format de thème | Un JSON Schema versionné partagé (`shared/theme-schema/`) | Source unique lue par le clavier, l'app, l'admin et le générateur de démo |
| Rendu web des thèmes | Fonction TypeScript config → SVG | Aperçu dans l'admin + génération des miniatures |
| CI | GitHub Actions ; Fastlane pour Google Play | Conventions du skill |

### 2.3 Partage de données entre l'app et le clavier

- L'application et le clavier sont dans le **même APK**. Le clavier tourne sans démarrer Flutter.
- L'application écrit via un pont natif : configuration du thème actif (avec chemins de fichiers
  résolus), réglages du clavier, liste des thèmes installés, jetons de droits signés.
- Le clavier lit ces données et se met à jour à chaud.
- Les droits premium hors connexion sont des **jetons signés par le serveur (Ed25519) avec une date
  d'expiration**. Le clavier vérifie la signature localement. Quand un droit expire (récompense
  24 h, abonnement), il revient automatiquement au dernier thème gratuit (§13).

### 2.4 Environnements et variantes

| | `dev` (local) | `prod` |
|---|---|---|
| Backend | Docker sur le PC (émulateur : `10.0.2.2` ; téléphone USB : `adb reverse`) | Hébergement à décider (Q4) |
| Achats et abonnements | Simulés, marqués `mock` | Google Play réel |
| Publicités | Identifiants de test Google | Identifiants réels |
| E-mails | Mailpit | SMTP réel |

Les simulations ne peuvent pas s'activer en production, pour deux raisons :
1. Le code de simulation n'est compilé que dans la variante `dev` de l'app.
2. Le backend refuse de démarrer si `ALLOW_MOCKS=true` est combiné à un environnement de production.

### 2.5 Sécurité (résumé, détaillé en phase 3)

- **RLS sur toutes les tables.** Les écritures sensibles (achats, abonnements, droits, récompenses)
  passent uniquement par les Edge Functions ; aucun client ne peut les écrire directement.
- Achats vérifiés auprès de Google Play, acquittés côté serveur, rendus **idempotents** par
  l'empreinte du jeton d'achat (aucune transaction dupliquée).
- Récompenses validées par la vérification serveur (SSV) d'AdMob : signature vérifiée et
  identifiant de transaction unique (aucune réutilisation).
- Contenus premium dans un bucket privé, servis par des URL signées de courte durée après
  vérification du droit.
- Admin : MFA TOTP obligatoire (niveau `aal2` exigé dans les règles RLS), limitation des
  tentatives, journal d'audit immuable alimenté par des triggers.
- Fichiers importés validés (type réel, taille, dimensions, analyse des polices).
- Clavier : aucune journalisation du texte, suggestions et apprentissage coupés dans les champs
  mot de passe, numériques sensibles et en navigation privée, aucun accès automatique au
  presse-papiers.

### 2.6 Services Docker

| Service | Rôle INTAKE (§20) | Remarque |
|---|---|---|
| `db` | Database | Postgres (image Supabase) + `pg_cron`, volume persistant, healthcheck |
| `migrate` | Initialisation auto | Applique migrations et données de démo, puis s'arrête |
| `auth`, `rest`, `storage`, `functions`, `kong` | Backend + Object Storage | Sous-ensemble Supabase ; Kong est le point d'entrée unique (port 8000) |
| `admin` | Admin | Back-office compilé, servi par nginx |
| `mock-services` | Mock Services | Profil `dev` uniquement |
| `mailpit` | Mail Testing | Nécessaire : codes e-mail et récupération du mot de passe admin |
| `studio` + `meta` | Database Admin | Facultatif, profil `tools` |

Pas de Worker ni de Cache : `pg_cron` et Postgres suffisent (§20 : « ne pas introduire de
conteneurs inutiles »).

---

## 3. Modèle de données

### 3.1 Correspondance avec les entités de l'INTAKE (§16)

Conventions : clés `uuid` ; `created_at` et `updated_at` partout (trigger) ; textes traduits en
`jsonb` (`{fr,en,it}`) ; colonne `is_demo` pour identifier les données fictives (§22).

| Entité INTAKE | Table | Champs clés |
|---|---|---|
| Users | `auth.users` + `profiles` | anonyme ou non, nom affiché, langue |
| Devices | `devices` | identifiant d'installation pseudonyme, version, langue, première et dernière ouverture, clavier activé le |
| Administrators / Roles | `administrators` / `roles` | rôle `admin` ou `super_admin`, actif |
| Themes | `themes` | slug, nom, description, catégorie, tags, `config` (format versionné), type d'accès, éligible récompense, version, taille, licence, statut (brouillon, publié, programmé, archivé), date de publication, compteurs |
| ThemeAssets | `theme_assets` | type (miniature, aperçu, arrière-plan), chemin, SHA-256, taille, dimensions |
| Categories | `categories` | slug, nom, icône, ordre |
| Collections / CollectionItems | `collections` / `collection_items` | type (saisonnière, mise en avant…), période ; élément = thème, pack ou police, position |
| Fonts | `fonts` | famille, fichier, licence, type d'accès |
| StickerPacks / Stickers | `sticker_packs` / `stickers` | couverture, type d'accès ; fichier, SHA-256, emojis associés |
| Sounds | `sounds` | fichier, type d'accès |
| Products / ProductItems | `products` / `product_items` | identifiant Google Play, type (achat unique, abonnement), nature (thème, pack, suppression des pubs, Plus) ; contenus associés |
| Purchases | `purchases` | utilisateur, produit, empreinte du jeton (unique), commande, état, acquitté, montant et devise (+ source), remboursé ou révoqué le, environnement (`production`, `test`, `mock`) |
| Subscriptions | `subscriptions` | état (actif, grâce, suspendu, en attente, annulé, expiré, révoqué), renouvellement auto, expiration, dernier événement |
| Entitlements | `entitlements` | portée (`plus`, `remove_ads` ou un contenu précis), source (achat, abonnement, récompense), début, fin (vide = permanent), révoqué le |
| Favorites | `favorites` | utilisateur + contenu |
| Downloads | `downloads` | utilisateur, contenu, version, date (trace des téléchargements autorisés) |
| AdRewards | `ad_rewards` | identifiant de transaction SSV (unique), thème, vérifié le, expire le |
| Notifications | `notifications` | titre et texte traduits, lien interne, audience (tous, gratuits, Plus), période, statut |
| AnalyticsEvents | `analytics_events` | installation pseudonyme, nom d'événement (liste blanche), propriétés (clés autorisées), date. **Jamais de texte saisi.** |
| AppSettings | `app_settings` | clé → valeur (formats pub, fréquences, durée des récompenses, limites gratuites, mises en avant, version minimale, maintenance) |
| Consents | `consents` | finalité, accordé ou non, version de la politique, date (historique conservé) |
| AuditLogs | `audit_logs` | administrateur, action, entité, avant/après, date ; ajout seul |
| *(ajout justifié)* | `user_preferences` | réglages du clavier synchronisables (§5 « synchronisation des préférences ») ; **aucun texte saisi** |

Les références vers « un contenu » (thème, pack, police ou son) utilisent des clés étrangères
exclusives avec une contrainte qui en exige exactement une : l'intégrité est garantie par la base.
Index : toutes les clés étrangères, recherche plein texte et trigrammes sur noms et tags, index
partiels sur les contenus publiés.

### 3.2 Relations principales

```mermaid
erDiagram
  CATEGORIES ||--o{ THEMES : contient
  THEMES ||--o{ THEME_ASSETS : possede
  COLLECTIONS ||--o{ COLLECTION_ITEMS : contient
  STICKER_PACKS ||--o{ STICKERS : contient
  PRODUCTS ||--o{ PRODUCT_ITEMS : "donne acces a"
  PRODUCT_ITEMS }o--o| THEMES : vise
  PRODUCT_ITEMS }o--o| STICKER_PACKS : vise
  PRODUCT_ITEMS }o--o| FONTS : vise
  USERS ||--o{ DEVICES : utilise
  USERS ||--o{ PURCHASES : effectue
  USERS ||--o{ SUBSCRIPTIONS : souscrit
  USERS ||--o{ AD_REWARDS : obtient
  PURCHASES ||--o{ ENTITLEMENTS : "genere (permanent)"
  SUBSCRIPTIONS ||--o{ ENTITLEMENTS : "genere (temporaire)"
  AD_REWARDS ||--|| ENTITLEMENTS : "genere (24 h)"
  USERS ||--o{ ENTITLEMENTS : detient
  USERS ||--o{ FAVORITES : enregistre
  USERS ||--o{ DOWNLOADS : telecharge
  USERS ||--o{ CONSENTS : donne
  ROLES ||--o{ ADMINISTRATORS : attribue
  ADMINISTRATORS ||--o{ AUDIT_LOGS : trace
```

### 3.3 Règles d'accès (RLS)

| Données | Lecture | Écriture |
|---|---|---|
| Catalogue publié (catégories, thèmes, polices, packs, sons, collections, notifications actives, réglages publics) | Tout le monde (y compris session anonyme) | Administrateurs en `aal2` |
| Données personnelles (profil, installations, préférences, favoris, consentements) | Le propriétaire | Le propriétaire |
| Achats, abonnements, droits, récompenses, téléchargements | Le propriétaire | **Edge Functions uniquement** (y compris pour les admins : aucun statut de paiement réel n'est modifiable à la main, §15.5) |
| Statistiques | Administrateurs (agrégats) | Edge Function d'ingestion (liste blanche, consentement vérifié) |
| Administrateurs, rôles | Administrateurs | `super_admin` |
| Journal d'audit | Administrateurs | Triggers uniquement ; aucune modification ni suppression |

Stockage : un bucket public pour les miniatures et aperçus ; un bucket privé pour les ressources
téléchargeables, servies par URL signée après contrôle du droit (et trace dans `downloads`).

### 3.4 Format d'un thème (config v1)

`schemaVersion` · `background` (couleur, dégradé ou image ; luminosité) · `keys` (forme, rayon,
couleur, opacité, couleur d'appui, bordure, ombre) · `specialKeys` · `text` (couleur, police,
taille) · `spacing` (horizontal, vertical) · `toolbar` et `suggestionBar` (couleurs) · `effects`
(animation d'appui) · `sound` (référence, volume) · `haptics` (activé, intensité).
Ce format est validé au même endroit pour tout le monde (base, admin, app, clavier). Les champs
inconnus d'une version plus récente sont ignorés, ce qui permet de publier sans nouvelle version
de l'app (§8.3).

---

## 4. Contraintes du clavier système Android

| Contrainte | Conséquence dans Keyzavia |
|---|---|
| L'utilisateur doit activer **lui-même** le clavier dans les paramètres ; aucune app ne peut le faire à sa place | Onboarding étapes 3-4 : détection via `InputMethodManager` et `Settings.Secure`, ouverture directe de l'écran système, puis du sélecteur de clavier |
| Android affiche un avertissement système (« ce mode de saisie peut collecter tout le texte… ») qu'on ne peut pas masquer | L'étape « confidentialité » le prépare et l'explique |
| Le clavier ne voit que le champ en cours (`InputConnection`) | Aucun accès aux conversations ; politique « zéro texte » vérifiée par des tests |
| Chaque champ annonce son type (`EditorInfo`) : mot de passe, e-mail, URL, nombre, téléphone, navigation privée | Disposition adaptée, touche Entrée adaptée, suggestions et apprentissage coupés dans les champs sensibles |
| Le clavier tourne dans le processus de l'app ; mémoire limitée sur entrée de gamme | Rendu natif sur Canvas, images d'arrière-plan sous-échantillonnées, aucun moteur Flutter chargé pour taper |
| Insertion d'images (stickers) : seulement si l'app cible déclare les accepter (`commitContent`) | Repli automatique sur le partage Android (§10) |
| On ne peut pas changer la police des autres applications | Deux notions distinctes : police des touches et caractères Unicode stylisés, avec avertissement de compatibilité (§10) |
| Après un redémarrage, avant le premier déverrouillage, le stockage de l'app est chiffré | Android utilise alors le clavier système par défaut pour le code PIN ; Keyzavia reprend après déverrouillage (testé, §25) |
| Vibrations : intensité réglable seulement si le matériel le permet | Réglage affiché selon les capacités de l'appareil |
| Sons : respect du mode silencieux et du volume système | `SoundPool` + volume système |
| Android 15+ : affichage bord à bord, barres système | Marges gérées pour la barre de navigation et le mode paysage |
| Politiques Google Play pour les claviers (données personnelles, divulgation visible) | Aucune donnée de saisie collectée, divulgation dans l'app, formulaire « Sécurité des données » exact |
| Interdiction de publicités dans le clavier (INTAKE + politiques) | Le module clavier n'a aucune dépendance publicitaire ni réseau (vérifié par un test) |

---

## 5. Plan d'implémentation

### 5.1 Séquence des phases et des rôles (skill)

```
Phase 0 Cadrage (ce document) → 1 Produit (01) → 2 Plan (02)
→ 3 Architecture (03, 04, 05) + Design (06)
→ 4 Implémentation par incrément : 09 Backend ⇄ 07 Flutter ⇄ 08 State, 10 Sécurité en continu
→ 5 Qualité (12, 15 en continu) + Performance (11)
→ 6 Publication (13, 16) → 7 Documentation (14 au fil de l'eau, 18 en fin) → 8 Maintenance (17)
```

Les phases 1 à 3 (user stories, backlog détaillé, schémas fins, maquettes) sont produites au début
de chaque incrément concerné, juste avant d'en avoir besoin, pour ne pas figer trop tôt ce qui
n'est pas encore construit.

### 5.2 Incréments (ordre de la section 28 de l'INTAKE)

Tailles en complexité relative : S, M, L, XL.

| Inc | INTAKE §28 | Contenu | Démonstrable en fin d'incrément | Taille |
|---|---|---|---|---|
| **0** | 1 | Cadrage : ce plan, décisions, suivi | Plan validé | S |
| **1** | 1–2 | **Fondations et brand kit** : dépôt Git, arborescence, projet Flutter (variantes dev/prod, i18n FR/EN/IT, thèmes clair/sombre, tokens de marque, polices embarquées), module clavier vide, logo (horizontal, vertical, icône, monochrome, fond clair, fond sombre), icône adaptative, splash, CI | L'app démarre : splash puis coquille à 5 onglets ; CI verte | M |
| **2** | 3 | **Docker et données** : compose Supabase + squelette admin + simulations + Mailpit ; migrations du modèle complet ; RLS + tests pgTAP ; générateur de visuels originaux ; données de démonstration §22 ; scripts (journaux, redémarrage, réinitialisation, sauvegarde/restauration, tests) | `docker compose up -d --build` : API, données et fichiers accessibles depuis l'émulateur | L |
| **3** | 4 | **Clavier système** : IME Kotlin, moteur de rendu de thème, dispositions FR/EN/IT, majuscules et verrouillage, accents par appui long, suppression continue, chiffres et symboles, touche Entrée selon le champ, champs sensibles, portrait et paysage, hauteur, sons, vibrations, suggestions et correction locales, changement de langue, barre d'outils, thème par défaut embarqué | Saisie réelle dans Chrome, Messages, Gmail sur l'émulateur | XL |
| **4** | 5 | **Onboarding et navigation** : 7 étapes avec détection d'activation et de sélection, session anonyme (→ Inc-5, ADR-023), 5 onglets, Paramètres du clavier (pont app ↔ clavier), Confidentialité (consentements), Assistance (FAQ), À propos (licences) | De l'installation au clavier actif avec un premier thème, sans compte | L |
| **5** | 6 | **Catalogue et thèmes** : Accueil (sections §11), Explorer, Recherche (nom, mot-clé), filtres catégorie et gratuit/premium, populaires, nouveautés, tendances, collections, détails avec aperçu réel, téléchargement (reprise, intégrité SHA-256, gestion de l'espace), application immédiate, favoris, Mes thèmes, suppression, cache hors ligne | Thème téléchargé puis appliqué, visible dans le clavier, y compris hors ligne | L |
| **6** | 7 | **Emojis, stickers, polices, sons** : emojis (catégories, récents, favoris, recherche, variantes), stickers (packs, téléchargement, favoris, récents, insertion ou partage), polices (touches + texte Unicode stylisé avec avertissement), écran Sons | Emoji et sticker envoyés dans une app tierce | L |
| **7** | 8 | **Keyzavia Studio** : 12 étapes §9 avec le sélecteur de photos système (aucune permission), recadrage, luminosité, couleurs, dégradés, formes, transparence, bordures, police, sons et vibrations, aperçu réel, enregistrement, application, limites gratuites | Thème créé depuis une photo et appliqué ; la photo n'a jamais quitté le téléphone | L |
| **8** | 9 | **Back-office** : connexion + TOTP + limitation des tentatives + récupération du mot de passe ; tableau de bord avec graphiques et filtres de période ; thèmes et catégories (création, ressources validées, aperçu, brouillon, publication immédiate ou programmée, archivage, statistiques) ; polices et stickers ; achats et abonnements en lecture seule ; configuration ; journal d'audit | Thème publié depuis l'admin et visible dans l'app sans nouvelle version | L |
| **9** | 10 | **Publicités et achats** : UMP, AdMob et ses règles §13, vidéo récompensée vérifiée par SSV, Play Billing (thèmes, packs, polices, suppression des pubs), vérification et acquittement serveur, droits, jetons hors ligne signés, téléchargements premium protégés, Mes achats, restauration | Achat simulé → droit attribué → thème premium utilisable hors ligne ; aucune pub après suppression | XL |
| **10** | 11 | **Keyzavia Plus mensuel** : souscription, notifications d'abonnement (RTDN), cycle de vie complet (renouvellement, annulation, expiration, paiement en attente, refusé, grâce, suspension, remboursement, révocation), retour au dernier thème gratuit, écran Premium | Chaque scénario du cycle de vie rejoué de bout en bout avec les simulations | L |
| **11** | 12 | **Sécurité, statistiques, compte, notifications** : compte facultatif (Google ou code e-mail), liaison de la session anonyme, synchronisation, suppression de compte (dans l'app + page web), événements autorisés, indicateurs du tableau de bord, notifications, politique de confidentialité, revue de sécurité | Tests de sécurité §25 verts ; tableau de bord alimenté | L |
| **12** | 13 | **Tests et optimisation** : parcours de bout en bout, résilience §25, mesures de performance reproductibles sur profil d'entrée de gamme, corrections | Rapports de tests et de performance documentés | L |
| **13** | 14 | **Préparation Google Play** : signature, `.aab`, Fastlane, fiche store FR/EN/IT, « Sécurité des données », classification, divulgation visible, piste de test interne, documentation §29 finalisée | Version prête à être soumise | M |

À la fin de **chaque** incrément (INTAKE §28 + Definition of Done) : présentation de ce qui est
terminé, `flutter analyze` et tous les tests exécutés, corrections, documentation à jour, reste à
faire et blocages signalés dans `PROJECT_STATE.md`.

### 5.3 Traçabilité vers les critères d'acceptation (§30)

| Critère §30 | Incrément(s) |
|---|---|
| Activable comme vrai clavier Android | 3, 4 |
| Saisie dans les applications tierces | 3 |
| Fonctionne sans Internet | 3, 5, 9 |
| Thèmes téléchargés et appliqués, visibles dans le clavier système | 5 |
| Création de thèmes personnels | 7 |
| Achats et abonnements vérifiés ; droits premium corrects | 9, 10 |
| Les publicités ne perturbent jamais la frappe | 9 |
| Publication de thèmes sans nouvelle version mobile | 8 |
| Services locaux sous Docker ; données de démo automatiques | 2 |
| Tests essentiels validés | chaque incrément, 12 |
| Aucune donnée de frappe collectée | 3, 11 (tests dédiés) |
| Documentation complète | au fil de l'eau, 13 |

### 5.4 Stratégie de test (INTAKE §25)

| Niveau | Outil | Couvre |
|---|---|---|
| Base et RLS | pgTAP | Permissions, accès premium non autorisé, falsification d'achat, réutilisation de récompense |
| Edge Functions | `deno test` | Vérification des achats, cycle de vie des abonnements, SSV, idempotence |
| Moteur du clavier | JUnit (Kotlin) | Dispositions, suggestions, correction, parsing des thèmes, absence de journalisation |
| Clavier réel | UiAutomator sur émulateur (clavier activé par `adb shell ime`) | Saisie, langues, caractères spéciaux, champs sensibles, orientation |
| Application | `flutter_test` (logique + widgets), `integration_test` | Onboarding, catalogue, Studio, achats simulés, hors ligne |
| Back-office | Vitest + Playwright | Connexion MFA, publication, permissions |
| Manuel documenté | Protocole écrit | Appareil physique, apps tierces (WhatsApp, Instagram…), redémarrage, mise à jour, achats réels en piste de test |

---

## 6. Dépendances externes

| Dépendance | Usage | Nécessaire à partir de | Coût | Sans elle |
|---|---|---|---|---|
| Compte Google Play Console | Publication, produits, tests d'achat réels, notifications d'abonnement | Inc-9 (réel), Inc-13 | 25 USD une seule fois | Simulations locales seulement |
| Google Cloud (compte de service + Pub/Sub) | Vérification serveur des achats, notifications d'abonnement | Inc-10 (réel), Inc-13 | Gratuit à ce volume | Simulations locales seulement |
| Compte AdMob (+ message de consentement UMP) | Publicités réelles | Inc-13 | Gratuit (génère des revenus) | Identifiants de test Google |
| Client OAuth Google | Connexion Google du compte facultatif | Inc-11 | Gratuit | Connexion par code e-mail uniquement |
| Hébergement du backend en production | Supabase Cloud ou VPS | Inc-13 | Voir Q4 | Pas de mise en production |
| Service SMTP | E-mails réels (codes, récupération admin) | Inc-13 | Offres gratuites disponibles | Mailpit en local |
| Page publique (confidentialité + suppression de compte) | Exigée par Google Play | Inc-11 | Gratuit (GitHub Pages) | Publication refusée |
| Dépôt GitHub | CI | Inc-1 | Gratuit | Vérifications locales seulement |
| Ressources libres | Dictionnaires (Apache 2.0), données emoji CLDR (licence Unicode), polices (OFL) | Inc-1, 3, 6 | Gratuit | — |

---

## 7. Risques et blocages

**Aucun blocage pour démarrer** : Flutter 3.41, Docker 29 (démon actif), Java 17, Node 24,
Supabase CLI, SDK Android (API 31 à 36.1) et un émulateur sont installés sur ton poste.

| Risque | Prob. | Impact | Parade |
|---|---|---|---|
| Lenteur du clavier sur entrée de gamme | M | Fort | Clavier natif, rendu Canvas, images sous-échantillonnées ; mesures dès l'Inc-3 sur un émulateur 2 Go |
| Refus Google Play (politiques claviers et données) | M | Fort | Aucune donnée de saisie, aucun réseau dans le clavier (testé), divulgation visible, « Sécurité des données » exact |
| Fraude aux achats ou aux récompenses | M | Fort | Vérification serveur, idempotence, SSV signé, jetons de droits signés et limités dans le temps |
| Achats réels impossibles à tester avant l'envoi sur Play Console | Élevée | Moyen | Simulations fidèles à l'API ; validation réelle avec toi en Inc-13 (testeurs de licence) |
| Compte Play Console personnel récent : test fermé obligatoire (12 testeurs, 14 jours) avant la production | Élevée | Moyen | Créer le compte tôt (tâche manuelle 4) ; lancer le test fermé dès l'Inc-13 |
| Qualité visuelle des 40 thèmes et 60 stickers | M | Moyen | Voir Q2 ; tout reste remplaçable depuis le back-office sans nouvelle version |
| Stickers non insérables dans certaines apps | Élevée | Faible | Repli automatique sur le partage Android |
| Texte Unicode stylisé mal affiché ou mal lu par les lecteurs d'écran | Élevée | Faible | Avertissement de compatibilité dans l'interface |
| Conformité RGPD avec un public adolescent | M | Fort | Voir Q3 |
| Ampleur du projet (14 incréments) | Élevée | Moyen | Incréments démontrables ; reprise possible à tout moment grâce à `PROJECT_STATE.md` |

---

## 8. Tâches manuelles (détail dans `docs/manual-tasks.md`)

Aucune n'est nécessaire pour démarrer. Plus tard : téléphone en mode développeur (Inc-3), dépôt
GitHub (Inc-1, facultatif), comptes Google Play / Google Cloud / AdMob (Inc-9 à 13), client OAuth
(Inc-11), clé de signature, hébergement, SMTP et page publique (Inc-11 à 13).

---

## 9. Questions ouvertes (Question Gate)

| # | Sujet | Impact | Recommandation | Décision / défaut |
|---|---|---|---|---|
| Q1 | Identifiant d'application Android (package) | 🔒 Irréversible une fois publié | `com.keyzavia.app` | ✅ **`com.keyzavia.app`** (ADR-013) |
| Q2 | Origine des visuels (40 thèmes, 60 stickers, logo, illustrations) | 💰 Coût / ⚖️ licences | Visuels originaux générés par code : gratuits, libres de droits, cohérents, remplaçables plus tard | ✅ **Générés par code** (ADR-014) |
| Q3 | Public cible et âge minimum (fiche Google Play, publicités) | ⚖️ RGPD mineurs | 13 ans et plus ; une question de tranche d'âge à l'onboarding ; publicités non personnalisées pour les mineurs | ✅ **13+ avec tranche d'âge** (ADR-015) |
| Q4 | Hébergement du backend en production | 💰 Coût récurrent | Supabase Cloud (gratuit en bêta, ~25 USD/mois en offre Pro au lancement) | À trancher avant l'Inc-13 |
| Q5 | Identité du responsable de traitement, e-mail de contact, nom de domaine éventuel | ⚖️ Mentions légales | À fournir avant l'Inc-11 | Valeurs provisoires clairement marquées |
