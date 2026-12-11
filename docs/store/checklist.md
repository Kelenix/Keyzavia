# Checklist de publication Google Play — Keyzavia

> INTAKE §29 « Checklist de publication Google Play ». État au 10 décembre 2026, version
> `1.0.0` (code de version 1). Coche chaque ligne quand elle est faite.
> « Tâche N » renvoie à `docs/manual-tasks.md`.
>
> **Qui fait quoi** : Claude remplit la Play Console, AdMob, Resend et Google Cloud dans ton
> Chrome. Toi : te connecter, payer, dire oui aux déclarations qu'il te montre, coller les clés
> secrètes sur le serveur, créer la clé d'envoi et compiler le `.aab`. Tableau complet :
> `docs/manual-tasks.md`, en tête.
>
> **Ordre réel de la Play Console** : les produits intégrés et l'abonnement ne peuvent être
> créés qu'après l'envoi d'un premier `.aab` qui contient la permission de facturation. On
> envoie donc d'abord une version en **test interne** (étape 5), puis on crée les produits
> (étape 6), puis on les essaie avec les testeurs (étape 7).

## Étape 0 — Avant d'ouvrir la Play Console

- [ ] Remplacer l'adresse provisoire `privacy@kelenix.invalid` par une vraie adresse de contact
      dans `web/public/privacy.html` et `web/public/delete-account.html` — **tâche 11**.
- [x] Mettre en ligne en HTTPS `https://keyzavia.kelenix.com/privacy.html` et
      `https://keyzavia.kelenix.com/delete-account.html`, et vérifier que l'hébergement des
      données est bien dans l'Union européenne (serveur à Paris) — **tâche 15**, faite le
      2026-12-10.
- [x] Brancher l'envoi d'e-mails (Resend) en production — **tâche 10**, fait le 2026-12-11. Sans lui, la
      page de suppression du compte ne peut envoyer aucun code : l'exigence de Google n'est pas
      remplie, et la création de compte ne marche pas.
- [x] Corriger les incohérences de la politique de confidentialité listées dans
      `docs/store/securite-des-donnees.md` § 6 (fait le 2026-12-10, ADR-061). À chaque nouveau
      changement du texte : mettre à jour sa date et `privacyPolicyVersion` dans l'app.
- [x] Back-office de production en ligne (`https://keyzavia-admin.kelenix.com`).
- [x] Créer ton compte administrateur — **tâche 13**, fait et connexion réussie le
      2026-12-10. Reste : changer le mot de passe, exposé sur une capture.
- [x] Catalogue de lancement publié sur le serveur : le catalogue généré, plus marqué `is_demo`
      (ADR-061).
- [x] Dans ton compte AdMob existant : l'app, les 4 blocs d'annonces, la vérification des
      récompenses (SSV) et le message de consentement RGPD — **tâche 6**, fait le 2026-12-11.
- [ ] Générer la clé d'envoi (upload key), la sauvegarder en deux endroits hors du dépôt, et
      écrire `mobile/android/key.properties` (`storeFile`, `storePassword`, `keyAlias`,
      `keyPassword`) — **tâche 8**. Ce fichier est ignoré par Git.
- [ ] Créer `mobile/env/prod.json` (ignoré par Git, `mobile/env/*.json`) avec :
      `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `RIGHTS_PUBLIC_KEY` (mêmes valeurs que
      `env/kvm2.json`), `WEB_URL` (facultatif, `https://keyzavia.kelenix.com` par défaut),
      `ADMOB_APP_ID`, `ADMOB_BANNER_ID`, `ADMOB_NATIVE_ID`, `ADMOB_INTERSTITIAL_ID`,
      `ADMOB_REWARDED_ID` (tâche 6). **Sans `ADMOB_APP_ID`, la version de production garde
      l'identifiant AdMob de test de Google et n'affiche aucune publicité**
      (`android/app/build.gradle.kts`).
- [ ] Essayer l'app et le clavier sur un vrai téléphone (conseillé) — **tâche 12**.

## Étape 1 — Compte développeur

- [x] Compte Google Play Console : il existe déjà (tes autres apps) — **tâche 4**. C'est le
      compte **Kelenix Tech**, de type **personnel** : la Play Console demande le test fermé de
      l'étape 8 avant la production.
- [ ] Déclarer le statut de **commerçant** (règlement européen sur les services numériques) :
      Keyzavia gagne de l'argent (publicités, achats), donc les coordonnées vérifiées du compte
      (adresse, téléphone, e-mail) seront affichées aux utilisateurs de l'Union européenne.
- [ ] Créer le profil de paiement (compte marchand), nécessaire pour vendre des produits
      intégrés et l'abonnement (Monétiser › Configuration de la monétisation).

## Étape 2 — Créer l'application

- [x] Toutes les applications › Créer une application (fait le 2026-12-11) :
  - nom : `Keyzavia : clavier et thèmes` (`docs/store/fiche.md` § 2) ;
  - langue par défaut : Français (France) – `fr-FR` ;
  - type : **Application** ; prix : **Gratuite** (ce choix ne peut plus être changé ensuite) ;
  - accepter les déclarations (règles du programme pour les développeurs, lois américaines sur
    l'exportation).

## Étape 3 — Fiche et paramètres de la fiche

- [ ] Paramètres de la fiche : catégorie **Personnalisation** (faite le 2026-12-11) ; restent
      les tags et les coordonnées (e-mail réel, tâche 11 ; site
      `https://keyzavia.kelenix.com`) — `fiche.md` § 4.
- [x] Fiche principale (`fr-FR`) : nom, description courte, description complète — `fiche.md`
      § 2 et § 3. En brouillon ; reste la déclaration « visuels créés avec l'IA ou non » à
      l'étape de relecture de la fiche (accord de l'utilisateur).
- [x] Visuels : `docs/store/visuels/icone-512.png`,
      `docs/store/visuels/presentation-1024x500.png`, captures de
      `docs/store/visuels/captures/` (au moins 2, en 9:16) — `fiche.md` § 5.
- [ ] Traductions `en-US` et `it-IT` : textes faits le 2026-12-11 ; les captures traduites
      n'existent pas encore (les captures françaises servent pour toutes les langues) —
      `fiche.md` § 3.2 et § 3.3.
- [ ] **Retirer de la fiche toute mention de fonctions absentes** : relire les trois textes
      avec la liste de `fiche.md` § 6 et les trois phrases à vérifier de `fiche.md` § 3.4
      (compte par e-mail, durée de la vidéo récompensée, vrai catalogue).

## Étape 4 — Formulaires (Règles et programmes › Contenu de l'application)

- [x] Politique de confidentialité : `https://keyzavia.kelenix.com/privacy.html` — tâche 15.
- [ ] Accès à l'application : « toutes les fonctionnalités sans restriction » —
      `classification.md` § 7. **En attente (2026-12-11)** : Google a changé le libellé ;
      « Non » ne vaut plus que si aucun contenu ne demande de paiement, et « Oui » couvre les
      achats, l'abonnement et la connexion par e-mail. Réponse retenue : « Oui », avec les
      identifiants du compte examinateur (ADR-062, construit le 2026-12-11). À remplir après la
      tâche 16 (code créé sur le serveur) et l'envoi d'un `.aab` qui contient ce changement.
- [x] Annonces : **Oui** — `classification.md` § 3. Enregistré le 2026-12-11.
- [ ] Classification du contenu (questionnaire IARC) — `classification.md` § 1. Demande
      l'adresse de contact (tâche 11).
- [ ] Public cible et contenu : 13-15, 16-17, 18 ans et plus — `classification.md` § 2.
      Bloqué par Google tant que « Accès à l'application » n'est pas rempli.
- [x] Sécurité des données, avec l'URL de suppression du compte
      `https://keyzavia.kelenix.com/delete-account.html` — `securite-des-donnees.md` ;
      tâches 10 et 15. Enregistré le 2026-12-11 (11 types de données) ; reste dans « à
      traiter » côté Google tant que le public cible n'est pas déclaré.
- [x] Identifiant publicitaire : **Oui**, trois finalités — `classification.md` § 4.
      Enregistré le 2026-12-11.
- [x] Application gouvernementale, fonctionnalités financières, santé : **Non** —
      `classification.md` § 8. Enregistré le 2026-12-11. Pas de déclaration « actualités »
      dans la liste de cette application.
- [ ] Statut de commerçant et conditions d'utilisation (déclaration demandée par Google) :
      à faire par l'utilisateur.

## Étape 5 — Compiler et envoyer le premier `.aab` en test interne

- [ ] Vérifier le numéro de version dans `mobile/pubspec.yaml` (`version: 1.0.0+1`). Chaque
      nouvel envoi doit avoir un nombre après le `+` plus grand que le précédent.
- [ ] **Compiler le `.aab` signé sur la machine personnelle de l'utilisateur**, celle où se
      trouvent la clé d'envoi et `key.properties` (signature décrite dans la **tâche 8**). Dans
      `mobile/` :

      ```
      flutter build appbundle --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
      ```

      Fichier produit : `mobile/build/app/outputs/bundle/prodRelease/app-prod-release.aab`.
      Sans `key.properties`, le build est signé avec la clé de débogage et Google le refuse.
- [ ] Tests › Test interne › Créer une version : accepter la **signature d'application Play**
      (Google garde la clé de signature, tu gardes la clé d'envoi) — tâche 8.
- [ ] Envoyer le `.aab`, écrire les notes de version (FR, EN, IT), publier la version de test
      interne.
- [ ] Ajouter les testeurs (liste d'adresses e-mail, 100 au plus) et leur envoyer le lien
      d'inscription.
- [ ] Explorateur d'app bundle : vérifier que les permissions sont celles de
      `classification.md` § 5, que la cible est Android 16 (targetSdk 36) et que l'app est
      compatible avec les pages mémoire de 16 Ko (exigence de Google).
- [ ] Lire le rapport de prélancement et corriger ce qui bloque.

## Étape 6 — Produits intégrés et abonnement

- [ ] Paramètres › Test des licences : ajouter les comptes Gmail des testeurs, pour acheter sans
      être débité.
- [ ] Monétiser › Produits intégrés : créer chaque produit avec **exactement** l'identifiant
      affiché dans l'onglet Vente du back-office (`kz_remove_ads`, `kz_theme_…`, `kz_pack_…`,
      `kz_stickers_…`), un nom, un prix, puis l'activer — **tâche 14**.
- [ ] Monétiser › Abonnements : créer `kz_plus`, offre de base mensuelle à renouvellement
      automatique, période de grâce et suspension activées, puis activer l'offre — **tâche 14**.
- [ ] Google Cloud : compte de service invité dans Utilisateurs et autorisations, sa clé dans le
      `.env` du serveur, notifications en temps réel (Pub/Sub) branchées sur
      `https://keyzavia-api.kelenix.com/functions/v1/play-notifications` — **tâche 5**.
- [ ] Envoyer une notification de test depuis la Play Console et la voir dans les journaux du
      serveur — **tâche 5**.

## Étape 7 — Essais en test interne

- [ ] Achat d'un thème avec un testeur de licence : vérifié par le serveur, visible dans « Mes
      achats », thème appliqué au clavier — **tâche 14**.
- [ ] Abonnement Keyzavia Plus : souscription, restauration sur un autre téléphone, résiliation
      dans Google Play — **tâche 14**.
- [ ] « Supprimer les publicités » : plus aucune publicité ensuite.
- [ ] Publicités réelles sur un appareil de test déclaré dans AdMob ; formulaire de consentement
      affiché en Europe ; vidéo récompensée vérifiée par le serveur — **tâche 6**.
- [ ] Compte : code reçu par e-mail, connexion, puis suppression depuis l'app **et** depuis la
      page web — **tâches 10 et 15**.
- [ ] Clavier activé sur un vrai téléphone, sans réseau (mode avion) — **tâche 12**.

## Étape 8 — Test fermé

- [ ] Tests › Test fermé : créer la piste, choisir les pays, la liste des testeurs et une adresse
      pour leurs retours.
- [ ] Envoyer la version (même `.aab` ou nouveau numéro de version) : elle passe l'examen de
      Google.
- [ ] Compte personnel récent : **au moins 12 testeurs inscrits sans interruption pendant
      14 jours** avant de demander la production — **tâche 4**. Un testeur qui se désinscrit
      puis revient recommence ses 14 jours.
- [ ] Corriger les retours ; chaque correction = un nouveau numéro de version (étape 5).
- [ ] Tableau de bord › Demander l'accès à la production : répondre aux questions sur le test.

## Étape 9 — Production

- [ ] Choisir les pays et régions de diffusion.
- [ ] Production › Créer une version (ou promouvoir celle du test fermé), notes de version FR,
      EN, IT.
- [ ] Choisir un déploiement progressif (par exemple 20 % des utilisateurs au début), conseillé
      pour une première version.
- [ ] Aperçu de la publication › Envoyer les modifications pour examen.

## Étape 10 — Après la publication

- [ ] Dans AdMob, relier l'app à sa fiche Google Play — tâche 6.
- [ ] Publier le fichier `app-ads.txt` donné par AdMob sur le site déclaré dans la fiche (voir
      l'aide AdMob pour le cas d'un sous-domaine comme `keyzavia.kelenix.com`).
- [ ] Suivre Android vitals (plantages, blocages), les avis et les notifications Google Play
      reçues par le serveur.
- [ ] Refaire le questionnaire IARC et le formulaire « Sécurité des données » à chaque
      changement de contenu ou de données collectées.
