# Revue de sécurité — Keyzavia

État au 10 décembre 2026 (Inc-11). Chaque exigence de sécurité de l'INTAKE (§25) est reliée à ce
qui la garantit et aux tests qui le prouvent. Tous ces tests passent ; on les relance ainsi :

| Commande | Ce qu'elle couvre |
|---|---|
| `npm run test:db` | Règles de la base (pgTAP, `backend/supabase/tests/`) |
| `npm run test:functions` | Signatures, droits, Google Play, AdMob (`backend/supabase/functions/_shared/`) |
| `npm run test:subscriptions`, `npm run test:accounts` | Parcours de bout en bout sur la pile Docker (`infrastructure/scripts/e2e/`) |
| `cd admin && npm run e2e` | Back-office dans un navigateur (`admin/e2e/`) |
| `cd mobile && flutter test` | Application (`mobile/test/`) |
| `cd mobile/android && ./gradlew :keyboard:testDebugUnitTest` | Clavier (`mobile/android/keyboard/src/test/`) |

## Exigences §25

| Exigence | Ce qui la garantit | Preuves |
|---|---|---|
| **Protection des comptes administratifs** | Mot de passe + second facteur TOTP obligatoire ; blocage 15 min après 5 échecs, mot de passe et code comptés à part (ADR-040) ; un compte administrateur ne peut pas être supprimé depuis l'app ni la page web (ADR-054). | `05_back_office.sql` (« after five failures even the right password is refused », « the lockout only concerns the attacked account », « the lockout ends after 15 minutes ») ; `auth.spec.ts` (second facteur, non-administrateur refusé, 5 mauvais mots de passe) ; `accounts.test.mjs` (« an administrator account cannot be deleted from the app ») |
| **Contrôle des permissions** | RLS sur toutes les tables ; écriture du catalogue réservée aux administrateurs en session `aal2` ; gestion des administrateurs réservée au super-administrateur ; privilèges de colonnes sur les données personnelles ; fonctions sensibles appelables seulement par le rôle de service. | `02_rls.sql` (27 tests : chacun ne voit que ses lignes, champs protégés, audit et statistiques illisibles) ; `permissions.spec.ts` ; `08_accounts.sql` (« users cannot call the erasure directly », « only for one of their own installations ») ; `accounts.test.mjs` (« each user only their own ») |
| **Accès non autorisé aux contenus premium** | Fichiers dans un bucket privé, servis par URL signée de 10 minutes après vérification du droit par `content-download` (ADR-027) ; droits signés par le serveur pour le clavier hors connexion (ADR-009). | `content_downloader_test.dart` (« premium without a right ») ; `catalog_screens_test.dart` (« a premium theme stays locked ») ; `RightsTest.kt` (« a forged or foreign token unlocks nothing ») ; `billing.test.ts` (jeton de droits, signatures) |
| **Falsification des achats** | Chaque achat et abonnement est vérifié auprès de Google Play par le serveur avant d'écrire ; un jeton compte une fois (hachage SHA-256) ; notifications Google Play protégées par un secret et rejouées sans effet (ADR-043, ADR-048). | `billing.test.ts` (« a JWS is accepted with its key only, and not once altered », « the simulated store accepts its own tokens for the right product only ») ; `07_subscriptions.sql` (« the same token is recorded once », « a notification about an unknown token records nothing ») ; `subscriptions.test.mjs` (« notifications: only a signal, secret-protected, each handled once ») |
| **Réutilisation des récompenses** | Rappel AdMob vérifié par signature ; une transaction AdMob compte une fois ; 3 déblocages au plus par 24 h glissantes (ADR-046). | `06_billing.sql` (« the same AdMob transaction counts once », « a reward for an unknown user grants nothing ») ; `billing.test.ts` (« an AdMob callback is verified over everything before the signature ») |
| **Importation de fichiers malveillants** | Aucun fichier envoyé par les utilisateurs (photos du Studio gardées sur le téléphone) ; fichiers téléchargés vérifiés par SHA-256 et taille ; thèmes validés par leur JSON Schema côté base et côté clavier ; noms de fichiers des packs confinés à leur dossier ; types et tailles limités par bucket. | `content_downloader_test.dart` (« a damaged file is refused, deleted and downloaded again ») ; `KeyboardThemeTest.kt` (« unknown versions and broken files are refused ») ; `StickerPackTest.kt` (« a name that could leave the pack's folder is ignored ») ; `01_schema.sql` (« an incomplete theme config is rejected ») |
| **Absence de collecte des frappes** | Le clavier n'a aucun accès réseau, aucune bibliothèque réseau, publicitaire ou d'analytics (H15) ; suggestions et mots appris calculés et gardés sur le téléphone ; les statistiques n'acceptent que des noms et propriétés en liste blanche, sans texte libre (ADR-053). | `PrivacyTest.kt` (3 tests : ni réseau, ni presse-papiers, ni journal dans le code du clavier ; aucune permission réseau ; aucune bibliothèque réseau) ; `08_accounts.sql` (« only the properties of that event », « no long text in a property », « no free text in a name ») ; `accounts.test.mjs` (« no other property, no text ») |
| **Absence de données sensibles dans les journaux** | Ni le clavier ni l'app n'écrivent dans les journaux Android (aucun `Log`, `print` ou `debugPrint` dans leur code) ; seul le hachage des jetons d'achat est stocké ; le journal d'audit ne contient que les changements des administrateurs. | `PrivacyTest.kt` (« keyboard code never logs, reads the clipboard or touches the network ») ; `02_rls.sql` (« users cannot read the audit log ») |

## Revue des ajouts de l'Inc-11

- **Compte par code e-mail** (ADR-052) : code à 6 chiffres valable 10 minutes, utilisable une
  fois, envois limités par le service d'authentification. Une adresse inconnue ne reçoit rien et
  la page web répond pareil, sans révéler qui a un compte. Pas de mot de passe ni de lien.
  Preuves : `accounts.test.mjs` (« a code works once », « a wrong code opens nothing », « an
  unknown address gets no e-mail and no account »), `account_api_test.dart`.
- **Suppression** (ADR-054) : `account-delete` vérifie la session, efface les statistiques des
  installations de l'utilisateur, puis l'utilisateur ; sa session ne sert plus à rien ensuite.
  Preuves : `accounts.test.mjs` (« deleting an account from the web page erases it and its
  data »), `account_test.dart`. Rejoué sur l'émulateur et dans le navigateur le 10/12/2026.
- **Page de suppression** : Content-Security-Policy stricte (aucun script tiers, aucun cadre),
  `nosniff`, `no-referrer` ; la session n'existe que dans la mémoire de la page.
- **Statistiques** (ADR-053) : fonction `security definer` à `search_path` vide ; consentement,
  âge, installation déclarée, quotas et liste blanche vérifiés par le serveur, quoi que l'app
  envoie. Preuves : `08_accounts.sql` (15 tests), `account_test.dart`.
- **Synchronisation** (ADR-055) : réglages du clavier contrôlés champ par champ, aucun texte libre ;
  mots appris jamais envoyés. Preuves : `08_accounts.sql`, `accounts.test.mjs`.
- **Notifications** (ADR-056) : lecture seule des nouveautés publiées avec la clé publique ; lien
  limité à une route de l'app (`^/[a-z0-9/_?=&.-]*$`), jamais une adresse externe ;
  `PendingIntent` immuable ; permission `POST_NOTIFICATIONS` demandée seulement quand
  l'utilisateur active les alertes, refus respecté.
- **Ouverture de la politique** : seules les adresses `http`/`https` sont ouvertes par l'app.
- **Aucun secret dans l'application** : l'adresse des pages publiques et la clé publique ne sont
  pas des secrets ; la clé de service reste sur le serveur.

## Points ouverts avant la production

Ils figurent dans [`manual-tasks.md`](manual-tasks.md) : SMTP réel et modèle d'e-mail (tâche 10),
adresse de contact définitive (tâche 11), pages publiques en HTTPS sur `keyzavia.kelenix.com` et
hébergement des données dans l'Union européenne (tâche 15), connexion Google (tâche 7).
