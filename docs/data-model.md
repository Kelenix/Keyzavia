# Modèle de données

Base PostgreSQL (Supabase auto-hébergé, ADR-003). Source de vérité : les migrations de
`backend/supabase/migrations/`, appliquées dans l'ordre par le service Docker `migrate`.

## Domaines

| Migration | Tables | Rôle |
|---|---|---|
| `…0100_foundation` | — | Extensions, schéma `private`, types communs (`access_type`, `content_status`, `billing_environment`), fonctions de contrôle (textes traduits, slugs, publication). |
| `…0150_theme_schema` | — | Copie du JSON Schema des thèmes (`shared/theme-schema/`), utilisée par la contrainte de `themes.config`. |
| `…0200_administration` | `roles`, `administrators`, `audit_logs` | Administrateurs, rôles, journal d'audit immuable. |
| `…0300_catalog` | `categories`, `themes`, `theme_assets`, `fonts`, `sticker_packs`, `stickers`, `sounds`, `collections`, `collection_items`, `products`, `product_items` | Catalogue publié et offre commerciale. |
| `…0400_users` | `profiles`, `devices`, `user_preferences`, `favorites`, `consents` | Données propres à chaque utilisateur (jamais de texte saisi). |
| `…0500_commerce` | `purchases`, `subscriptions`, `subscription_events`, `ad_rewards`, `entitlements`, `downloads` | Achats vérifiés, abonnements, récompenses, droits, téléchargements. |
| `…0600_engagement` | `notifications`, `app_settings`, `analytics_event_types`, `analytics_events` | Notifications, configuration à distance, statistiques pseudonymes. |
| `…0700_storage` | buckets `catalog`, `content` | Fichiers : images publiques / contenus téléchargeables privés. |
| `…0800_scheduled_jobs` | tâches `pg_cron` | Publication programmée, fin des abonnements résiliés, purge des statistiques (13 mois). |
| `…0900_theme_trends` | fonction `theme_trends(days)` | Téléchargements récents par thème publié (section « Tendances », ADR-028) : des comptes, jamais d'utilisateur. |
| `20261210…0100_back_office` | `private.sign_in_failures`, fonctions `admin_dashboard(days)`, `admin_theme_stats(theme)` | Blocage après 5 échecs de connexion (crochets GoTrue, ADR-040) ; un contenu publié ou programmé doit avoir ses images, son aperçu ou sa couverture ; identifiant figé après publication (ADR-041) ; chiffres du back-office, session `aal2` exigée (ADR-042). |
| `20261210…0200_billing` | fonctions `billing_record_purchase(...)`, `billing_record_reward(...)` | Achat vérifié enregistré une fois par jeton avec ses droits, rattaché à l'utilisateur qui le présente (restauration) ; vidéo récompensée : thème premium éligible, 24 h, au plus 3 par 24 h glissantes, une fois par transaction AdMob (ADR-043, ADR-046). Appelables seulement par le rôle de service. |
| `20261210…0300_subscriptions` | fonctions `billing_record_subscription(...)`, `billing_record_voided(...)` | État d'un abonnement Keyzavia Plus lu chez Google Play, enregistré une fois par jeton puis tenu à jour avec son droit `plus` et l'événement qui l'a changé ; réabonnement rattaché au même utilisateur ; achat remboursé ou révoqué : droits retirés (ADR-048, ADR-049). Appelables seulement par le rôle de service. |
| `20261210…0400_accounts` | fonctions `record_activity(...)`, `record_events(...)`, `account_delete_data(user)`, tâche `purge-inactive-anonymous-users` | Réglages du clavier synchronisés contrôlés champ par champ (`private.is_keyboard_settings`, aucun texte libre) ; compteurs d'activité par installation, sans consentement ; événements seulement pour un adulte consentant, sur une installation qu'il a déclarée, en liste blanche, 50 par envoi et 1000 par jour (ADR-053) ; effacement des statistiques d'un utilisateur supprimé ; purge des anonymes inactifs depuis 13 mois (ADR-054) ; tableau de bord : activation, rétention J1/J7/J30, thèmes consultés et appliqués, désabonnement. |

## Règles transverses

- **RLS sur toutes les tables** (vérifié par les tests). Trois profils d'accès :
  - *Catalogue* : lecture publique des contenus publiés (`private.is_live`) ; écriture réservée aux
    administrateurs ayant validé leur second facteur (`private.is_admin_aal2()`, MFA TOTP).
  - *Données personnelles* : chaque utilisateur ne voit et ne modifie que ses lignes ; les champs
    modifiables sont limités par des privilèges de colonnes (ex. `profiles.display_name`).
  - *Commerce et statistiques* : lecture de ses propres lignes uniquement ; **aucune écriture
    depuis les clients**. Les Edge Functions (rôle service) vérifient chaque achat auprès de
    Google Play ou chaque vidéo récompensée (vérification serveur AdMob) avant d'écrire.
- **Journal d'audit** : toute modification faite par un administrateur sur le catalogue, l'offre,
  les notifications ou la configuration est tracée dans `audit_logs` (avant / après), table
  impossible à modifier ou vider.
- **Types d'accès** (H4) : `free` ; `premium` = inclus dans Keyzavia Plus, vendu seul uniquement
  s'il figure dans un produit (`product_items`), déblocable 24 h par vidéo si `reward_eligible` ;
  `purchase` = achat à l'unité uniquement.
- **Droits** (`entitlements`) : une ligne par droit, avec son origine (achat, abonnement ou
  récompense) et sa période. Un droit permanent (achat) n'a pas de fin ; un abonnement ou une
  récompense en a toujours une. Index uniques = traitement idempotent des vérifications.
- **Abonnement Keyzavia Plus** : donne accès s'il est actif, résilié mais pas encore échu ou en
  période de grâce ; jamais en attente de paiement, suspendu, en pause, expiré ou révoqué
  (ADR-048).
- **Identifiants Google Play** : seul le hachage SHA-256 du jeton d'achat est stocké.
- **Statistiques** : événements et propriétés en liste blanche (`analytics_event_types`), valeurs
  courtes et typées ; identifiant d'installation aléatoire, ni compte, ni adresse IP, ni texte.
- **Traductions** : colonnes `jsonb` `{"fr", "en", "it"}`, l'anglais est obligatoire (repli).
- **Démo** : colonne `is_demo` sur les données de démonstration ; transactions simulées en
  `environment = 'mock'` (ADR-019).

## Fichiers (Storage)

| Bucket | Accès | Contenu | Chemins |
|---|---|---|---|
| `catalog` | public | aperçus, miniatures, couvertures de packs, aperçus de polices | `themes/<slug>/v<n>/preview.png`, `sticker-packs/<slug>/cover.png`, `fonts/<slug>/preview.png` |
| `content` | privé | fonds de thèmes, polices, stickers, sons | `themes/<slug>/v<n>/background.png`, `fonts/<slug>/<fichier>`, `stickers/<pack>/<slug>.png`, `sounds/<slug>.wav` |

Les fichiers privés sont servis par URL signée de courte durée, après vérification du droit par
une Edge Function.

`themes.size_bytes` = fond + son + police du thème : ce que le téléphone télécharge réellement.

## Edge Functions

| Fonction | Appel | Rôle |
|---|---|---|
| `health` | `GET` | Vérifie que les fonctions répondent. |
| `account-delete` | `POST` avec la session | Supprime l'utilisateur de la session et ses données (statistiques de ses installations, puis cascade : profil, installations, réglages, favoris, consentements, droits, vidéos récompensées ; les téléchargements restent, sans personne rattachée) ; les achats restent sans personne rattachée ; refuse un compte administrateur (ADR-054). Appelée par l'app et par la page web de suppression. |
| `content-download` | `POST {kind, slug}` avec la session (anonyme ou non) ; `kind` = `theme`, `sticker_pack`, `font` ou `sound` | Vérifie le droit au contenu, renvoie la configuration d'un thème et, pour chaque fichier, une URL signée de 10 minutes, son SHA-256 et sa taille ; compte un téléchargement par utilisateur, contenu et version (ADR-027, ADR-032). Un thème vient avec son fond, son son et sa police ; un pack avec ses stickers ; une police ou un son seul. |
| `entitlements` | `POST` avec la session | Droits en vigueur et leur copie signée ES256, valable 30 jours, lue par le clavier (ADR-044). |
| `purchase-verify` | `POST {productId, purchaseToken}` avec la session | Vérifie l'achat ou l'abonnement chez Google Play, l'enregistre une fois, accorde les droits et l'acquitte ; sert aussi à restaurer les achats (ADR-043, ADR-048). |
| `play-notifications` | `POST ?token=…` (Pub/Sub de Google Play) | Notifications d'abonnement et de remboursement : jeton secret vérifié, abonnement relu chez Google avant d'écrire, droits révoqués après un remboursement (ADR-049). |
| `ad-reward` | `GET` (rappel signé d'AdMob) | Vérifie la signature de la vidéo récompensée et accorde le thème 24 heures, dans la limite du jour (ADR-046). |
| `mock-play`, `mock-admob` | avec la session, variante `dev` seulement | Simulent Google Play et AdMob en développement ; refusées en production (ADR-008, ADR-043, ADR-046). |
| `main` | toute requête `/functions/v1/<nom>` | Routeur qui lance la fonction demandée. |

Aucun fichier n'est jamais envoyé par les utilisateurs (photos du Studio conservées sur le
téléphone).
