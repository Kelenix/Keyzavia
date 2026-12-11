# État du projet — PROJECT_STATE

> Mis à jour par Claude à la fin de chaque phase / incrément. Permet de **reprendre** le
> travail à tout moment, même dans une nouvelle session. Toujours lire ce fichier avant d'agir.

## Snapshot

- **Où on en est** : **développement terminé (13 étapes sur 13)**, fusionné dans `main`. On
  est dans la **publication sur Google Play** : serveur, back-office et pages publiques en
  ligne ; Resend, AdMob et Play Console restent à faire.
- **Avancement global** : développement 13/13 (100 %). Publication : étape 0 (préparatifs) de
  `docs/store/checklist.md`, qui va jusqu'à l'étape 10 ; 5 points faits sur 11 dans cette étape.
- **Phase courante** : 6 — Publication (`docs/store/checklist.md`)
- **Dernière mise à jour** : 2026-12-10
- **Santé** : 🟢 tous les tests verts ; back-office en ligne, connexion de l'utilisateur
  réussie. À confirmer sur un vrai téléphone : démarrage de l'app et rendu graphique
  (`docs/performance.md`, tâche manuelle 12).
- **Qui fait quoi** : Claude fait tout ce qui se fait en ligne (Resend, AdMob, Google Cloud,
  Play Console), dans le Chrome de l'utilisateur. L'utilisateur se connecte, paie, accepte les
  déclarations, colle les clés secrètes sur le serveur, crée la clé de signature et compile le
  `.aab` sur sa machine personnelle. Détail et ordre : `docs/manual-tasks.md`, en tête.
- **Prochaine action** (AdMob et Resend faits le 2026-12-11) :
  - fait le 2026-12-11 dans la Play Console (compte Kelenix Tech, personnel) : application
    `com.keyzavia.app` créée, politique de confidentialité, catégorie Personnalisation, fiche en
    brouillon en fr-FR, en-US et it-IT, icône, image de présentation et 4 captures ;
  - fait aussi le 2026-12-11, formulaires « Contenu de l'application » : annonces, identifiant
    publicitaire, application gouvernementale, finance, santé, sécurité des données (11 types) ;
  - fait le 2026-12-11, dans le code et sur le serveur (ADR-062, commit 64abb0a, fusionné dans `main` et poussé) : compte
    des examinateurs de Google Play. Google refuse « Accès à l'application » sans identifiants
    qui ouvrent tout le contenu payant. Tests verts : app (118), fonctions (12), base (9
    fichiers), bout en bout du compte (9) ;
  - serveur mis à jour le 2026-12-11 depuis cette branche, après sauvegarde : migration
    `review_access` appliquée, API en bonne santé, accès examinateur éteint tant que la tâche 16
    n'est pas faite ;
  - fait le 2026-12-11 : tâche 16 (code créé par l'utilisateur), « Accès à l'application » et
    « Public cible » (13-15, 16-17, 18+) enregistrés dans la Play Console ;
  - fait le 2026-12-11 (suite) : adresse de contact `lionelkelenix@gmail.com` en ligne dans la
    politique et sur la fiche (avec le site web) ; six nouvelles captures dans la fiche, étiquetées
    « modifiées avec l'IA » ;
  - fait le 2026-12-11 (fin) : classification du contenu enregistrée (classe la plus basse partout,
    14 ans au Brésil, mention « Achats intégrés ») ; « Sécurité des données » enregistrée (elle était
    restée en brouillon). Le statut de commerçant a été déclaré par l'utilisateur ;
  - utilisateur : statut de commerçant déclaré ; `.aab` compilé et envoyé (tâche 8 faite) ; l'app et le
    clavier sont utilisés sur son téléphone (tâche 12 faite) ;
  - tags enregistrés le 2026-12-11 : Tastiera, Tema, Emoji, Emoticon, Personalizzazione ;
  - `.aab` envoyé par l'utilisateur le 2026-12-11 ; produits créés et actifs le même jour
    (tâche 14) : 15 produits à paiement unique (option d'achat `buy`) et l'abonnement `kz_plus`
    (offre `monthly`, 2,99 USD, 7 jours de grâce, suspension de compte automatique) ;
  - tâche 5 faite le 2026-12-11 : projet Google Cloud `keyzavia`, compte de service invité dans
    la Play Console, clé sur le serveur, notifications en temps réel vérifiées par un test ;
  - testeur de licence ajouté le 2026-12-11 (`djouakalionel4@gmail.com`) ;
  - ensuite : essais d'achat en test interne, puis test fermé et production.
  - À savoir : compte personnel, donc test fermé obligatoire avant la production.
- Démarrer le serveur local avec `npm run up` ; l'émulateur avec `-gpu swiftshader_indirect`
  (le mode `auto` donne des écrans blancs).

## Avancement par phase

Le projet avance par **étapes** (incréments, tableau suivant) : chaque étape repasse par la
définition, la conception, le code, les tests et la documentation de ce qu'elle apporte. Ce
tableau dit donc où en est chaque phase **sur l'ensemble du projet**.

| Phase | État | Où on en est |
|-------|------|--------------|
| 0 — Cadrage & intake        | ✅ fait | Plan validé le 2026-12-09 (AUTONOME) |
| 1 — Définition produit      | ✅ fait | Besoins reformulés au début de chaque étape ; 13 étapes faites |
| 2 — Planification           | ✅ fait | 13 étapes planifiées (`docs/plan-de-realisation.md`), ordre tenu |
| 3 — Architecture & design   | ✅ fait | Architecture et diagrammes (`docs/architecture.md`) ; 61 décisions (ADR) |
| 4 — Implémentation          | ✅ fait | 13 étapes livrées |
| 5 — Qualité & performance   | ✅ fait | Plan de tests §25 (`docs/qa/test-plan.md`), revue de sécurité, mesures reproductibles (`npm run perf`, `docs/performance.md`) ; reste la confirmation sur un vrai téléphone |
| 6 — Publication (stores)    | 🔄 en cours | Serveur, back-office (compte créé) et pages publiques en ligne ; textes et visuels prêts (`docs/store/`). Reste : Resend, adresse de contact, AdMob, Play Console, `.aab` signé, tests |
| 7 — Documentation           | ✅ fait | Architecture, 6 guides, dossier Google Play, tâches manuelles |
| 8 — Maintenance             | ⬜ à faire | Après la publication |

> États : ⬜ à faire · 🔄 en cours · ✅ fait · ⏸️ en attente (raison)

## Backlog incréments (incrément vertical = livrable)

| ID | Incrément | Exigence liée (INTAKE) | Taille | État |
|----|-----------|------------------------|--------|------|
| Inc-0 | Cadrage et plan | §31 | S | ✅ |
| Inc-1 | Fondations et brand kit | §2, §21, §28 ph. 1-2 | M | ✅ |
| Inc-2 | Docker, modèle de données, données de démo | §16, §20, §22 | L | ✅ |
| Inc-3 | Clavier système Android | §6, §18, §19 | XL | ✅ |
| Inc-4 | Onboarding et navigation | §7, §11 | L | ✅ |
| Inc-5 | Catalogue et thèmes | §8, §11, §18 | L | ✅ |
| Inc-6 | Emojis, stickers, polices, sons | §10 | L | ✅ |
| Inc-7 | Keyzavia Studio | §9 | L | ✅ |
| Inc-8 | Back-office | §15 | L | ✅ |
| Inc-9 | Publicités et achats | §12.2, §13, §14 | XL | ✅ |
| Inc-10 | Abonnement Keyzavia Plus | §12.3 | L | ✅ |
| Inc-11 | Sécurité, statistiques, compte, notifications | §5, §19, §23 | L | ✅ |
| Inc-12 | Tests et optimisation | §24, §25 | L | ✅ |
| Inc-13 | Préparation Google Play | §19, §29 | M | ✅ |

## Décisions ouvertes / questions à l'utilisateur

- [x] Validation du plan et des hypothèses H1-H19
- [x] Q1 — Identifiant d'application : `com.keyzavia.app` (ADR-013)
- [x] Q2 — Visuels générés par code (ADR-014)
- [x] Q3 — Public 13+ avec tranche d'âge à l'onboarding (ADR-015)
- [x] Q4 — Hébergement de production : serveur KVM 2, sous-domaines de kelenix.com (ADR-060, ADR-061)
- [x] Q5 — Kelenix, e-mail provisoire, sous-domaine `keyzavia.kelenix.com` (ADR-051)
- [x] Adresse de contact définitive : `lionelkelenix@gmail.com` (tâche 11, 2026-12-11)
- [ ] Compte Google Play personnel ou d'organisation (tâche 4) : un compte personnel impose le
      test fermé de 14 jours avec 12 testeurs

## Blocages

- Publication : bloquée tant que le compte Google Play (tâche 4) et l'adresse de contact
  (tâche 11) ne sont pas décidés. Les e-mails partent depuis le 2026-12-11 (tâche 10).
- Développement : aucun. (Docker Desktop réinstallé le 2026-12-09 : 8,4 Go de mémoire pour la VM, conteneurs
  Kelenix supprimés à la demande de l'utilisateur, ses 3 volumes de données gardés.)
- Outils présents : Flutter 3.41.7, Docker 29.10.1, Java 17, Node 24, Supabase CLI 2.121,
  SDK Android (API 31 à 36.1) avec émulateur. `adb` n'est pas dans le PATH (non bloquant).

## Tâches manuelles utilisateur en attente

- voir `docs/manual-tasks.md`

## Journal de session (résumé court, le plus récent en haut)

- 2026-12-11 — Publication, dans le Chrome de l'utilisateur avec `lionelkelenix@gmail.com` (seul compte à utiliser, consigne de l'utilisateur). AdMob : application Keyzavia et 4 blocs créés (bannière, natif, interstitiel, récompensé), adresse SSV `ad-reward` validée par AdMob, message de consentement européen publié ; identifiants dans `docs/manual-tasks.md`, tâche 6. Resend : domaine `kelenix.com` déjà vérifié, clé `keyzavia-kvm2` créée et collée par l'utilisateur avec le nouveau script `infrastructure/vps/set-smtp-key.sh`, code de connexion livré à l'adresse d'essai de Resend. Bloqué : Play Console (ce compte Google n'a pas de compte développeur, les autres apps sont sous un autre compte : décision de l'utilisateur).

- 2026-12-10 — CI : le job Back-office échouait sur « Rate exceeded » (limite du registre public d'Amazon, qui sert les images Supabase, partagée par les machines de GitHub). Les deux jobs Docker téléchargent maintenant les images une à une avec 5 essais (`infrastructure/scripts/ci-pull-images.sh`). Essayé en local ; à confirmer sur GitHub au prochain envoi.

- 2026-12-10 — Back-office : la connexion échouait (« Failed to fetch »). La passerelle Caddy du
  serveur ne répondait pas aux requêtes préalables CORS des navigateurs, contrairement à Kong en
  local. Corrigé (`fix(vps)`, fusionné dans `main`) ; l'ancienne configuration est gardée
  sur le serveur dans `Caddyfile.avant-cors`. L'utilisateur s'est connecté au back-office. Son
  mot de passe était visible sur une capture : à changer (tâche 13). Nouvelle répartition :
  Claude fait tout ce qui se fait en ligne, l'utilisateur ce qui demande ses identifiants, ses
  paiements, sa signature ou son téléphone. `docs/manual-tasks.md` et
  `docs/store/checklist.md` le disent tâche par tâche.

- 2026-12-10 — Inc-13 livré sur `feat/inc-13-release` puis fusionné dans `main`. Back-office `https://keyzavia-admin.kelenix.com` et pages publiques `https://keyzavia.kelenix.com` en ligne sur le KVM 2 (conteneurs `admin` et `web`, nginx, certificats Let's Encrypt) ; DNS ajouté chez Squarespace. Catalogue généré gardé comme catalogue de lancement, plus marqué « démo » (ADR-061). Scripts `create-admin.sh` (rôle au choix) et `reset-mfa.sh`, essayés avec des comptes jetables ; sauvegarde de nuit versionnée. Dossier Google Play (`docs/store/`) : fiche fr/en/it, sécurité des données, classification, checklist, icône, image 1024×500, 4 captures. Politique de confidentialité alignée sur le code (publicité selon la région, AdMob, journaux de 14 jours, serveur à Paris). Permission `FOREGROUND_SERVICE` retirée. Architecture et diagrammes, 6 guides, marche à suivre de la signature ; la commande du `.aab` vérifiée ici (signé avec la clé de test, à refaire sur la machine de l'utilisateur).
- 2026-12-10 — Inc-12 livré sur `feat/inc-12-quality` puis fusionné dans `main`. Suggestions du clavier 3 à 4 fois plus rapides à résultats identiques (6 000 fautes comparées) : appui à 9,7 ms au 95e centile sur un profil d'entrée de gamme (émulateur `Keyzavia_Entree`, 2 cœurs, 2 Go). Délai maximal de 30 s sur tous les appels réseau de l'app (ADR-059). Parcours de bout en bout de la vraie app (`integration_test`), test paysage des 21 écrans, test de vitesse du clavier, `npm run perf` (ADR-057). Vérifié sur l'émulateur : mode avion, téléchargement coupé, redémarrage, mise à jour, rotation ; corrigés : écran Créer vide qui débordait, navigation sur le côté à l'horizontale ; constat : « Forcer l'arrêt » fait rebasculer Android sur Gboard (règle du système, rappel sur l'Accueil). Démarrage de l'app 2,4 s contre 2,0 s pour une app Flutter vide sur le même émulateur. CI : tests du clavier et des comptes. Tests : 115 app, 87 clavier, 147 base, 12 fonctions, 10 abonnements, 8 comptes, back-office 19 + 7.

- 2026-12-10 — Inc-11 livré sur `feat/inc-11-account` puis fusionné dans `main`. Compte facultatif par code e-mail (lien de la session anonyme, reconnexion avec fusion des favoris, déconnexion), synchronisation des favoris, réglages du clavier, âge et consentement ; suppression depuis l'app et depuis la page web (fonction `account-delete`), purge des anonymes inactifs. Statistiques : `record_activity` et `record_events` (liste blanche, consentement, âge, quotas), tableau de bord enrichi. Notifications : boîte de réception et pastille, alertes Android (WorkManager, `POST_NOTIFICATIONS`), page Notifications du back-office. Service `web` (http://localhost:3002) : politique de confidentialité FR/EN/IT, suppression de compte, modèle d'e-mail. ADR-051 à ADR-056, revue de sécurité §25. Rejoué sur l'émulateur, avec 2 corrections : le client d'authentification passe en flux implicite (PKCE bloquait la demande de code) ; l'app redéclare son installation quand l'utilisateur change. Vérifié : 110 tests Flutter, 87 tests du clavier, 147 pgTAP, 12 fonctions, 10 abonnements et 8 comptes de bout en bout, back-office 19 + 7 navigateur. Tâches manuelles 10, 11 et 15 (pages publiques) à faire avant la publication.

- 2026-12-10 — Inc-10 livré sur `feat/inc-10-plus` puis fusionné dans `main` : abonnement mensuel Keyzavia Plus (`kz_plus`, 2,99 USD). Serveur : `purchase-verify` vérifie et acquitte l'abonnement auprès de Google Play (API subscriptionsv2 ; paiement en attente gardé sans droit, abonnement terminé refusé) ; nouvelle fonction `play-notifications` pour les notifications en temps réel (RTDN via Pub/Sub, protégées par un secret), qui relit toujours l'état chez Google Play et traite aussi remboursements et révocations ; droit `plus` tenu à jour à chaque événement, jeton de droits valable hors ligne jusqu'au prochain renouvellement d'un abonnement actif ; migration `subscriptions`. Application : écran Keyzavia Plus (avantages, prix, souscription, état, « Gérer mon abonnement » dans Google Play, restauration), atteint depuis l'Accueil, le Profil, Mes achats, les contenus premium verrouillés et les limites du Studio ; Plus lève les limites du Studio ; à la fin de Plus, retour au dernier thème gratuit et retrait de la police ou du son premium, avec un message. Clavier : pack de stickers premium proposé seulement avec le droit. Développement : `mock-play` simule tout le cycle de vie, panneau de simulation sur l'écran Plus. Décisions ADR-048 à ADR-050. Vérifié : `flutter analyze` sans remarque, 93 tests Flutter (5 nouveaux), 87 tests du clavier (1 nouveau), 117 tests pgTAP (20 nouveaux), 12 tests des fonctions (4 nouveaux), 10 scénarios de bout en bout contre la pile locale (`npm run test:subscriptions`, ajouté à la CI : achat, renouvellement, résiliation puis réactivation, expiration, paiement en attente payé ou abandonné, paiement refusé puis grâce, suspension et rétablissement, remboursement, révocation, achat à l'unité remboursé, restauration sur un autre téléphone, notifications fausses ou répétées ignorées). Sur l'émulateur : souscription simulée → Plus actif, renouvelé le 9 janvier 2027 → thème premium Halloween Party téléchargé sans achat et affiché par le vrai clavier → paiement refusé (grâce jusqu'au 13 décembre) → rétabli → résilié (actif jusqu'au 9 janvier) → expiré : message « Halloween Party n'est plus inclus », clavier revenu à Fluid Waves, offre de nouveau proposée. Défauts trouvés et corrigés : deux vérifications de fin de droit concurrentes (le message de la police remplaçait celui du thème), « Gérer mon abonnement » proposé après la fin de l'abonnement, libellé « Accepted » coupé en deux dans le panneau de simulation. Reste : abonnement réel et vraies notifications avec la Play Console (tâches manuelles 5 et 14) ; sur l'émulateur, paiement en attente, suspension, remboursement et révocation n'ont été rejoués que par les tests de bout en bout.

- 2026-12-10 — Inc-9 livré sur `feat/inc-9-billing` puis fusionné dans `main` : achats Google Play (thèmes, packs, polices, suppression des publicités) vérifiés et acquittés par le serveur (`purchase-verify`), restauration, écran Profil › Mes achats ; droits signés ES256 (`entitlements`) remis au clavier, qui vérifie lui-même signature et échéances hors ligne et revient au dernier thème gratuit (`license.json`, `fallback/`) ; vidéo récompensée vérifiée par SSV (`ad-reward`, 24 h, 3 par 24 h glissantes) avec retour au thème gratuit et message à l'échéance ; publicités Google (consentement UMP, bannière Explorer, native dans les stickers, interstitiel espacé de 4 min, publicités non personnalisées pour les mineurs, aucune après suppression ni pour Plus, jamais dans le clavier) ; simulations `mock-play` et `mock-admob` limitées au développement. Migration `billing`. Décisions ADR-043, ADR-044, ADR-046 et ADR-047. Vérifié : `flutter analyze` sans remarque, 88 tests Flutter (11 nouveaux), 86 tests du clavier (6 nouveaux, `PrivacyTest` compris), 97 tests pgTAP (17 nouveaux), 8 tests des fonctions (nouveaux, ajoutés à la CI) ; sur l'émulateur : critère d'acceptation atteint (Imperial Gold acheté en simulation → droit attribué → téléchargé, appliqué et affiché par le clavier en mode avion ; sans le jeton, le clavier reprend le thème gratuit ; après « Supprimer les publicités », plus de bannière et le SDK publicitaire n'est plus appelé) ; vidéo de test regardée → Black Marble débloqué jusqu'au lendemain via la vraie vérification SSV ; formulaire de consentement affiché et refus respecté. Défauts trouvés et corrigés : achat vérifié deux fois au démarrage, Mes achats pas rafraîchi après un achat, deux retours au thème gratuit simultanés, session d'un autre serveur réutilisée (l'app était refusée partout après être passée de la version hébergée à la version locale : une session par serveur désormais, l'ancienne session hébergée de l'émulateur n'est pas reprise). Reste : interstitiel non observé sur l'émulateur (règle d'intervalle couverte par les tests) ; achats et publicités réels avec les comptes Play et AdMob (tâches manuelles 5, 6 et 14) ; abonnement Plus et remboursements (RTDN) en Inc-10.

- 2026-12-10 — Inc-8 livré sur `feat/inc-8-admin` puis fusionné dans `main` : back-office React (Vite, Mantine, TanStack Query) servi par nginx sans droits root dans Docker (http://localhost:3001, CSP stricte). Connexion e-mail + mot de passe puis code TOTP obligatoire, blocage par compte après 5 échecs en 15 minutes (crochets GoTrue), déconnexion après 30 minutes d'inactivité, récupération du mot de passe ; tableau de bord (10 indicateurs, 7/30/90/365 jours, graphiques) ; thèmes (éditeur avec aperçu du vrai rendu et de sa police, images faites dans le navigateur, versions, brouillon, programmation, publication, archivage, produit Google Play, statistiques), catégories, polices (licence et droit d'intégration lus dans le fichier), packs de stickers, achats et abonnements en lecture seule, configuration (`app_settings`, collections) et journal d'audit. Migration `back_office` : règles de publication dans la base, identifiant figé après publication, fonctions `admin_dashboard` et `admin_theme_stats`. Décisions ADR-040 à ADR-042. Vérifié : 80 tests pgTAP (18 nouveaux), 19 tests Vitest, 7 tests Playwright dans Edge (double authentification, compte non administrateur refusé, blocage, droits RLS, publication) ; critère d'acceptation atteint sur l'émulateur : thème créé et publié dans le back-office, trouvé par la recherche de l'application, téléchargé et appliqué au clavier sans nouvelle version ; images de démo inchangées après l'ajout des polices au moteur de rendu partagé. Défauts trouvés et corrigés : message « Ce compte n'a pas accès au back-office » effacé aussitôt par l'événement de déconnexion ; l'éditeur aurait pu retirer un thème des packs qui le contiennent. Reste : premier administrateur et produits Play en production (tâches manuelles 13 et 14) ; achats réels en Inc-9.
- 2026-12-10 — Inc-7 livré sur `feat/inc-7-studio` puis fusionné dans `main` : Keyzavia Studio (onglet Créer) en 5 onglets (Fond, Couleurs, Touches, Police, Sons et vibrations) au-dessus de la vraie vue du clavier (`PlatformView`), qui montre chaque réglage et s'essaie ; photo choisie par le sélecteur d'Android sans permission, réduite, redressée, recadrée à la taille du clavier ; enregistrement dans `files/studio/<id>/` avec une image dessinée par le clavier ; application, modification, suppression ; « Mes créations » dans Mes thèmes ; limites gratuites lues dans `app_settings.free_limits` (badge Plus) ; `allowBackup="false"`. Décisions ADR-038 et ADR-039. Vérifié : `flutter analyze` sans remarque, 77 tests Flutter (17 nouveaux), 80 tests du clavier ; sur l'émulateur en français : critère d'acceptation atteint (thème créé depuis une photo, recadré, enregistré, appliqué et visible dans le champ d'essai ; aucun code réseau dans le Studio, photo seulement dans les fichiers privés). Défauts trouvés et corrigés : nouveau recadrage refusé par Android (cadre arrondi d'un pixel au-delà de la photo), nettoyage des brouillons interdit par Riverpod en quittant l'éditeur, accord du compteur en anglais ; ajout d'un avis quand une police ou un son choisi dans Polices ou Sons remplace celui du thème. Reste : essai du sélecteur de photos sur un vrai téléphone (tâche manuelle 12) ; Keyzavia Plus en Inc-10.
- 2026-12-09 — Inc-6 livré sur `feat/inc-6-emoji-stickers` puis fusionné dans `main` : fonction serveur unique `content-download` (thèmes, packs de stickers, polices, sons) ; écrans Emojis, Stickers, Polices et Sons ; données emoji Unicode 17 et CLDR 49 (`npm run emoji`) ; dans le clavier, panneaux emoji (Favoris, Récents, 9 catégories, tons de peau, recherche) et stickers (Favoris, Récents, un onglet par pack), texte stylisé « Aa », police des touches et son choisis au-dessus du thème ; barre d'outils à 6 boutons ; aperçus des thèmes régénérés (vraie barre, AZERTY). Décisions ADR-032 à ADR-037. Vérifié : `flutter analyze` sans remarque, 60 tests Flutter, 80 tests du clavier (`PrivacyTest` compris), 62 tests pgTAP ; sur l'émulateur en français : critère d'acceptation atteint dans Google Messages (emojis dans la zone de saisie, sticker joint en image, rien envoyé), partage proposé dans un champ qui refuse les images, états vides des stickers, aperçus dans l'app. Défauts trouvés et corrigés : textes du clavier pas dans la langue choisie pour l'application, onglets de stickers étirés sur toute la largeur, onglet « Récents » sélectionné alors qu'aucun pack n'est installé, page d'erreur en anglais pour un lien inconnu (ramène maintenant à l'Accueil), licences des polices du catalogue absentes de À propos. Reste : essai des stickers dans WhatsApp, Telegram et Instagram sur un vrai téléphone (tâche manuelle 12) ; contenus premium achetables en Inc-9/10.

- 2026-12-09 — Inc-5 livré sur `feat/inc-5-catalog` puis fusionné dans `main` : Accueil (bannières, catégories populaires, tendances, nouveautés, collections), Explorer (recherche par nom ou mot-clé sans tenir compte des accents, filtres catégorie et gratuit/premium, tris), fiche d'un thème (aperçu, essai du clavier, favori), téléchargement (fonction `theme-download`, URL signées, reprise, SHA-256, espace disque), application immédiate au clavier avec son son et sa police, Mes thèmes (sur mon téléphone, favoris, suppression, espace utilisé), catalogue et miniatures disponibles hors ligne, session anonyme gardée dans le Keystore. Décisions ADR-025 à ADR-031. Vérifié : `flutter analyze` sans remarque, 42 tests Flutter verts, 5 nouveaux tests pgTAP ; sur l'émulateur en français : thème téléchargé, appliqué et visible dans le clavier (police comprise), un seul téléchargement compté côté serveur, mode avion (bannière avec la date, miniatures, favoris, message « Pas de connexion », thème du clavier conservé), suppression. Six défauts trouvés et corrigés : interblocage du cache d'images, session anonyme enregistrée trop tard (deux identités créées), reprise de téléchargement cassée sous Windows, taille annoncée sans le son ni la police (49,6 Ko au lieu de 247,6 Ko), message générique au lieu de « Pas de connexion » hors ligne, son et police de l'ancien thème laissés en place au retour à « Automatique ». Reste : mots-clés des thèmes de démo en anglais seulement ; boutons d'achat en Inc-9/10 (ADR-029) ; favoris envoyés au serveur en Inc-11 (ADR-030).
- 2026-12-09 — Inc-2 vérifié sur Docker et Inc-2, Inc-3, Inc-4 fusionnés dans `main` (un commit par incrément). Depuis une base vierge : 9 migrations, 195 fichiers de démo envoyés (fichiers payants refusés sans droits, aperçus publics), 57 tests pgTAP verts ; sauvegarde puis restauration avec mêmes données, mêmes fichiers et 185 protections identiques. Trois défauts trouvés et corrigés : `is_i18n` laissait passer un nom traduit sans anglais (résultat NULL accepté par la contrainte) ; la restauration rendait aux rôles de l'API les droits retirés par les migrations (colonnes de `profiles`, `consents` en ajout seul) ; une requête de test invalide. Le script n'affiche plus le mot de passe local dans ses erreurs.
- 2026-12-09 — Inc-4 livré sur `feat/inc-4-onboarding` (partie d'Inc-3, fusion après Inc-2 et Inc-3) : onboarding en 7 étapes sans compte (confidentialité avec tranche d'âge et statistiques facultatives, activation et choix du clavier détectés seuls, premier thème parmi 6 thèmes inclus, essai), 5 onglets, Profil › Clavier (pont app ↔ clavier : `settings.json`, thème, effacement des mots appris), Confidentialité, Aide (FAQ), À propos (licences, dont l'avis des dictionnaires). Décisions ADR-023 (thèmes inclus, session anonyme en Inc-5) et ADR-024 (pas de statistiques pour les mineurs). Vérifié : `flutter analyze` sans remarque, 16 tests Flutter et 60 tests Kotlin verts ; parcours complet sur l'émulateur en français (activation, sélecteur, thème copié et affiché par le clavier, réglages appliqués au clavier, roue dentée du clavier → Profil › Clavier depuis une autre app, effacement des mots appris, licences). Trois défauts trouvés sur l'émulateur et corrigés : libellé « Mes thèmes » coupé dans la barre d'onglets, barre d'état grise sur l'onboarding, consigne de l'étape 3 (Android affiche deux messages). Reste : contact de l'écran Aide (Q5) ; essai de l'onboarding sur un vrai téléphone (tâche 12).
- 2026-12-09 — Inc-3 livré sur `feat/inc-3-keyboard` (partie d'Inc-2, fusion dans `main` après Inc-2) : clavier Kotlin dans son propre processus, dispositions EN/FR/IT, adaptation aux champs, suggestions et correction sur l'appareil (dictionnaires AOSP), apprentissage local, thèmes du catalogue, accessibilité, barre Thèmes/Langue/Réglages. Vérifié : 59 tests unitaires et 3 tests instrumentés verts sur l'émulateur (frappe réelle, champ mot de passe, ouverture aussi rapide que Gboard) ; mémoire 44-47 Mo en release (Gboard 173 Mo) ; version release essayée à la main. Reste : confirmer les 300 ms sur un vrai téléphone (tâche 12) ; boutons emojis, stickers, polices en Inc-6 (ADR-021).
- 2026-12-09 — Inc-2 en cours (commit WIP 38b4f64 sur `feat/inc-2-docker-data`) : 8 migrations avec RLS, générateur de démo (40 thèmes, 60 stickers, 7 sons, 5 polices), seeds (2 admins, 50 utilisateurs, 100 transactions), pile Docker, scripts `npm run …`, tests pgTAP écrits. Vérifié : migrations et seeds appliqués sans erreur sur la pile. Non vérifié : envoi des fichiers (interrompu par la saturation mémoire), tests pgTAP, sauvegarde/restauration. Produit `kz_fonts_premium` retiré (l'OFL interdit de vendre une police seule).
- 2026-12-09 — Inc-1 livré : dépôt Git, brand kit (logo 6 variantes, icône adaptative + thématique, splash natif), app Flutter (variantes dev/prod, FR/EN/IT, thème clair/sombre, 5 onglets), CI. Vérifié : analyze OK, 2 tests verts, APK dev lancé sur l'émulateur Keyzavia_Pixel.
- 2026-12-09 — Lecture de l'INTAKE et des références visuelles ; plan de réalisation, ADR-002 à
  ADR-012 (proposés), tâches manuelles et état initialisés.
