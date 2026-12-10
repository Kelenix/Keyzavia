# Configurer Google Play Billing (achats et abonnement)

## Comment ça marche

- L'app vend par Google Play : des thèmes, des packs, des stickers, la suppression des
  publicités (achats uniques) et **Keyzavia Plus** (abonnement mensuel).
- Chaque achat est vérifié par le serveur auprès de Google Play (fonction `purchase-verify`),
  puis confirmé à Google. L'app ne s'accorde jamais un droit seule
  ([ADR-043, ADR-048](../../DECISION_LOG.md)).
- Les changements d'abonnement (renouvellement, résiliation, remboursement…) arrivent par des
  notifications en temps réel (fonction `play-notifications`). Le serveur relit toujours l'état
  chez Google Play avant d'écrire ([ADR-049](../../DECISION_LOG.md)).
- En développement, les achats sont simulés (`mock-play`). Le serveur de production refuse
  toute simulation.

## 1. Créer les produits dans la Play Console ([tâche 14](../manual-tasks.md))

Les identifiants doivent être **exactement** ceux du catalogue. Ceux du catalogue de lancement
viennent de `backend/supabase/seed/10_catalog.sql` ([ADR-061](../../DECISION_LOG.md)). Le prix
facturé est celui choisi dans la Play Console ; le prix de référence du catalogue n'est
qu'indicatif.

| Identifiant | Type | Contenu | Prix de référence |
|---|---|---|---|
| `kz_plus` | abonnement | Keyzavia Plus, mensuel | 2,99 USD |
| `kz_remove_ads` | achat unique | Suppression des publicités | 5,99 USD |
| `kz_theme_kente_royal` | achat unique | Thème Kente Royal | 1,49 USD |
| `kz_theme_rose_velvet` | achat unique | Thème Rose Velours | 1,49 USD |
| `kz_theme_cyber_arena` | achat unique | Thème Cyber Arène | 1,49 USD |
| `kz_theme_sakura_twilight` | achat unique | Thème Sakura au crépuscule | 1,49 USD |
| `kz_theme_imperial_gold` | achat unique | Thème Or impérial | 1,49 USD |
| `kz_theme_black_marble` | achat unique | Thème Marbre noir | 1,49 USD |
| `kz_theme_neon_pulse` | achat unique | Thème Pulsation néon | 1,49 USD |
| `kz_theme_christmas_night` | achat unique | Thème Nuit de Noël | 1,49 USD |
| `kz_theme_ramadan_lanterns` | achat unique | Thème Lanternes du Ramadan | 1,49 USD |
| `kz_theme_halloween_party` | achat unique | Thème Fête d'Halloween | 1,49 USD |
| `kz_pack_electric` | achat unique | Pack Électrique (5 thèmes) | 2,99 USD |
| `kz_pack_luxe` | achat unique | Pack Luxe (3 thèmes) | 1,99 USD |
| `kz_pack_holidays` | achat unique | Pack Fêtes (3 thèmes) | 2,99 USD |
| `kz_stickers_hello_words` | achat unique | Stickers Mots doux | 0,99 USD |

1. Play Console › ton app › Monétiser › **Produits intégrés** › Créer un produit : identifiant
   exact, nom, prix. Puis **Activer**.
2. Monétiser › **Abonnements** › créer `kz_plus` :
   - un seul forfait de base, mensuel, à renouvellement automatique (identifiant conseillé :
     `monthly`, celui du catalogue) ; l'app vend ce forfait de base, sans offre ;
   - garder la période de grâce et la suspension activées : l'app les gère ;
   - activer.
3. Chaque nouveau thème vendu « Achat seul » dans le back-office demande son produit dans la Play
   Console, avec le même identifiant (`kz_theme_…`).

Si la Play Console refuse de créer un produit, envoyer d'abord un `.aab` en test interne
([tâche 8](../manual-tasks.md)).

## 2. Compte de service pour vérifier les achats ([tâche 5](../manual-tasks.md), étapes 1 à 4)

1. Dans Google Cloud, créer un projet et activer « Google Play Android Developer API ».
2. Créer un compte de service et télécharger sa **clé JSON**. Elle ne va jamais dans Git, ni
   dans une discussion.
3. Play Console › Utilisateurs et autorisations : inviter l'adresse du compte de service, avec
   les droits sur les commandes et les abonnements.
4. Mettre la clé sur le serveur. Ces commandes se tapent soi-même, dans un terminal de ce PC ;
   la clé ne s'affiche jamais :

   ```powershell
   scp "$env:USERPROFILE\Downloads\<nom-de-la-clé>.json" ocd-vps:play-key.json
   ssh ocd-vps 'cd /opt/keyzavia && umask 077 && grep -v ^GOOGLE_PLAY_SERVICE_ACCOUNT= .env > .env.new && echo GOOGLE_PLAY_SERVICE_ACCOUNT=$(base64 -w0 ~/play-key.json) >> .env.new && mv .env.new .env && shred -u ~/play-key.json && docker compose up -d functions'
   ```

   La seconde commande écrit la clé, encodée en base64, dans `GOOGLE_PLAY_SERVICE_ACCOUNT` du
   fichier `.env` du serveur, efface la copie envoyée, puis redémarre les fonctions.
5. Supprimer ensuite le fichier du dossier Téléchargements, ou le ranger dans un gestionnaire
   de mots de passe.

Le nom du paquet (`com.keyzavia.app`) est déjà fixé dans `infrastructure/vps/docker-compose.yml`.

## 3. Notifications en temps réel (RTDN) ([tâche 5](../manual-tasks.md), étapes 5 à 8)

1. Google Cloud › Pub/Sub : créer un sujet `play-notifications`.
2. Dans les autorisations du sujet, ajouter
   `google-play-developer-notifications@system.gserviceaccount.com` avec le rôle « Diffuseur
   Pub/Sub ».
3. Lire le jeton du serveur, dans ton propre terminal. Il s'affiche à l'écran : le copier
   seulement dans le champ de Google Cloud, nulle part ailleurs.

   ```powershell
   ssh ocd-vps "grep ^PLAY_NOTIFICATIONS_TOKEN= /opt/keyzavia/.env"
   ```

4. Créer pour ce sujet un abonnement de type **Push** vers :

   ```
   https://keyzavia-api.kelenix.com/functions/v1/play-notifications?token=<PLAY_NOTIFICATIONS_TOKEN>
   ```

   Sans le bon jeton, le serveur refuse la notification.
5. Play Console › Monétiser › Configuration de la monétisation › Notifications en temps réel
   pour les développeurs : saisir `projects/<projet>/topics/play-notifications`, puis
   enregistrer.
6. Vérifier : le bouton « Envoyer une notification de test » de la Play Console, puis :

   ```powershell
   ssh ocd-vps "cd /opt/keyzavia && docker compose logs --tail 50 functions"
   ```

   Le journal doit contenir `play-notifications: test notification received`.

## 4. Testeurs de licence et test interne

1. Play Console › Paramètres › **Test de licence** : ajouter les comptes Gmail des testeurs.
   Leurs achats utilisent des moyens de paiement de test, sans débit réel.
2. Envoyer le `.aab` en **test interne** ([tâche 8](../manual-tasks.md)) et y inscrire les mêmes
   testeurs. Chacun accepte l'invitation, puis installe l'app depuis Google Play.
3. Avant cela, désinstaller l'APK d'essai du téléphone ([`telephone.md`](telephone.md)).
4. Essayer : acheter un thème, souscrire à Keyzavia Plus, restaurer les achats sur un autre
   téléphone, résilier depuis « Gérer mon abonnement ». Pour les testeurs, Google renouvelle les
   abonnements en accéléré.

**Vérification** : le produit est « Actif » dans la Play Console ; l'achat apparaît dans Profil ›
Mes achats et dans le back-office (Achats et abonnements). Les remboursements se font dans la
Play Console ; le serveur les reçoit par les notifications et retire le droit.
