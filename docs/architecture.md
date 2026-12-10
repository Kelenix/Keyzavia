# Architecture de Keyzavia

Documentation demandée par l'INTAKE §29 (étape 13). Sources : le code du dépôt,
[`DECISION_LOG.md`](../DECISION_LOG.md) (ADR) et `docs/`. Diagrammes en Mermaid.

## 1. Présentation de Keyzavia

Keyzavia est un **vrai clavier système Android**, utilisable dans toutes les applications du
téléphone. Il se personnalise avec des thèmes, des emojis, des stickers, des polices et des sons.
Le Studio crée un thème à partir d'une photo, d'une couleur ou d'un dégradé.

| Point | Choix |
|---|---|
| Plateforme | Android 7.0 et plus (minSdk 24, H2), package `com.keyzavia.app` (ADR-013) ; français, anglais, italien (H1) |
| Compte | jamais obligatoire : session anonyme par installation (ADR-006) ; compte facultatif par code e-mail (ADR-052) |
| Modèle économique | publicités AdMob dans l'app, achats à l'unité, abonnement mensuel Keyzavia Plus `kz_plus` (ADR-043, ADR-047, ADR-048) |
| Hors connexion | catalogue gardé sur le téléphone (ADR-025), droits signés valables 30 jours (ADR-044) |

**Confidentialité.** Le texte tapé ne quitte jamais le téléphone. Le module clavier ne fait
aucun appel réseau (H15) : `PrivacyTest` vérifie à chaque build l'absence d'API réseau, de
journalisation et de presse-papiers dans son code ([`keyboard.md`](keyboard.md)). Les mots
appris, les photos et les thèmes du Studio restent aussi sur le téléphone (ADR-038, H11). Le
serveur ne garde que l'empreinte SHA-256 des jetons d'achat. Les statistiques n'ont ni compte, ni
adresse IP, ni texte ; leurs événements exigent un adulte consentant (ADR-053).

## 2. Architecture générale

| Partie | Dossier | Technologie | Rôle |
|---|---|---|---|
| Clavier | `mobile/android/keyboard` | Kotlin, `InputMethodService`, processus `:keyboard` (ADR-002) | Saisie, suggestions, dessin du thème. Lit des fichiers locaux, sans réseau. |
| App compagnon | `mobile/lib` | Flutter, Riverpod, go_router (ADR-001) | Onboarding, catalogue, Studio, achats, publicités, compte. Seule partie qui parle au serveur. |
| Backend | `backend/supabase` | Supabase auto-hébergé : PostgreSQL, GoTrue, PostgREST, Storage, Edge Runtime Deno (ADR-003) | Données, fichiers, achats, droits. |
| Back-office | `admin/` | React, Vite, TypeScript, Mantine (ADR-004) | Catalogue et configuration, pour les administrateurs. |
| Pages publiques | `web/` | HTML statique servi par nginx | Confidentialité, suppression de compte, modèle de l'e-mail de code (H18, ADR-054). |

- L'app et le clavier sont dans le même APK. L'app écrit dans `filesDir/keyboard/`, le clavier
  lit (contrat de fichiers : [`keyboard.md`](keyboard.md)).
- Achats, abonnements, droits et récompenses ne sont écrits que par les fonctions Edge (rôle de
  service). Les clients lisent seulement leurs lignes (RLS, [`data-model.md`](data-model.md)).
- Google Play est la source de vérité : le serveur relit chaque achat chez Google avant
  d'accorder un droit (ADR-043, ADR-048, ADR-049).
- Les simulations (`mock-play`, `mock-admob`) n'existent qu'en développement : le routeur des
  fonctions refuse de démarrer avec `ALLOW_MOCKS=true` en production (ADR-008).
- Les tâches planifiées tournent dans la base (`pg_cron`), sans conteneur dédié.

### Environnements

| | Local (`docker-compose.yml`) | Production (`infrastructure/vps/docker-compose.yml`) |
|---|---|---|
| Entrée de l'API | Kong, `http://localhost:8000` (émulateur : `http://10.0.2.2:8000`) | nginx du serveur (HTTPS, certbot), puis Caddy : `https://keyzavia-api.kelenix.com` |
| Back-office | `http://localhost:3001` | `https://keyzavia-admin.kelenix.com` |
| Pages publiques | `http://localhost:3002` | `https://keyzavia.kelenix.com` |
| E-mails | Mailpit, `http://localhost:8025` | aucun envoi pour l'instant : SMTP vide (tâche 10) |
| Achats et publicités | simulés (`mock-play`, `mock-admob`), publicités de test | Google Play et AdMob réels ; compte de service Google Play pas encore créé (tâche 5) |
| Outils | Studio Supabase facultatif (profil `tools`) | ni Kong, ni Mailpit, ni Studio |
| Variante de l'app | `dev` (`com.keyzavia.app.dev`, `env/dev.json`) | `prod` (`lib/main_prod.dart`, sans code de simulation) |

En local, tous les ports sont liés à `127.0.0.1`. En production, seuls Caddy (8303), `admin`
(8304) et `web` (8305) sont publiés, sur `127.0.0.1`, pour le nginx du serveur. Déploiement
depuis `main` ([`infrastructure/vps/README.md`](../infrastructure/vps/README.md)) ; base et
fichiers sauvegardés chaque nuit (ADR-060). Chaque service permanent a une limite de mémoire.

## 3. Diagramme des composants

Vue de production. En local, Kong remplace nginx et Caddy, et Mailpit reçoit les e-mails.

```mermaid
flowchart LR
  subgraph TEL["Téléphone Android"]
    APP["App Flutter"]
    FILES[("filesDir/keyboard/<br/>thème, réglages, rights.jwt")]
    IME["Clavier IME Kotlin"]
  end
  subgraph VPS["Serveur KVM 2"]
    NGINX["nginx du serveur<br/>HTTPS"]
    CADDY["caddy<br/>passerelle de l'API"]
    AUTH["auth<br/>GoTrue"]
    REST["rest<br/>PostgREST"]
    STO["storage"]
    FN["functions<br/>Edge Runtime"]
    DB[("db<br/>PostgreSQL + pg_cron")]
    ADM["admin<br/>back-office"]
    WEB["web<br/>pages publiques"]
  end
  NAV["Navigateur de l'administrateur"]
  GP["Google Play"]
  AM["AdMob"]
  APP -->|écrit| FILES
  IME -->|"lit seulement"| FILES
  APP -->|"HTTPS keyzavia-api"| NGINX
  NAV -->|"keyzavia-admin, puis l'API"| NGINX
  NGINX --> CADDY & ADM & WEB
  CADDY --> AUTH & REST & STO & FN
  FN -->|"entrée interne, port 8000"| CADDY
  AUTH & REST & STO --> DB
  AUTH -->|"modèle de l'e-mail"| WEB
  APP -->|Billing| GP
  APP -->|annonces| AM
  GP <-->|"RTDN, vérification des achats"| FN
  AM -->|"rappel SSV"| FN
```

- Le clavier n'a aucun lien réseau : il lit ce que l'app dépose. Dans le Studio, l'app affiche
  la vue Kotlin du clavier (`PlatformView`) : un seul moteur de dessin.
- Caddy a deux entrées. La publique (`:80`) répond 404 à `/auth/v1/admin*`. L'interne (`:8000`,
  réseau Docker seulement) sert aux fonctions, dont `account-delete`.

## 4. Diagramme des cas d'utilisation

### 4.1 Application mobile

```mermaid
flowchart LR
  U((Utilisateur))
  GP((Google Play))
  AM((AdMob))
  UC1(["Activer le clavier et taper"])
  UC2(["Appliquer un thème du catalogue"])
  UC3(["Créer un thème dans le Studio"])
  UC4(["Emojis, stickers, texte stylisé"])
  UC5(["Acheter un contenu"])
  UC6(["S'abonner à Keyzavia Plus"])
  UC7(["Débloquer un thème 24 h par une vidéo"])
  UC8(["Restaurer ses achats"])
  UC9(["Ajouter un e-mail, compte facultatif"])
  UC10(["Supprimer son compte ou ses données"])
  U --- UC1 & UC2 & UC3 & UC4 & UC5
  U --- UC6 & UC7 & UC8 & UC9 & UC10
  UC5 & UC6 & UC8 --- GP
  UC7 --- AM
```

### 4.2 Back-office

```mermaid
flowchart LR
  A((Administrateur))
  SA((Super administrateur))
  B1(["Se connecter : mot de passe + code TOTP"])
  B2(["Gérer thèmes, catégories, collections"])
  B3(["Gérer polices et packs de stickers"])
  B4(["Publier, programmer, archiver"])
  B5(["Rédiger les notifications"])
  B6(["Régler la configuration de l'app"])
  B7(["Voir tableau de bord, achats, abonnements"])
  B8(["Lire le journal d'audit"])
  SA -.->|"a tous les droits de"| A
  A --- B1 & B2 & B3 & B4
  A --- B5 & B6 & B7 & B8
```

- Toute écriture exige une session `aal2` (code TOTP validé) ; cinq erreurs en 15 minutes
  bloquent le compte 15 minutes (ADR-040). Achats et abonnements : lecture seule (ADR-041).
- Pas d'écran pour les administrateurs : le propriétaire lance `create-admin.sh` et
  `reset-mfa.sh` sur le serveur (ADR-061). La base réserve rôles et administrateurs au
  super-administrateur en `aal2`.

## 5. Relations entre les données

[`data-model.md`](data-model.md) décrit toutes les tables, leurs règles d'accès et les buckets,
sans diagramme des relations : voici les tables principales et leurs clés étrangères.

### 5.1 Catalogue et offre commerciale

```mermaid
erDiagram
  categories ||--o{ themes : "contient"
  themes ||--o{ theme_assets : "a pour fichiers"
  sticker_packs ||--o{ stickers : "contient"
  collections ||--o{ collection_items : "regroupe"
  themes |o--o{ collection_items : "figure dans"
  sticker_packs |o--o{ collection_items : "figure dans"
  fonts |o--o{ collection_items : "figure dans"
  products ||--o{ product_items : "donne accès à"
  themes |o--o{ product_items : "vendu par"
  sticker_packs |o--o{ product_items : "vendu par"
  fonts |o--o{ product_items : "vendu par"
  sounds |o--o{ product_items : "vendu par"
```

### 5.2 Utilisateurs, commerce et droits

```mermaid
erDiagram
  auth_users ||--o| profiles : "a"
  auth_users ||--o{ devices : "installations"
  auth_users ||--o{ favorites : "marque"
  auth_users |o--o{ purchases : "achète"
  auth_users |o--o{ subscriptions : "souscrit"
  auth_users ||--o{ ad_rewards : "regarde"
  auth_users ||--o{ entitlements : "détient"
  auth_users |o--o{ downloads : "télécharge"
  products ||--o{ purchases : "vendu dans"
  products ||--o{ subscriptions : "vendu dans"
  subscriptions ||--o{ subscription_events : "historique"
  purchases |o--o{ entitlements : "génère"
  subscriptions |o--o| entitlements : "génère"
  ad_rewards |o--o| entitlements : "génère"
  roles ||--o{ administrators : "donne son rôle"
  auth_users ||--o| administrators : "peut être"
```

- `auth_users` désigne `auth.users`, table du service `auth` (utilisateurs anonymes compris).
- Un droit (`entitlements`) a exactement une origine (achat, abonnement ou récompense). Avec la
  portée `content`, il vise exactement un contenu.
- Achats et abonnements restent, sans personne rattachée, quand l'utilisateur est supprimé
  (`on delete set null`, ADR-054).
- Un thème cite sa police et son son dans sa configuration JSON (format ADR-005), sans clé
  étrangère. Les autres tables sont dans [`data-model.md`](data-model.md).

## 6. Parcours utilisateurs

### 6.1 Premier lancement et activation du clavier

7 étapes (INTAKE §7). L'app avance seule dès qu'Android signale le clavier activé ou choisi.

```mermaid
flowchart TD
  A["1. Bienvenue"] --> B["2. Confidentialité<br/>tranche d'âge, statistiques facultatives"]
  B --> C{"Clavier activé<br/>dans Android ?"}
  C -->|non| C1["3. Ouvrir « Clavier à l'écran »<br/>et confirmer les messages d'Android"]
  C1 --> C
  C -->|oui| D{"Keyzavia est le<br/>clavier actuel ?"}
  D -->|non| D1["4. Sélecteur de clavier d'Android"]
  D1 --> D
  D -->|oui| E["5. Choisir un des 6 thèmes inclus<br/>sans réseau"]
  C1 -.->|"Plus tard"| E
  D1 -.->|"Plus tard"| E
  E --> F["Thème copié dans filesDir/keyboard/theme/"]
  F --> G["6. Essai dans un champ de texte"]
  G --> H["7. Terminé, puis Accueil"]
```

- Ni compte, ni paiement, ni publicité imposés (§7). Les 6 thèmes inclus sont dans l'APK :
  l'onboarding marche en mode avion. La session anonyme s'ouvre plus tard, avec le catalogue
  (ADR-023). Statistiques désactivées par défaut, jamais pour un mineur (ADR-024).

### 6.2 Télécharger et appliquer un thème

```mermaid
sequenceDiagram
  autonumber
  actor U as Utilisateur
  participant A as App Flutter
  participant F as content-download
  participant S as Storage, bucket content
  participant K as Clavier
  A->>A: Affiche catalog.json, puis le rafraîchit par l'API REST
  U->>A: Ouvre la fiche d'un thème, touche « Télécharger et appliquer »
  alt thème payant sans droit
    A-->>U: Acheter, Keyzavia Plus ou vidéo récompensée (section 7)
  end
  A->>F: POST kind=theme et slug, avec la session anonyme ou non
  F->>F: Vérifie le droit, compte le téléchargement
  F-->>A: Configuration, URL signées 10 min, SHA-256 et taille
  A->>S: Télécharge chaque fichier, reprise par en-tête Range
  A->>A: Contrôle taille et SHA-256, package.json en dernier
  A->>A: Copie dans filesDir/keyboard/, theme.json en dernier
  Note over A,K: Thème payant, license.json et le thème gratuit gardé dans fallback/
  K->>K: Relit theme.json quand sa date de modification change
```

- Droit exigé : aucun pour `free` ; `plus` ou `content` pour `premium` ; `content` pour
  `purchase`. Un téléchargement compte une fois par utilisateur, contenu et version (ADR-032).
- Sans droit valable dans `rights.jwt`, le clavier affiche seul le thème de `fallback/` (ADR-044).

### 6.3 Créer un thème dans le Studio

```mermaid
flowchart TD
  A["Touche « Créer »"] --> B{"Limite gratuite atteinte ?<br/>3 thèmes par défaut"}
  B -->|"oui, sans Plus"| P["Proposition Keyzavia Plus"]
  B -->|non| C{"Fond"}
  C -->|photo| D["Sélecteur de photos d'Android<br/>sans permission"]
  D --> E["Recadrage à la taille du clavier"]
  C -->|"couleur ou dégradé"| F
  E --> F["Réglages : luminosité, couleurs, forme,<br/>transparence, bordures, police, sons, vibrations"]
  F -.->|"chaque réglage visible aussitôt"| G["Aperçu par le vrai clavier<br/>essai des touches"]
  F --> H["Enregistrer dans files/studio/<br/>limite vérifiée de nouveau"]
  H --> I["Appliquer : copie dans filesDir/keyboard/"]
  I --> J["Le clavier relit theme.json"]
```

- Rien ne quitte le téléphone : aucun code du Studio n'utilise le réseau, et
  `allowBackup="false"` exclut la sauvegarde Google Drive (ADR-038).
- Limites lues dans `app_settings.free_limits`, réglables dans le back-office. Réservé à Plus :
  dégradés multicolores et circulaires, formes au-delà des 3 libres, effets Halo et Onde (ADR-039).

## 7. Processus d'achat

Achat à l'unité (thème, pack, suppression des publicités). Décision : ADR-043.

```mermaid
sequenceDiagram
  autonumber
  actor U as Utilisateur
  participant A as App Flutter
  participant B as Google Play Billing
  participant F as purchase-verify
  participant G as API Google Play Developer
  participant D as PostgreSQL
  U->>A: Choisit d'acheter un contenu
  A->>B: Lance l'achat, prix affiché par Google Play
  B-->>A: Jeton d'achat
  A->>F: POST productId et purchaseToken, avec la session
  F->>G: Lit l'achat avec le compte de service
  G-->>F: État de l'achat
  alt paiement en attente
    F-->>A: 202 pending, aucun droit
  else annulé ou remboursé
    F-->>A: 409, aucun droit
  else payé
    F->>D: billing_record_purchase, empreinte du jeton et droits
    F->>G: Acquitte l'achat
    F-->>A: 200, droits et jeton signé
    A->>A: Écrit rights.jwt pour le clavier
  end
  Note over A: Le contenu se télécharge ensuite (section 6.2)
```

- **Une seule fois par jeton** (empreinte SHA-256), sans doublon de droit. **Restaurer** =
  renvoyer à `purchase-verify` les achats connus de Google Play : l'achat est rattaché à
  l'utilisateur qui le présente (nouveau téléphone, réinstallation).
- **Acquittement** : Google rembourse un achat non acquitté sous 3 jours ; un échec est rattrapé
  à la vérification suivante. **Prix** : l'app affiche celui de Google Play ; le serveur garde
  le prix de référence du produit, l'API ne donnant pas le prix payé.
- **Développement** : `mock-play` joue la boîte d'achat (« Achat simulé »). **Production
  aujourd'hui** : `GOOGLE_PLAY_SERVICE_ACCOUNT` est vide, donc `purchase-verify` répond
  `503 store_unavailable` jusqu'à la tâche 5.
- **Vidéo récompensée** (autre déblocage) : AdMob appelle `ad-reward` avec l'utilisateur et le
  thème. Après vérification de la signature, la base accorde 24 h, au plus 3 fois par 24 h
  glissantes, une fois par transaction. L'app attend la confirmation jusqu'à 12 s (ADR-046).

## 8. Cycle de vie des abonnements (Keyzavia Plus)

Une seule offre : `kz_plus`, mensuelle, à renouvellement automatique (ADR-048). Les états sont
ceux de Google Play, relus à chaque vérification et à chaque notification.

```mermaid
stateDiagram-v2
  [*] --> active : achat payé
  [*] --> pending : paiement en attente
  pending --> active : paiement reçu
  pending --> expired : paiement abandonné
  active --> active : renouvellement
  active --> grace_period : paiement refusé
  grace_period --> active : paiement rétabli
  grace_period --> on_hold : suspension
  on_hold --> active : paiement rétabli
  active --> paused : mise en pause
  active --> canceled : résiliation
  canceled --> active : réactivation
  canceled --> expired : échéance atteinte
  active --> expired : expiration
  on_hold --> expired : expiration
  active --> revoked : remboursement ou révocation
```

| État | Accès à Plus |
|---|---|
| `active` | oui, jusqu'à l'échéance de Google ; hors ligne, jusqu'à celle du jeton signé (30 jours) |
| `grace_period` | oui, jusqu'à la fin de la grâce |
| `canceled` | oui, jusqu'à la fin du mois payé |
| `pending`, `on_hold`, `paused`, `expired` | non |
| `revoked` | non, droit révoqué (`revoked_at`) |

- **Qui change l'état** : `purchase-verify` (vérification ou restauration par l'app) ;
  `play-notifications` (RTDN, état relu chez Google avant d'écrire) ; `pg_cron`
  `expire-canceled-subscriptions` (toutes les 15 minutes, abonnement résilié échu).
- Non dessinés, pour rester lisible : suspension depuis `active`, résiliation et remboursement
  depuis la grâce. Un remboursement ou une révocation mène toujours à `revoked`.
- Chaque événement est noté une fois dans `subscription_events` (ADR-016, ADR-049). Un
  réabonnement (`linkedPurchaseToken`) reste au même utilisateur.
- Fin de Plus : le clavier repasse seul au dernier thème gratuit ; l'app prévient et rend la
  police et le son du thème s'ils étaient réservés. Les thèmes du Studio restent.
- `paused` vient de Google Play ; la simulation ne le produit pas. Achats définitifs et
  suppression des publicités ne dépendent jamais de l'abonnement (§12.3). En production, les
  notifications Google Play ne sont pas encore branchées (tâche 5).

## 9. Publication des thèmes

Un thème se prépare en brouillon dans le back-office, puis se publie tout de suite ou à une date.
L'app le reçoit sans nouvelle version (ADR-041).

```mermaid
flowchart TD
  A["Administrateur, session aal2"] --> B["Brouillon : statut draft"]
  B --> C["Images faites dans le navigateur<br/>aperçu 1080 px, miniature 540 px"]
  C --> D[("Storage<br/>catalog public, content privé")]
  B --> E{"Action confirmée"}
  E -->|Publier| F["published, date = maintenant"]
  E -->|Programmer| G["scheduled, avec une date"]
  G --> H["pg_cron publish-scheduled-content<br/>chaque minute"]
  H --> I["Thème en ligne<br/>lecture publique, RLS is_live"]
  F --> I
  I --> J["App : rafraîchit le catalogue<br/>au lancement, puis après 30 min"]
  J --> K["Téléchargement par content-download"]
  I -->|Archiver| L["archived : retiré du catalogue,<br/>gardé par ceux qui l'ont"]
  A -.->|"chaque modification"| M[("audit_logs")]
```

- La base refuse de publier ou programmer un thème sans ses images ; le `slug` est figé après la
  première publication. Changer l'apparence d'un thème publié crée la version n + 1 : les
  téléphones voient la mise à jour, l'ancienne version reste pour ceux qui l'ont (ADR-041).
- Un thème vendu seul est relié à un produit `kz_...`, à créer aussi dans la Play Console
  (tâche 14). Rien n'est supprimé depuis le back-office ; `audit_logs` ne peut être ni modifié
  ni vidé.
- Les notifications suivent le même cycle, programmation comprise (ADR-056). Polices et packs de
  stickers se publient ou s'archivent tout de suite, sans programmation.

## 10. Documentation des services

### 10.1 Conteneurs

| Service | Image | Local | Production | Rôle |
|---|---|---|---|---|
| `caddy` | `caddy:2.11.9-alpine` | — | `127.0.0.1:8303` | Passerelle de l'API derrière nginx : `/auth/v1`, `/rest/v1`, `/storage/v1`, `/functions/v1` |
| `kong` | `supabase/kong:2.8.1` | `127.0.0.1:8000` | — | Passerelle de l'API en local (mêmes chemins, clés `anon` et `service_role`) |
| `db` | `supabase/postgres:17.11.0.006` | `127.0.0.1:5433` | interne | PostgreSQL et `pg_cron`, volume persistant |
| `auth` | `supabase/gotrue:v2.197.0` | interne | interne | Sessions anonymes, codes e-mail à 6 chiffres, TOTP des administrateurs, blocage après 5 échecs |
| `rest` | `supabase/postgrest:v16.5` | interne | interne | API REST du schéma `public`, filtrée par la RLS ; sans description OpenAPI en production |
| `storage` | `supabase/storage-api:v1.84.19` | interne | interne | Fichiers sur disque : buckets `catalog` (public) et `content` (privé, URL signées) |
| `functions` | `supabase/edge-runtime:v1.77.8` | interne | interne | Fonctions Edge (section 10.2) |
| `migrate` | `supabase/postgres:17.11.0.006` | au démarrage | sur demande, profil `outils` | Migrations, réglages par défaut ; démo en local seulement |
| `seed-assets` | `node:20-alpine` | après `migrate` | sur demande, profil `outils` | Envoie les fichiers du catalogue généré dans le stockage |
| `admin` | build `admin/Dockerfile` | `127.0.0.1:3001` | `127.0.0.1:8304` | Back-office (React compilé, nginx sans privilèges) |
| `web` | build `web/Dockerfile` | `127.0.0.1:3002` | `127.0.0.1:8305` | Pages publiques et modèle de l'e-mail de code lu par `auth` |
| `mailpit` | `supabase/mailpit:v1.31.3` | `127.0.0.1:8025` | — | Reçoit les e-mails en local |
| `meta`, `studio` | `postgres-meta`, `studio` | profil `tools`, Studio sur `:3010` | — | Outils de base de données facultatifs |

En production, `auth` limite les abus par l'adresse du visiteur (`X-Real-IP`, posé par nginx) :
30 comptes anonymes par heure et par adresse.

### 10.2 Fonctions Edge (`backend/supabase/functions`)

| Fonction | Appel | Appelant | Rôle | ADR |
|---|---|---|---|---|
| `main` | toute requête `/functions/v1/<nom>` | Edge Runtime | Routeur : lance la fonction demandée (150 Mo, 60 s) ; refuse `mock-*` hors simulation. | ADR-008 |
| `health` | `GET` | supervision | Répond `ok` et l'environnement, sans données ni authentification. | — |
| `content-download` | `POST {kind, slug}` + session | app | Vérifie le droit, compte le téléchargement, renvoie la configuration et des URL signées de 10 min avec SHA-256 et taille. | ADR-027, ADR-032 |
| `entitlements` | `POST` + session | app | Droits en vigueur et leur copie signée ES256 (30 jours) pour le clavier. | ADR-044 |
| `purchase-verify` | `POST {productId, purchaseToken}` + session | app | Vérifie l'achat ou l'abonnement chez Google Play, l'enregistre une fois, accorde les droits, l'acquitte. Sert aussi à restaurer. | ADR-043, ADR-048 |
| `play-notifications` | `POST ?token=…` (Pub/Sub) | Google Play | Jeton secret comparé en temps constant, package vérifié ; relit l'abonnement avant d'écrire ; achat remboursé : droits révoqués. | ADR-049 |
| `ad-reward` | `GET` (rappel signé) | AdMob | Vérifie la signature SSV, accorde le thème 24 h dans la limite du jour. | ADR-046 |
| `account-delete` | `POST` + session | app, page web | Refuse un administrateur ; efface les statistiques puis l'utilisateur ; achats gardés sans personne rattachée. | ADR-054 |
| `mock-play` | `POST`, `POST /event` + session | app `dev` | Simule la boîte d'achat et la vie d'un abonnement, puis envoie la notification comme Google. | ADR-043, ADR-049 |
| `mock-admob` | `GET /keys`, `POST /reward` + session | app `dev` | Simule AdMob : liste de clés et rappel signé vers `ad-reward`. | ADR-046 |

`_shared/` regroupe le code commun, testé par `npm run test:functions`.

### 10.3 Fonctions SQL et tâches planifiées

- Par `/rest/v1/rpc`, l'app appelle `record_activity` (compteurs par installation) et
  `record_events` (événements consentis, liste blanche, 50 par envoi, 1 000 par jour, ADR-053).
- `pg_cron` : `publish-scheduled-content` (chaque minute), `expire-canceled-subscriptions`
  (toutes les 15 minutes), `purge-old-statistics` et `purge-inactive-anonymous-users` (chaque
  nuit : statistiques et anonymes inactifs de plus de 13 mois, ADR-054).
