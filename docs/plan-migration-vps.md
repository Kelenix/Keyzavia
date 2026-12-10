# Plan de migration vers le VPS (quitter Supabase Cloud)

> Statut : **en cours** (2026-12-10). Les quatre apps tournent sur le KVM 2 ; leurs projets Cloud
> restent en place tant que les versions publiées sur Google Play les utilisent. La décision
> d'hébergement de Keyzavia est l'ADR-057, qui remplace l'ADR-045.

## Avancement (2026-12-10)

| App | API sur le KVM 2 | Reste à faire |
|---|---|---|
| Journal de Langue | `journal-api.kelenix.com` | nouvel AAB signé avec la clé d'envoi pour le test fermé, puis suppression du projet Cloud |
| Flirt Coach | `flirtcoach-api.kelenix.com` | idem |
| Histoires du Soir | `histoires-api.kelenix.com` | idem |
| Keyzavia | `keyzavia-api.kelenix.com` (pile : `infrastructure/vps/`) | SMTP, compte de service Google Play et notifications RTDN ; suppression du projet Cloud gratuit |

## Objectif

Héberger le backend de tes apps sur ton VPS Hostinger KVM 2 et ne plus payer Supabase Cloud.
Aujourd'hui, Supabase coûte environ 45 USD par mois : l'abonnement Pro, plus le calcul de
3 projets presque inutilisés. Le logiciel Supabase (PostgreSQL, Auth, API, Storage, fonctions)
est libre : on le garde, installé sur le VPS. Les apps ne changent donc que leur adresse et leur
clé.

## État relevé le 2026-12-10

### Le serveur cible : ton KVM 2 (alias SSH `ocd-vps`)

- **Système :** Ubuntu 26.04.
- **Capacité :** 2 vCPU, 7,7 Go de mémoire, 96 Go de disque.
- **Il héberge déjà :** liveocd.com, foliorive.com, cv30secondes.com, sysitravel.com et, depuis
  le 10 décembre, **kelenix.com** (déménagé depuis l'ancien VPS).
- **Avec kelenix.com, il reste de la marge :** environ 3,8 Go de mémoire disponible, charge
  moyenne sous 1 sur 2 processeurs, disque rempli à 21 %.
- **Ses conventions :**
  - chaque app tourne dans Docker, avec des ports ouverts seulement sur la boucle locale ;
  - un fichier nginx par app, avec un certificat Let's Encrypt (certbot) ;
  - une sauvegarde chaque nuit dans `/opt/backups/<app>`, gardée 14 jours. Elle reste sur le
    même disque, comme sur l'ancien VPS.

### L'ancien VPS (alias SSH `kelenix-vps`)

- **Système :** Ubuntu 24.04.
- **Capacité :** **1 vCPU, 3,8 Go de mémoire, 48 Go de disque** : ce sont les caractéristiques
  d'un **KVM 1**, pas d'un KVM 2.
- **Il est saturé :**
  - charge moyenne de 1,1 à 1,6 sur 1 processeur ;
  - 1,8 Go de mémoire d'échange (swap) utilisé sur 2 ;
  - 1,3 Go de mémoire disponible ;
  - disque rempli à 61 %.
- **Il héberge déjà :** Kelenix, Melodya, Tchopi, Ponctio, SaasClair, Jaimanounou, le
  portfolio et n8n.
- **Ces apps suivent un modèle allégé :** des briques Supabase (`postgres`, `gotrue`,
  `postgrest`, `storage-api`, `edge-runtime`) derrière une petite passerelle nginx, avec des
  limites de mémoire. Le nginx du serveur les publie en HTTPS, avec des certificats Let's
  Encrypt (certbot) qui se renouvellent seuls.
- **Domaines déjà servis :** kelenix.com, kelenix.tech, tchopi.com (et api.tchopi.com),
  ponctio.com, saasclair.com (et api.saasclair.com), jaimanounou.com, mélodya.com et
  lionel-dev.site.
- **Sauvegardes :** quotidiennes (Kelenix, Melodya, portfolio), mais rangées **sur le même
  disque**. Si le serveur est perdu, elles le sont aussi.

### Les projets Supabase Cloud

| Projet | Plan | Activité sur 7 jours | Ce qu'il utilise | Dépôt |
|---|---|---|---|---|
| Flirt Coach | Pro (~10 USD/mois) | 79 requêtes | 19 migrations ; 8 fonctions (IA Anthropic, webhook RevenueCat, vérification AdMob, suppression de compte…) | `SVILUPPO/Flirt Coach` |
| Journal de Langue | Pro (~10 USD/mois) | 82 requêtes | 14 migrations ; 6 fonctions (IA, webhook RevenueCat, récompenses AdMob) ; connexion Google et Apple | `SVILUPPO/Journal de Langue` |
| Histoires du Soir | Pro (~10 USD/mois) | 166 requêtes | à relever | **absent de ce PC** |
| Keyzavia | gratuit | essais | 11 migrations ; 2 fonctions (Inc-9 en ajoute) ; hooks de blocage du back-office | ce dépôt |
| Melodya | gratuit | très actif (6 278 requêtes en 24 h) | déjà installé aussi sur le VPS | à clarifier |

## Ce qu'il faut pour les connexions : un nom de domaine, oui

Une app Android ne parle qu'en HTTPS. Un certificat HTTPS se délivre pour un nom, pas pour une
adresse IP nue. Et l'adresse du serveur est gravée dans l'app : avec un nom qui t'appartient, tu
pourras changer de serveur plus tard sans republier l'app.

**Tu n'as rien à acheter.** Je propose des sous-domaines de kelenix.com. Tes utilisateurs ne
voient jamais cette adresse : elle ne sert qu'aux échanges entre l'app et le serveur.

| App | Adresse de l'API |
|---|---|
| Keyzavia | `keyzavia-api.kelenix.com` |
| Flirt Coach | `flirtcoach-api.kelenix.com` |
| Journal de Langue | `journal-api.kelenix.com` |
| Histoires du Soir | `histoires-api.kelenix.com` |

Pour chaque app, la connexion demande cinq choses :

1. **Un enregistrement DNS de type A** : `<app>-api.kelenix.com` → adresse IP du VPS. Il se crée
   chez **Squarespace**, qui gère les DNS de kelenix.com.
2. **Un certificat HTTPS** Let's Encrypt, gratuit et renouvelé automatiquement par certbot.
3. **Un site nginx** qui relaie ce nom vers la passerelle de l'app (port local `127.0.0.1:…`).
4. **Dans l'app**, l'adresse `https://<app>-api.kelenix.com` et la nouvelle clé publique (anon).
   Elles sont passées au moment de la compilation (`--dart-define`), jamais écrites dans le code.
5. **Pour les e-mails** (codes de connexion, mot de passe oublié), un service SMTP et ses
   enregistrements DNS (SPF, DKIM) sur le domaine d'envoi.

Plus tard, Keyzavia aura besoin de son propre domaine pour sa page publique, sa politique de
confidentialité sur le Play Store et l'expéditeur de ses e-mails : `keyzavia.com` était libre le
2026-12-10, pour environ 10 € par an. Ce n'est pas nécessaire pour l'API.

## Étape 0 : préparer le VPS (avant toute migration)

1. **Installer les apps sur le KVM 2**, pas sur l'ancien VPS. L'ancien est saturé : 4 apps de
   plus demandent environ 1,2 Go. Le KVM 2 en a 3,8 de libres. Rien à acheter.
2. **Sauvegardes hors du serveur.** Créer un espace de stockage objet : Cloudflare R2 (offre
   gratuite) ou Backblaze B2 (quelques centimes par mois). Une copie quotidienne y envoie les
   sauvegardes de **toutes** les apps, y compris celles déjà en place. On teste une
   restauration une fois par mois.
3. **Surveillance.** Une alerte gratuite (UptimeRobot) sur chaque adresse `…-api`, plus une
   alerte quand le disque dépasse 80 %.
4. **E-mails.** Un compte SMTP (Brevo : 300 e-mails par jour gratuits), avec SPF et DKIM sur
   kelenix.com.

## Migration d'une app (même méthode pour chacune)

1. **Pile sur le VPS.** Dans `/opt/<app>/`, sur le modèle de Foliorive, déjà en place sur le KVM 2 : `postgres`, `gotrue`,
   `postgrest`, `storage-api` (si l'app stocke des fichiers), `edge-runtime` (fonctions), une
   passerelle nginx et un conteneur de sauvegarde quotidienne. Chaque service a une limite de
   mémoire, et les ports restent liés à `127.0.0.1`.
2. **DNS, certificat et site nginx** pour `<app>-api.kelenix.com`.
3. **Secrets** dans `/opt/<app>/.env`, jamais dans Git ni dans le chat :
   - les clés générées pour la pile (JWT, clé anon, clé service) ;
   - les secrets des fonctions : clé Anthropic, RevenueCat, AdMob, modèles…
   - Supabase ne permet pas de relire ces secrets. Tu les ressaisis depuis leurs consoles
     d'origine ou ton gestionnaire de mots de passe.
4. **Copie des données depuis Supabase Cloud :**
   - `supabase db dump` (rôles, schéma, données, comptes utilisateurs), puis restauration ;
   - copie des fichiers du stockage, s'il y en a ;
   - déploiement des fonctions.
   Les mots de passe des utilisateurs sont copiés avec la base. Leurs sessions ouvertes, elles,
   ne survivent pas : chacun se reconnecte une fois.
5. **Configuration de la connexion :**
   - adresse du site et liens de retour autorisés ;
   - SMTP ;
   - fournisseurs Google et Apple (Journal de Langue), avec les identifiants clients repris des
     consoles Google et Apple.
6. **Webhooks externes :** remplacer l'adresse des fonctions chez RevenueCat et AdMob (Flirt
   Coach, Journal de Langue).
7. **App :** recompiler avec la nouvelle adresse et la nouvelle clé, installer sur ton téléphone,
   tester le parcours complet (compte, achat de test, IA, pubs).
8. **Bascule.** Une semaine d'observation, une dernière sauvegarde du projet Cloud, puis sa
   suppression, **projet par projet et seulement avec ton accord**.

## Ordre proposé

1. **Étape 0** : sauvegardes hors serveur, surveillance, SMTP.
2. **Journal de Langue, puis Flirt Coach, puis Histoires du Soir.** Chaque projet supprimé du
   Cloud économise environ 10 USD par mois.
3. **Résilier le plan Pro** (repasser l'organisation « Application Mobile » en Free) dès qu'elle
   n'a plus de projet. Le prochain prélèvement tombe le 20 décembre.
4. **Keyzavia**, déployé depuis `main` : sa pile Docker existe déjà, il reste la version de
   production (sans Mailpit ni Studio exposé, SMTP réel). Le projet Cloud gratuit sert aux essais
   d'ici là.
5. **Melodya** : vérifier quelle base l'app utilise vraiment (Cloud ou VPS), puis arrêter
   l'autre.

## Coût après migration

| Poste | Coût |
|---|---|
| VPS KVM 2 | déjà payé : aucun coût en plus |
| Sauvegardes hors serveur | 0 à 1 €/mois |
| Domaine | aucun (kelenix.com déjà à toi) |
| SMTP | 0 € (offre gratuite) |
| Supabase | 0 € |

Au lieu d'environ 45 USD par mois.

## Ce que tu dois faire toi-même

1. **Créer les enregistrements A** chez Squarespace, ou me laisser le faire dans ton Chrome.
2. **Ouvrir le compte de sauvegarde** (R2 ou B2) et **le compte SMTP** (Brevo). Tu écris toi-même
   leurs clés dans le `.env` du VPS.
3. **Mettre le dépôt d'Histoires du Soir sur ce PC**, ou me dire où il est.
4. **Réunir les secrets des fonctions** (Anthropic, RevenueCat, AdMob) et les identifiants
   Google et Apple de Journal de Langue.
5. **Valider chaque suppression** de projet Supabase Cloud.
