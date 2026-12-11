# Changelog

Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) · versionnage [SemVer](https://semver.org/lang/fr/).

## [Non publié]

### Ajouté
- Compte des examinateurs de Google Play (ADR-062) : une adresse et un code fixe, réglés sur le
  serveur seulement, ouvrent un compte qui a Keyzavia Plus et tous les produits en achats de
  test ; fonction `review-access`, script `set-review-access.sh`.
- Back-office et pages publiques en ligne sur le serveur : `https://keyzavia-admin.kelenix.com`
  et `https://keyzavia.kelenix.com` (confidentialité, suppression de compte), en HTTPS ; scripts
  `create-admin.sh` (rôle `admin` ou `super_admin`) et `reset-mfa.sh` pour les administrateurs
  de production ; script de sauvegarde de nuit versionné.
- Catalogue de lancement sur le serveur : le catalogue généré n'est plus marqué « démo ».
- Dossier de publication Google Play (`docs/store/`) : fiche en français, anglais et italien,
  sécurité des données, classification, checklist ; image de présentation 1024×500 et quatre
  captures en français.
- Documentation du §29 : architecture et diagrammes (`docs/architecture.md`), guides
  d'émulateur, de téléphone, d'administration, d'AdMob, de Google Play Billing et de déploiement
  (`docs/guides/`) ; marche à suivre pour signer et compiler le `.aab` (tâche 8).
- Plan de tests du §25 (`docs/qa/test-plan.md`) et mesures de performance reproductibles
  (`npm run perf`, `docs/performance.md`) sur un profil d'entrée de gamme (2 cœurs, 2 Go).
- Parcours de bout en bout de la vraie application (`mobile/integration_test/`) : thème gratuit
  trouvé dans Explorer puis appliqué, thème acheté puis appliqué, fluidité du défilement.
- Tests du téléphone tenu à l'horizontale (accueil et 21 écrans) et test de vitesse du clavier
  (`KeyboardPerformanceTest`).
- Intégration continue : tests du clavier et parcours des comptes.
- Compte facultatif (Profil › Compte) : ajout d'un e-mail par code à 6 chiffres, sans mot de
  passe ; la session anonyme garde ses achats, droits et favoris. Connexion à un compte existant
  sur un autre téléphone, favoris réunis et réglages du clavier repris ; déconnexion.
- Synchronisation des thèmes favoris, des réglages du clavier, de la tranche d'âge et du
  consentement aux statistiques, y compris après une coupure réseau.
- Suppression du compte ou des données depuis l'application et depuis la page web
  `delete-account.html` (code par e-mail), purge des utilisateurs anonymes inactifs depuis
  13 mois.
- Statistiques : compteurs d'activité de chaque installation et événements consentis (thème
  consulté, appliqué, écran Plus, achat commencé), réservés aux adultes qui ont dit oui ; tableau
  de bord enrichi (activation, rétention J1/J7/J30, thèmes consultés et appliqués, désabonnement).
- Nouveautés : boîte de réception avec pastille sur la cloche de l'Accueil, alertes Android
  facultatives vérifiées toutes les 12 heures, page Notifications du back-office pour les rédiger
  et les programmer.
- Pages publiques en trois langues (service `web`) : politique de confidentialité, suppression de
  compte, modèle des e-mails de code ; lien vers la politique dans Profil › Confidentialité.
- Revue de sécurité des exigences §25 (`docs/security-review.md`).
- Keyzavia Plus, abonnement mensuel à 2,99 USD : écran dédié (avantages, prix, souscription, état
  de l'abonnement, « Gérer mon abonnement » dans Google Play, restauration), accessible depuis
  l'Accueil, le Profil, Mes achats, chaque contenu premium verrouillé et les limites du Studio.
  Plus inclut les thèmes premium, toutes les polices, les packs de stickers premium, les sons
  avancés, le Studio sans limite et supprime les publicités.
- Cycle de vie complet de l'abonnement, toujours vérifié auprès de Google Play : renouvellement,
  résiliation (actif jusqu'à la fin du mois payé), réactivation, paiement en attente ou refusé,
  période de grâce, suspension, rétablissement, expiration, remboursement et révocation ; le
  serveur reçoit les notifications en temps réel de Google Play. Les achats à l'unité restent
  indépendants de l'abonnement, sauf s'ils sont remboursés ou révoqués.
- À la fin de Plus, le clavier reprend le dernier thème gratuit et la police ou le son premium
  choisi est retiré, avec un message ; les thèmes déjà créés dans le Studio sont gardés. Le
  clavier ne propose un pack de stickers premium qu'avec le droit correspondant.
- En développement, un panneau de l'écran Plus simule chaque événement de Google Play (aucun
  paiement réel).
- Achats : thèmes premium, packs de thèmes ou de stickers et suppression des publicités, achetés
  avec Google Play et vérifiés par le serveur avant d'accorder le droit. En développement, les
  achats sont simulés (« Achat simulé : aucun paiement réel »). Écran Profil › Mes achats :
  achats, thèmes débloqués par une vidéo, restauration des achats.
- Un thème acheté reste utilisable hors ligne : le clavier vérifie lui-même, sans réseau, les
  droits signés par le serveur, et reprend le dernier thème gratuit si le droit manque.
- Vidéo récompensée : certains thèmes premium se débloquent 24 h après une vidéo regardée
  volontairement (3 par jour au plus), récompense vérifiée par le serveur ; à l'échéance, retour
  au dernier thème gratuit avec un message.
- Publicités : consentement demandé avant toute publicité (« Choix publicitaires » dans
  Confidentialité), bannière dans Explorer, publicité native dans la galerie de stickers,
  interstitiel espacé en quittant un thème ; jamais dans le clavier ni pendant un achat ou un
  téléchargement, aucune après l'achat de leur suppression ; publicités non personnalisées pour
  les mineurs.
- Back-office web (http://localhost:3001) : connexion avec code d'authentification à 6 chiffres
  obligatoire, blocage après 5 erreurs, récupération du mot de passe ; tableau de bord ; thèmes
  avec aperçu en direct, brouillon, publication immédiate ou programmée, archivage et
  statistiques ; catégories, polices, packs de stickers ; achats et abonnements en lecture seule ;
  configuration de l'application et journal d'audit. Un thème publié arrive dans l'application
  sans nouvelle version.
- Keyzavia Studio (onglet Créer) : thème personnel à partir d'une photo, d'une couleur ou d'un
  dégradé ; recadrage, luminosité, couleurs, forme et transparence des touches, bordure, ombre,
  effet à l'appui, police, son et vibration. Le vrai clavier montre chaque réglage en direct et
  s'essaie dans l'éditeur. Enregistrer, appliquer, modifier ou supprimer ; « Mes créations » dans
  Mes thèmes. Version gratuite : 3 thèmes, dégradés de 2 couleurs, 3 formes, effets simples.
- Les photos du Studio sont choisies sans autorisation d'accès à la galerie et ne quittent jamais
  le téléphone ; l'application n'est plus sauvegardée sur Google Drive.
- Emojis : écran Emojis (catégories, recherche en français, anglais et italien, tons de peau,
  favoris) et panneau emoji du clavier (Favoris, Récents, 9 catégories, tons de peau par appui
  long, recherche). Seuls les emojis que le téléphone sait dessiner sont proposés.
- Stickers : packs gratuits à télécharger (premium avec Keyzavia Plus), favoris ; dans le clavier,
  Favoris, Récents et un onglet par pack. Le sticker arrive en image dans les applications qui
  l'acceptent (Google Messages…), sinon par l'écran de partage.
- Polices : police des touches du clavier au choix, et texte stylisé « Aa » (Gras, Italique,
  Calligraphie, Bulles, Machine à écrire, Contour) avec ses limites expliquées. Sons de touches à
  écouter et à choisir. Une police ou un son choisi passe avant celui du thème.
- Les emojis et stickers récents restent sur le téléphone et s'effacent avec les mots appris.
- Le clavier affiche ses textes dans la langue choisie pour l'application quand elle diffère de
  celle du téléphone. Les aperçus des thèmes montrent la vraie barre d'outils et le clavier
  AZERTY.
- Catalogue de thèmes : Accueil (bannières, catégories populaires, tendances, nouveautés,
  collections), Explorer avec recherche par nom ou mot-clé, filtres (catégorie, gratuit, premium)
  et tris (populaires, nouveautés, tendances), fiche de chaque thème avec aperçu et essai du clavier.
- Téléchargement d'un thème avec son son et sa police : reprise après coupure, contrôle
  d'intégrité, vérification de l'espace libre ; application immédiate au clavier.
- Mes thèmes : thèmes téléchargés (suppression, espace utilisé), thèmes inclus et favoris.
- Hors ligne : le dernier catalogue, les miniatures déjà vues, les favoris et les thèmes
  téléchargés restent disponibles.
- Accueil en 7 étapes, sans compte : confidentialité (tranche d'âge, statistiques facultatives),
  activation et choix du clavier détectés automatiquement, choix d'un premier thème parmi 6 thèmes
  inclus (fonctionne hors ligne), essai du clavier. Rappel sur l'Accueil si l'activation est remise
  à plus tard.
- Profil : réglages du clavier (langues, taille, suggestions, correction, son, vibration, mots
  appris et leur effacement), Confidentialité, Aide (questions fréquentes), À propos (version et
  licences, dont celles des polices et des dictionnaires). Mes thèmes : appliquer un thème inclus.
- La roue dentée du clavier ouvre directement Profil › Clavier.
- Clavier système Android Keyzavia : dispositions anglaise, française (AZERTY) et italienne,
  symboles, pavés chiffres et téléphone ; adaptation au champ (e-mail, web, mot de passe) ;
  suggestions, correction automatique annulable et apprentissage, entièrement sur l'appareil ;
  accents par appui long ; thèmes du catalogue (couleur, dégradé, image, formes, effets, sons,
  vibrations) ; barre Thèmes, Langue, Réglages ; compatible TalkBack.
- Serveur Supabase auto-hébergé dans Docker : modèle de données avec sécurité ligne par ligne sur
  toutes les tables, stockage des fichiers (aperçus publics, contenus payants protégés), tâches
  planifiées, données de démo désactivables, commandes `npm run` (démarrage, tests de la base,
  sauvegarde et restauration).
- Brand kit Keyzavia : logo (horizontal, vertical, monochrome, fond clair, fond sombre), icône
  adaptative Android avec icône thématique, splash natif clair/sombre.
- Application Flutter : variantes `dev` et `prod`, interface FR/EN/IT, thèmes clair et sombre aux
  couleurs de la marque, navigation à 5 onglets.
- Intégration continue GitHub Actions (format, analyse, tests, build).

### Corrigé
- CI : les images Supabase sont téléchargées une à une, avec 5 essais espacés, avant le démarrage
  de la pile. Le registre d'Amazon refusait parfois les deux jobs Docker lancés en même temps
  (« Rate exceeded »).
- Connexion au back-office en ligne : la passerelle du serveur répond aux requêtes préalables
  des navigateurs (CORS), comme Kong en local. Le bouton de la page de suppression de compte en
  dépendait aussi.
- La permission de service au premier plan, apportée par une bibliothèque et jamais utilisée,
  n'est plus demandée.
- Politique de confidentialité alignée sur le comportement réel : accord pour la publicité
  personnalisée selon la région, données AdMob, journaux du serveur, durée de l'activité d'un
  compte, hébergement en France ; la page de suppression précise ce que deviennent les achats.
- Suggestions du clavier 3 à 4 fois plus rapides (mêmes résultats) : un appui de touche reste
  sous 16 ms, et le dictionnaire se charge 5 fois plus vite.
- Un serveur qui ne répond plus ne bloque plus l'application : au bout de 30 s, elle se comporte
  comme hors connexion, et un téléchargement coupé reprend à la tentative suivante.
- L'écran Créer vide débordait quand le téléphone est tenu à l'horizontale.
- Téléphone tenu à l'horizontale : les cinq sections passent sur le côté de l'écran, ce qui
  double la place laissée au contenu (la barre du bas et la bannière en prenaient les deux tiers).
- Une session ouverte sur un autre serveur (version locale puis hébergée, ou l'inverse) n'est
  plus réutilisée : chaque serveur garde la sienne, l'application ne se retrouve plus refusée
  partout.
