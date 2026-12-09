# Changelog

Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) · versionnage [SemVer](https://semver.org/lang/fr/).

## [Non publié]

### Ajouté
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
