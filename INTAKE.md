# KEYZAVIA — Prompt complet de développement

## 1. Rôle et mission

Agis comme une équipe expérimentée composée d'un architecte logiciel, d'un développeur mobile senior, d'un designer UI/UX, d'un expert en sécurité et d'un spécialiste de la monétisation des applications mobiles.

Ta mission est de concevoir et développer **Keyzavia**, une application mobile de clavier personnalisé, proposant des thèmes, des emojis, des polices, des stickers et des options avancées de personnalisation.

L'application doit être moderne, rapide, sécurisée, évolutive et commercialisable sur Google Play.

Il ne s'agit pas de développer un simple simulateur de clavier, mais un véritable clavier système Android utilisable dans les autres applications du smartphone.

Utiliser Docker pour les services compatibles avec le développement local.

---

## 2. Identité de marque — Brand Kit

### Informations générales

| Élément | Définition |
|---|---|
| Nom | Keyzavia |
| Slogan international | Your keys. Your style. |
| Slogan français | Ton clavier. Ton style. |
| Slogan italien | La tua tastiera. Il tuo stile. |
| Offre premium | Keyzavia Plus |
| Créateur de thèmes | Keyzavia Studio |
| Positionnement | Personnalisation mobile moderne |
| Personnalité | Créative, dynamique, accessible et internationale |
| Valeurs | Créativité, diversité, liberté et confidentialité |

### Palette de couleurs

| Couleur | Code HEX | Utilisation |
|---|---|---|
| Electric Blue | #2563EB | Couleur principale |
| Fresh Mint | #00BFA6 | Couleur secondaire |
| Sunshine | #FFD166 | Contenus premium |
| Coral Pop | #FF6B6B | Accents créatifs |
| Ice White | #F5F9FF | Arrière-plan |
| Deep Ink | #14243B | Textes principaux |

### Typographie

- Plus Jakarta Sans : titres et identité visuelle.
- Inter : textes, descriptions, boutons et interfaces.

### Logo

Créer un logo minimaliste représentant un clavier stylisé accompagné d'une petite étoile symbolisant la créativité et la personnalisation.

Prévoir :

- Logo principal horizontal.
- Logo vertical.
- Icône d'application.
- Version monochrome.
- Version sur fond clair.
- Version sur fond sombre.
- Splash screen.

### Direction artistique

- Interface lumineuse et moderne.
- Dégradés subtils.
- Cartes visuelles élégantes.
- Coins arrondis.
- Animations fluides.
- Illustrations originales.
- Icônes cohérentes.
- Excellente lisibilité.
- Mode clair et mode sombre.

Éviter les interfaces génériques, les effets visuels excessifs et les écrans surchargés.

---

## 3. Architecture générale

Le produit doit être composé de trois parties principales.

| Composant | Utilisateurs | Responsabilité |
|---|---|---|
| Application mobile Android | Clients | Clavier, thèmes, personnalisation et achats |
| Backend centralisé | Services internes | Données, catalogue, achats et droits d'accès |
| Back-office web privé | Administrateurs | Gestion des contenus et configuration |

L'application mobile doit intégrer le véritable clavier système Android.

Le back-office web est exclusivement réservé à l'administration.

Ne pas développer d'application web destinée aux utilisateurs finaux.

Ne pas développer de site vitrine dans le MVP.

### Schéma fonctionnel

```text
APPLICATION MOBILE ANDROID
│
├── Clavier système
├── Boutique de thèmes
├── Créateur de thèmes
├── Emojis et stickers
├── Achats intégrés
└── Abonnement premium
           │
           ▼
    BACKEND CENTRALISÉ
           │
    ┌──────┴─────────┐
    │                │
Base de données   Stockage des
                  ressources
    │                │
    └──────┬─────────┘
           │
           ▼
    BACK-OFFICE WEB
    Administration privée
```

Les services centralisés et le back-office doivent fonctionner dans un environnement Docker local.

---

## 4. Objectifs du produit

Keyzavia doit permettre aux utilisateurs de :

- Remplacer leur clavier Android par un clavier personnalisé.
- Télécharger et appliquer des thèmes.
- Modifier l'apparence des touches.
- Utiliser des emojis et stickers.
- Personnaliser les polices compatibles.
- Créer des thèmes à partir de leurs photos.
- Acheter des contenus premium.
- Souscrire un abonnement.
- Utiliser le clavier sans connexion Internet.

L'application doit se différencier par ses collections culturelles africaines, ses designs internationaux et son respect de la confidentialité.

---

## 5. Profils utilisateurs

| Profil | Permissions |
|---|---|
| Utilisateur gratuit | Clavier, thèmes gratuits et fonctionnalités limitées |
| Acheteur | Accès permanent aux contenus achetés |
| Utilisateur premium | Accès aux contenus inclus dans son abonnement, sans publicité |
| Administrateur | Gestion du catalogue et configuration |
| Super administrateur | Gestion globale et permissions administratives |

La création d'un compte utilisateur ne doit pas être obligatoire.

Prévoir un compte facultatif pour la synchronisation des préférences et la restauration des données compatibles.

La restauration des achats doit également fonctionner via Google Play.

---

## 6. Clavier système Android

### 6.1. Fonctionnalités essentielles

Développer un véritable clavier système utilisable dans WhatsApp, Instagram, Telegram, Messenger, Gmail, SMS, les navigateurs et les autres applications compatibles.

Le clavier doit proposer :

- Lettres, chiffres et caractères spéciaux.
- Majuscules et minuscules.
- Ponctuation.
- Suppression simple et continue.
- Barre d'espace.
- Retour à la ligne.
- Appui prolongé sur les touches.
- Caractères accentués.
- Suggestions de mots locales.
- Correction automatique locale.
- Changement de langue.
- Emojis.
- Sons de frappe.
- Vibrations.
- Réglage de la hauteur.
- Adaptation aux différents types de champs.
- Fonctionnement en mode portrait et paysage.

### 6.2. Langues et dispositions

| Langue | Disposition | Disponibilité |
|---|---|---|
| Français | AZERTY | MVP |
| Anglais | QWERTY | MVP |
| Italien | QWERTY | MVP |
| Espagnol | QWERTY | Évolution |
| Allemand | QWERTZ | Évolution |
| Portugais | QWERTY | Évolution |
| Langues africaines | Adaptées à chaque langue | Évolution |

### 6.3. Barre d'outils du clavier

Prévoir une barre d'outils compacte permettant d'accéder aux fonctionnalités suivantes :

- Emojis.
- Stickers.
- Polices.
- Thèmes.
- Paramètres.
- Changement de langue.

Cette barre ne doit pas réduire excessivement l'espace disponible pour la saisie.

### 6.4. Personnalisation

| Paramètre | Fonctionnalité |
|---|---|
| Arrière-plan | Image, couleur ou dégradé |
| Touches | Forme, taille et couleur |
| Bordures | Couleur et épaisseur |
| Transparence | Ajustement de l'opacité |
| Caractères | Couleur, taille et police |
| Hauteur | Ajustement du clavier |
| Espacement | Distance entre les touches |
| Sons | Effets sonores de frappe |
| Vibrations | Activation et intensité compatible |
| Animations | Effets visuels légers |

Toutes les modifications doivent être visibles dans un aperçu interactif.

Aucune publicité ne doit être affichée directement dans le clavier système.

---

## 7. Onboarding et activation

Créer un parcours de première utilisation simple.

| Étape | Description |
|---|---|
| 1 | Présentation de Keyzavia |
| 2 | Explication de la confidentialité |
| 3 | Activation du clavier dans les paramètres Android |
| 4 | Sélection de Keyzavia comme clavier actif |
| 5 | Choix d'un premier thème gratuit |
| 6 | Test interactif du clavier |
| 7 | Accès à l'accueil |

Détecter automatiquement si le clavier est activé et sélectionné.

Afficher des instructions adaptées lorsque l'utilisateur doit intervenir dans les paramètres Android.

Ne pas imposer de création de compte, de paiement ou de visionnage publicitaire pour terminer l'onboarding.

---

## 8. Catalogue de thèmes

### 8.1. Catégories

| Catégorie | Description |
|---|---|
| Africa | Wax, bogolan, kente et motifs culturels |
| Love | Cœurs, roses et designs romantiques |
| Gaming | Néon, univers futuristes et e-sport |
| Kawaii | Animaux mignons et couleurs pastel |
| Anime Inspired | Illustrations originales inspirées de cette esthétique |
| Football | Ballons, stades et couleurs sportives génériques |
| Nature | Fleurs, montagnes et paysages |
| Minimal | Designs sobres et élégants |
| Luxury | Or, argent, marbre et textures raffinées |
| Neon | Effets lumineux et couleurs électriques |
| Animals | Animaux domestiques et sauvages |
| Seasonal | Noël, Ramadan, Halloween et Saint-Valentin |
| Abstract | Formes géométriques et illustrations abstraites |
| Photo | Thèmes personnels créés par l'utilisateur |

### 8.2. Fonctionnalités du catalogue

- Recherche par nom.
- Recherche par mot-clé.
- Filtrage par catégorie.
- Filtrage gratuit et premium.
- Thèmes populaires.
- Nouveautés.
- Tendances.
- Collections saisonnières.
- Favoris.
- Prévisualisation.
- Téléchargement.
- Application immédiate.
- Suppression des contenus téléchargés.

### 8.3. Informations d'un thème

| Champ | Description |
|---|---|
| Identifiant | Identifiant unique |
| Nom | Nom commercial |
| Description | Présentation du thème |
| Catégorie | Classification |
| Tags | Mots-clés |
| Miniature | Image du catalogue |
| Aperçus | Images de présentation |
| Arrière-plan | Ressource graphique |
| Configuration | Apparence du clavier |
| Type d'accès | Gratuit, premium ou achat individuel |
| Produit associé | Référence commerciale éventuelle |
| Taille | Taille du téléchargement |
| Version | Version du contenu |
| Licence | Droits d'utilisation |
| Téléchargements | Statistique de popularité |
| Applications | Nombre d'activations |
| Date de publication | Date de disponibilité |
| Statut | Brouillon, publié, programmé ou archivé |

Permettre l'ajout de nouveaux thèmes depuis le back-office sans nécessiter une nouvelle publication de l'application mobile.

---

## 9. Créateur de thèmes — Keyzavia Studio

Créer un éditeur visuel intuitif permettant à l'utilisateur de concevoir son propre clavier.

### Parcours de création

1. Choisir une photo, une couleur ou un dégradé.
2. Recadrer et positionner l'image.
3. Ajuster la luminosité.
4. Modifier les couleurs.
5. Choisir la forme des touches.
6. Ajuster la transparence.
7. Modifier les bordures.
8. Choisir la police.
9. Configurer les sons et vibrations.
10. Tester le clavier.
11. Enregistrer le thème.
12. Appliquer le thème.

### Restrictions commerciales

| Fonctionnalité | Gratuit | Premium |
|---|---|---|
| Importation de photos | Oui | Oui |
| Création de thèmes | Limitée | Illimitée |
| Couleurs standards | Oui | Oui |
| Dégradés avancés | Limités | Oui |
| Formes de touches | Limitées | Toutes |
| Effets avancés | Non | Oui |
| Modification des thèmes | Oui | Oui |

Les photos personnelles doivent rester sur l'appareil par défaut.

Ne jamais transmettre une photo personnelle sans consentement explicite.

La génération de thèmes par intelligence artificielle ne fait pas partie du MVP.

---

## 10. Emojis, stickers et polices

### Emojis

Organiser les emojis par catégories :

- Visages et émotions.
- Personnes.
- Animaux.
- Nourriture.
- Voyages.
- Activités.
- Objets.
- Symboles.
- Drapeaux.
- Favoris.
- Récemment utilisés.

Prévoir une recherche et la gestion des variantes compatibles.

### Stickers

Permettre de :

- Consulter les packs.
- Télécharger les packs gratuits.
- Acheter les packs premium.
- Ajouter des stickers aux favoris.
- Consulter les stickers récents.
- Insérer ou partager des stickers dans les applications compatibles.

Prévoir une solution de partage lorsque l'insertion directe n'est pas prise en charge.

### Polices

Distinguer :

- Les polices utilisées pour l'apparence des touches.
- Les caractères Unicode stylisés pouvant être insérés dans les applications compatibles.

Ne pas prétendre modifier arbitrairement la police des applications tierces.

Afficher les limitations de compatibilité lorsque nécessaire.

---

## 11. Écrans de l'application mobile

| Écran | Contenu principal |
|---|---|
| Splash screen | Logo et initialisation |
| Onboarding | Présentation et confidentialité |
| Activation | Configuration du clavier système |
| Accueil | Nouveautés, tendances et collections |
| Explorer | Catalogue et catégories |
| Recherche | Recherche de contenus |
| Détails du thème | Aperçu et téléchargement |
| Studio | Création de thèmes |
| Mes thèmes | Contenus téléchargés et personnalisés |
| Favoris | Contenus sauvegardés |
| Emojis | Catalogue d'emojis |
| Stickers | Packs disponibles |
| Polices | Catalogue de polices |
| Sons | Effets sonores |
| Premium | Offres Keyzavia Plus |
| Mes achats | Achats et restauration |
| Profil | Compte facultatif et préférences |
| Paramètres | Configuration du clavier |
| Notifications | Nouveautés et promotions |
| Confidentialité | Consentements et données |
| Assistance | FAQ et contact |
| À propos | Version et informations légales |

### Navigation principale

Utiliser une barre de navigation inférieure avec cinq sections :

1. Accueil.
2. Explorer.
3. Créer.
4. Mes thèmes.
5. Profil.

### Structure de l'accueil

- Logo Keyzavia.
- Bouton Keyzavia Plus.
- Barre de recherche.
- Bannière de collection.
- Catégories populaires.
- Thèmes tendance.
- Nouveautés.
- Thèmes gratuits.
- Collections premium.
- Accès rapide à Keyzavia Studio.

Utiliser des aperçus de claviers réalistes et visuellement attractifs.

Prévoir les états de chargement, les erreurs, les écrans vides et les confirmations.

---

## 12. Modèle économique

Keyzavia doit adopter un modèle freemium combinant publicités, achats intégrés et abonnements.

### 12.1. Comparaison des offres

| Fonctionnalité | Keyzavia Free | Keyzavia Plus |
|---|---|---|
| Clavier standard | Oui | Oui |
| Thèmes gratuits | 30 au lancement | Oui |
| Thèmes premium | Achat individuel ou récompense éligible | Inclus |
| Polices | Sélection limitée | Toutes celles incluses |
| Stickers | Packs gratuits | Packs inclus |
| Publicités | Oui | Non |
| Créateur de thèmes | Limité | Illimité |
| Sons avancés | Limités | Inclus |
| Nouveautés | Sélection | Accès complet aux contenus inclus |
| Utilisation hors connexion | Oui | Oui |

### 12.2. Achats intégrés

Utiliser Google Play Billing pour les achats de contenus numériques.

| Produit | Prix indicatif |
|---|---:|
| Thème premium | 0,99 – 1,99 USD |
| Pack de 5 thèmes | 1,99 – 2,99 USD |
| Pack de stickers | 0,99 – 1,99 USD |
| Pack de polices | 1,49 – 2,99 USD |
| Pack saisonnier | 1,99 – 3,99 USD |
| Suppression définitive des publicités | 4,99 – 7,99 USD |

Les prix doivent être récupérés depuis Google Play et affichés dans la devise locale de l'utilisateur.

Ne pas coder les prix directement dans les interfaces.

### 12.3. Abonnements Keyzavia Plus

| Offre | Prix indicatif | Disponibilité |
|---|---:|---|
| Hebdomadaire | 1,99 USD | Évolution |
| Mensuelle | 2,99 USD | MVP |
| Annuelle | 19,99 USD | Évolution |

Prévoir la gestion des situations suivantes :

- Souscription.
- Renouvellement.
- Annulation.
- Expiration.
- Paiement en attente.
- Paiement refusé.
- Remboursement.
- Restauration des achats.
- Période de grâce.
- Révocation des droits.

Les achats définitifs doivent rester accessibles indépendamment de l'expiration d'un abonnement, sauf remboursement ou révocation légitime.

La suppression définitive des publicités ne doit pas automatiquement débloquer tous les contenus premium.

---

## 13. Publicités

Intégrer AdMob dans l'application principale.

| Format | Emplacement |
|---|---|
| Bannière | Boutique de thèmes |
| Publicité native | Galerie de contenus |
| Vidéo récompensée | Déblocage temporaire d'un thème |
| Interstitiel | Transition naturelle entre certains écrans |

### Règles obligatoires

- Aucune publicité pendant la frappe.
- Aucune publicité dans le clavier système.
- Aucune publicité pour les abonnés premium.
- Aucune publicité pour les utilisateurs ayant acheté sa suppression définitive.
- Limiter la fréquence des interstitiels.
- Ne pas interrompre une action importante.
- Ne pas imposer de publicité pour utiliser le clavier standard.
- Utiliser des publicités de test en développement.
- Respecter les consentements publicitaires.

### Récompenses publicitaires

Permettre à l'utilisateur de débloquer certains thèmes premium pendant 24 heures après le visionnage volontaire d'une vidéo récompensée.

Vérifier la validité de la récompense avant d'attribuer le droit d'accès.

À expiration, informer l'utilisateur et appliquer son dernier thème gratuit si nécessaire.

---

## 14. Parcours de monétisation

### Utilisateur gratuit

```text
Installation
    ↓
Activation du clavier
    ↓
Choix d'un thème gratuit
    ↓
Utilisation quotidienne
    ↓
Découverte des contenus premium
    ↓
Achat, récompense publicitaire
ou abonnement facultatif
```

### Achat d'un thème

```text
Catalogue
    ↓
Aperçu du thème premium
    ↓
Achat Google Play
    ↓
Vérification de la transaction
    ↓
Attribution du droit d'accès
    ↓
Téléchargement et application
```

### Abonnement

```text
Keyzavia Plus
    ↓
Présentation des avantages
    ↓
Sélection de l'offre
    ↓
Paiement Google Play
    ↓
Validation de l'abonnement
    ↓
Activation des avantages premium
```

Les propositions commerciales doivent rester non intrusives.

---

## 15. Back-office web simplifié

Développer une interface web privée, responsive et sécurisée, exclusivement destinée à l'administration de Keyzavia.

Ne pas créer un système administratif inutilement complexe.

### Navigation administrative

| Page | Responsabilité |
|---|---|
| Connexion | Authentification administrative |
| Tableau de bord | Indicateurs essentiels |
| Thèmes et catégories | Gestion du catalogue |
| Polices et stickers | Gestion des ressources |
| Achats et abonnements | Consultation des transactions |
| Configuration | Paramètres généraux |

### 15.1. Connexion

- Authentification sécurisée.
- Déconnexion.
- Gestion des sessions.
- Protection contre les tentatives abusives.
- Récupération sécurisée du mot de passe.
- Authentification renforcée des administrateurs.

### 15.2. Tableau de bord

Afficher uniquement les indicateurs essentiels :

| Indicateur | Description |
|---|---|
| Installations observées | Premières ouvertures enregistrées |
| Utilisateurs actifs | Activité quotidienne et mensuelle |
| Claviers activés | Activations mesurées |
| Thèmes publiés | Contenus disponibles |
| Téléchargements | Nombre de téléchargements |
| Thèmes populaires | Classement par utilisation |
| Achats validés | Transactions confirmées |
| Abonnements actifs | Abonnements valides |
| Taux de conversion | Utilisateurs devenus acheteurs |

Prévoir des graphiques simples et des filtres par période.

Ne pas reconstruire toutes les fonctionnalités analytiques de Google Play Console et AdMob.

Les statistiques financières avancées peuvent être consultées directement dans ces plateformes.

### 15.3. Gestion des thèmes et catégories

Permettre de :

- Créer un thème.
- Modifier un thème.
- Importer les ressources graphiques.
- Configurer l'apparence du clavier.
- Prévisualiser le résultat.
- Associer une catégorie.
- Définir le type d'accès.
- Associer un produit Google Play.
- Enregistrer un brouillon.
- Publier immédiatement.
- Programmer une publication.
- Archiver un thème.
- Consulter les statistiques du thème.
- Créer et modifier les catégories.

### 15.4. Gestion des polices et stickers

Permettre de :

- Importer des polices.
- Renseigner leurs licences.
- Créer des packs de stickers.
- Ajouter et retirer des stickers.
- Prévisualiser les ressources.
- Définir les contenus gratuits et premium.
- Publier ou archiver les ressources.

### 15.5. Achats et abonnements

Afficher :

- Identifiant de transaction.
- Produit acheté.
- Montant et devise disponibles.
- Date d'achat.
- Statut de validation.
- Statut du remboursement.
- Date d'expiration.
- Droits d'accès associés.

Les informations doivent provenir des transactions vérifiées.

Les opérations commerciales réelles doivent respecter les mécanismes de Google Play.

Ne pas permettre à un administrateur de modifier arbitrairement le statut d'un paiement réel.

### 15.6. Configuration

Permettre de configurer :

- Activation des formats publicitaires.
- Fréquence maximale des publicités.
- Durée des récompenses.
- Limites des fonctionnalités gratuites.
- Collections mises en avant.
- Notifications de nouveautés.
- Version minimale de l'application.
- Mode maintenance des services distants.

Le mode maintenance ne doit jamais bloquer la saisie essentielle du clavier.

### 15.7. Design du back-office

Créer une interface administrative professionnelle avec :

- Menu latéral.
- En-tête.
- Cartes statistiques.
- Graphiques simples.
- Tableaux avec recherche et pagination.
- Formulaires clairs.
- Prévisualisation des thèmes.
- Confirmations pour les actions sensibles.
- Identité visuelle Keyzavia.

---

## 16. Modèle de données

Concevoir un modèle de données cohérent, normalisé et évolutif.

| Entité | Responsabilité |
|---|---|
| Users | Comptes utilisateurs facultatifs |
| Devices | Installations pseudonymisées |
| Administrators | Comptes administratifs |
| Roles | Rôles administratifs |
| Themes | Thèmes et configurations |
| ThemeAssets | Ressources graphiques |
| Categories | Catégories |
| Collections | Collections de contenus |
| CollectionItems | Contenus des collections |
| Fonts | Polices et licences |
| Stickers | Stickers individuels |
| StickerPacks | Packs de stickers |
| Sounds | Sons de frappe |
| Products | Produits commerciaux |
| ProductItems | Contenus associés aux produits |
| Purchases | Achats vérifiés |
| Subscriptions | Abonnements |
| Entitlements | Droits d'accès |
| Favorites | Favoris synchronisés |
| Downloads | Téléchargements autorisés |
| AdRewards | Récompenses publicitaires |
| Notifications | Notifications |
| AnalyticsEvents | Événements statistiques autorisés |
| AppSettings | Configuration distante |
| Consents | Consentements |
| AuditLogs | Actions administratives |

### Relations principales

- Une catégorie contient plusieurs thèmes.
- Une collection contient plusieurs contenus.
- Un thème possède plusieurs ressources.
- Un pack contient plusieurs stickers.
- Un produit commercial donne accès à un ou plusieurs contenus.
- Un achat validé génère un droit d'accès.
- Un abonnement valide génère des droits temporaires.
- Une récompense publicitaire génère un droit temporaire.
- Un administrateur possède un rôle.

Prévoir les contraintes d'intégrité, les index nécessaires, les dates de création et de modification.

Ne jamais stocker les textes saisis par les utilisateurs dans la base de données distante.

---

## 17. Services centralisés

Organiser les services par domaine fonctionnel.

| Service | Responsabilité |
|---|---|
| Catalogue | Thèmes, catégories et collections |
| Ressources | Stockage et téléchargement |
| Administration | Gestion des contenus |
| Comptes | Gestion des comptes facultatifs |
| Achats | Validation des transactions |
| Abonnements | Synchronisation des abonnements |
| Droits d'accès | Autorisation des contenus |
| Publicités | Configuration et récompenses |
| Notifications | Informations et nouveautés |
| Statistiques | Événements autorisés |
| Configuration | Paramètres distants |
| Confidentialité | Consentements et suppression des données |

Prévoir :

- Documentation des interfaces de communication.
- Validation des données.
- Pagination.
- Recherche et filtrage.
- Gestion centralisée des erreurs.
- Protection des opérations sensibles.
- Limitation des requêtes abusives.
- Vérification des notifications externes.
- Prévention des transactions dupliquées.
- Gestion des versions.

---

## 18. Fonctionnement hors connexion

Le clavier doit rester fonctionnel même lorsque le serveur est indisponible.

| Fonctionnalité | Hors connexion |
|---|---|
| Saisie de texte | Oui |
| Emojis standards | Oui |
| Thèmes téléchargés autorisés | Oui |
| Polices téléchargées | Oui |
| Stickers téléchargés | Oui, selon compatibilité |
| Sons et vibrations | Oui |
| Création de thèmes personnels | Oui |
| Catalogue | Dernière version disponible en cache |
| Achat de contenus | Non |
| Abonnement | Non |
| Publicités récompensées | Non |
| Téléchargement de nouveaux thèmes | Non |

Mettre en place :

- Stockage local des préférences.
- Cache des ressources.
- Gestion de l'espace de stockage.
- Vérification de l'intégrité des fichiers.
- Reprise des téléchargements interrompus.
- Synchronisation au retour de la connexion.
- Gestion sécurisée de la validité hors connexion des droits premium.

Inclure au minimum un thème gratuit par défaut directement dans l'application.

---

## 19. Sécurité et confidentialité

La confidentialité doit être une priorité absolue.

### Interdictions

- Enregistrer les frappes de l'utilisateur.
- Collecter les mots de passe.
- Collecter les conversations.
- Collecter les coordonnées bancaires saisies.
- Transmettre les textes saisis vers un serveur.
- Analyser les messages à des fins publicitaires.
- Vendre les données de saisie.
- Collecter automatiquement le contenu du presse-papiers.
- Envoyer les photos personnelles sans consentement.
- Inclure les frappes dans les journaux techniques.

Les corrections et suggestions doivent être traitées localement.

Désactiver les suggestions et les fonctionnalités incompatibles avec les champs sensibles.

### Mesures de protection

- Communications sécurisées.
- Gestion sécurisée des secrets.
- Authentification administrative renforcée.
- Contrôle des permissions.
- Vérification des achats côté serveur.
- Validation des fichiers importés.
- Protection des contenus premium.
- Prévention des fraudes.
- Journalisation administrative.
- Sauvegardes.
- Suppression des comptes et données associées.
- Collecte minimale de données.

Prévoir une politique de confidentialité accessible depuis l'application et une adresse publique permettant de la consulter.

Préparer les déclarations de sécurité des données nécessaires à Google Play.

Respecter le RGPD et les réglementations applicables.

---

## 20. Développement local avec Docker

Créer un environnement local complet, reproductible et indépendant des services de production.

### Services Docker

| Service | Responsabilité | Priorité |
|---|---|---|
| Backend | Logique métier | Obligatoire |
| Database | Base de données | Obligatoire |
| Admin | Back-office web | Obligatoire |
| Object Storage | Stockage des ressources | Obligatoire |
| Mock Services | Simulation des services externes | Obligatoire |
| Worker | Tâches asynchrones | Si nécessaire |
| Cache | Optimisation | Si nécessaire |
| Mail Testing | Simulation des emails | Si nécessaire |
| Database Admin | Consultation des données | Facultatif |

Ne pas introduire de conteneurs inutiles.

### Configuration attendue

Fournir :

- Les fichiers de construction des conteneurs.
- Un fichier Docker Compose.
- Un fichier d'exemple des variables d'environnement.
- Des volumes persistants.
- Un réseau interne.
- Des vérifications de disponibilité.
- Une gestion des dépendances.
- Une initialisation automatique de la base de données.
- Des données de démonstration.
- Des commandes de sauvegarde et restauration.
- Une documentation complète.

Le démarrage des services locaux doit être possible avec :

```bash
docker compose up -d --build
```

Prévoir les commandes permettant de :

- Arrêter les services.
- Consulter les journaux.
- Redémarrer les services.
- Exécuter les tests.
- Réinitialiser les données de démonstration.
- Sauvegarder et restaurer la base de données.

### Développement mobile

L'application Android et son clavier système doivent être testables sur :

- Un émulateur Android.
- Un smartphone Android physique.

Les outils de compilation et l'émulateur peuvent fonctionner en dehors de Docker.

Les services centralisés doivent fonctionner dans Docker.

Prévoir la communication entre les services Docker, l'émulateur et le smartphone physique.

### Simulation des services externes

En développement local, prévoir :

- Achats simulés.
- Abonnements simulés.
- Publicités de test.
- Récompenses simulées.
- Notifications simulées.
- Transactions de démonstration.

Les simulations doivent être clairement identifiées et impossibles à activer accidentellement en production.

Aucun paiement réel ne doit être déclenché en développement local.

---

## 21. Organisation du projet

Utiliser une organisation claire séparant les responsabilités.

```text
keyzavia/
│
├── mobile/
│   ├── application/
│   ├── keyboard/
│   ├── resources/
│   └── tests/
│
├── backend/
│
├── admin/
│
├── assets/
│   ├── branding/
│   ├── themes/
│   ├── fonts/
│   ├── stickers/
│   └── sounds/
│
├── infrastructure/
│   ├── docker/
│   ├── database/
│   ├── storage/
│   └── scripts/
│
├── tests/
│
├── docs/
│
├── docker-compose.yml
├── .env.example
├── .gitignore
└── README.md
```

Cette organisation est indicative et peut être adaptée aux contraintes de la plateforme.

Séparer les configurations locales, de test et de production.

---

## 22. Données de démonstration

Initialiser automatiquement l'environnement local avec des données réalistes.

| Donnée | Quantité minimale |
|---|---:|
| Thèmes gratuits | 30 |
| Thèmes premium | 10 |
| Catégories | 14 |
| Polices | 5 |
| Packs de stickers | 2 |
| Stickers | 60 |
| Packs commerciaux de thèmes | 3 |
| Abonnement mensuel | 1 |
| Produit de suppression des publicités | 1 |
| Administrateurs de test | 2 |
| Utilisateurs fictifs | 50 |
| Transactions simulées | 100 |

Les thèmes doivent être visuellement distincts et réellement utilisables.

Ne pas réutiliser la même image pour tous les thèmes.

Utiliser uniquement des ressources originales ou disposant de licences appropriées.

Identifier clairement les données fictives dans le back-office.

---

## 23. Statistiques essentielles

| Indicateur | Objectif |
|---|---|
| Taux d'activation | Mesurer l'adoption du clavier |
| Rétention J1 | Utilisateurs revenant après un jour |
| Rétention J7 | Utilisateurs revenant après sept jours |
| Rétention J30 | Utilisateurs revenant après trente jours |
| Thèmes consultés | Mesurer l'intérêt |
| Thèmes téléchargés | Mesurer la popularité |
| Thèmes appliqués | Mesurer l'utilisation |
| Taux de conversion | Mesurer les achats |
| Abonnements actifs | Mesurer la croissance premium |
| Taux de désabonnement | Mesurer la fidélisation |

Collecter uniquement les événements nécessaires et autorisés.

Ne jamais inclure les textes saisis dans les statistiques.

Utiliser Google Play Console et AdMob pour les statistiques financières avancées.

---

## 24. Performance et qualité

| Exigence | Objectif |
|---|---|
| Réactivité des touches | Immédiate |
| Démarrage du clavier | Rapide |
| Batterie | Faible consommation |
| Mémoire | Utilisation maîtrisée |
| Animations | Fluides et légères |
| Images | Optimisées |
| Catalogue | Chargement progressif |
| Téléchargements | Fiables |
| Hors connexion | Fonctionnalités essentielles disponibles |
| Stabilité | Aucun crash bloquant sur les parcours essentiels |

Tester particulièrement l'application sur des smartphones Android d'entrée et de milieu de gamme.

Les animations ne doivent jamais ralentir la frappe.

Prévoir des mesures de performance reproductibles et documenter les résultats.

---

## 25. Tests obligatoires

### Tests fonctionnels

- Activation du clavier.
- Sélection du clavier système.
- Saisie de texte.
- Changement de langue.
- Caractères spéciaux.
- Utilisation dans les applications tierces.
- Application d'un thème.
- Création d'un thème personnel.
- Téléchargement d'un pack.
- Achat d'un contenu.
- Restauration des achats.
- Souscription premium.
- Expiration d'un abonnement.
- Suppression des publicités.
- Déblocage temporaire.
- Publication d'un thème depuis le back-office.

### Tests de sécurité

- Protection des comptes administratifs.
- Contrôle des permissions.
- Accès non autorisé aux contenus premium.
- Falsification des achats.
- Réutilisation des récompenses.
- Importation de fichiers malveillants.
- Absence de collecte des frappes.
- Absence de données sensibles dans les journaux.

### Tests de résilience

- Perte de connexion.
- Serveur indisponible.
- Téléchargement interrompu.
- Stockage insuffisant.
- Redémarrage du smartphone.
- Fermeture forcée de l'application.
- Expiration d'un droit d'accès.
- Mise à jour de l'application.
- Changement d'orientation.

Automatiser les tests lorsque cela est possible.

Documenter les tests nécessitant un appareil physique.

---

## 26. Périmètre du MVP

| Fonctionnalité | Statut |
|---|---|
| Véritable clavier Android | Obligatoire |
| Onboarding | Obligatoire |
| Français, anglais et italien | Obligatoire |
| Suggestions locales | Obligatoire |
| Emojis | Obligatoire |
| 30 thèmes gratuits | Obligatoire |
| 10 thèmes premium | Obligatoire |
| 5 polices | Obligatoire |
| 2 packs de stickers | Obligatoire |
| Créateur de thèmes | Obligatoire |
| Favoris | Obligatoire |
| Fonctionnement hors connexion | Obligatoire |
| Publicités AdMob | Obligatoire |
| Suppression définitive des publicités | Obligatoire |
| 3 packs commerciaux | Obligatoire |
| Abonnement mensuel | Obligatoire |
| Restauration des achats | Obligatoire |
| Backend centralisé | Obligatoire |
| Back-office web simplifié | Obligatoire |
| Docker | Obligatoire |
| Confidentialité | Obligatoire |
| Génération de thèmes par IA | Hors MVP |
| Reconnaissance vocale | Hors MVP |
| Traduction instantanée | Hors MVP |
| Stickers animés | Hors MVP |
| Marketplace communautaire | Hors MVP |
| Version iOS | Hors MVP |
| Site web vitrine | Hors MVP |
| Application web publique | Hors MVP |

Ne pas développer les fonctionnalités hors MVP avant la validation des fonctionnalités essentielles.

---

## 27. Évolutions futures

Préparer l'architecture pour intégrer progressivement :

- Génération de thèmes par intelligence artificielle.
- Création de stickers personnalisés.
- Traduction instantanée.
- Reconnaissance vocale.
- Stickers animés.
- Fonds d'écran assortis.
- Synchronisation multi-appareils.
- Marketplace pour les créateurs.
- Partage communautaire de thèmes.
- Rémunération des créateurs.
- Abonnement annuel.
- Abonnement hebdomadaire.
- Langues africaines supplémentaires.
- Version iOS.

Ces fonctionnalités ne doivent pas ralentir le développement du MVP.

---

## 28. Plan de développement

| Phase | Travaux | Résultat attendu |
|---|---|---|
| 1 | Analyse et architecture | Plan technique validé |
| 2 | Brand kit et design | Identité visuelle cohérente |
| 3 | Docker et données | Environnement local opérationnel |
| 4 | Clavier système Android | Saisie fonctionnelle |
| 5 | Onboarding et navigation | Application utilisable |
| 6 | Catalogue et thèmes | Personnalisation opérationnelle |
| 7 | Emojis, polices et stickers | Expérience enrichie |
| 8 | Keyzavia Studio | Création de thèmes |
| 9 | Back-office simplifié | Administration autonome |
| 10 | Publicités et achats | Monétisation opérationnelle |
| 11 | Abonnements | Gestion premium |
| 12 | Sécurité et statistiques | Produit sécurisé |
| 13 | Tests et optimisation | Application stable |
| 14 | Préparation Google Play | Version prête à être soumise |

À la fin de chaque phase :

- Présenter les fonctionnalités terminées.
- Exécuter les tests.
- Corriger les erreurs.
- Mettre à jour la documentation.
- Identifier les fonctionnalités restantes.
- Signaler les éventuels blocages.

---

## 29. Documentation attendue

Créer une documentation contenant :

- Présentation de Keyzavia.
- Architecture générale.
- Diagramme des composants.
- Diagramme des cas d'utilisation.
- Diagramme des relations entre les données.
- Diagrammes des parcours utilisateurs.
- Diagramme du processus d'achat.
- Diagramme du cycle de vie des abonnements.
- Diagramme de publication des thèmes.
- Documentation des services.
- Guide de démarrage Docker.
- Guide de configuration de l'émulateur.
- Guide de test sur smartphone physique.
- Guide d'administration.
- Guide de publication des thèmes.
- Guide de configuration AdMob.
- Guide de configuration Google Play Billing.
- Guide de déploiement.
- Procédures de sauvegarde et restauration.
- Checklist de publication Google Play.

---

## 30. Critères d'acceptation

Le projet sera considéré comme fonctionnel lorsque :

- Keyzavia pourra être activé comme véritable clavier Android.
- La saisie fonctionnera dans les applications tierces compatibles.
- Le clavier fonctionnera sans Internet.
- Les thèmes pourront être téléchargés et appliqués.
- Les modifications seront réellement visibles dans le clavier système.
- Les utilisateurs pourront créer leurs propres thèmes.
- Les achats et abonnements seront vérifiés.
- Les droits premium seront correctement attribués.
- Les publicités ne perturberont jamais la frappe.
- Les administrateurs pourront publier des thèmes sans nouvelle version mobile.
- Les services locaux fonctionneront avec Docker.
- Les données de démonstration seront disponibles automatiquement.
- Les tests essentiels seront validés.
- Aucune donnée de frappe ne sera collectée.
- La documentation sera complète.

---

## 31. Instructions finales pour l'agent IA

Avant de commencer le développement :

1. Analyser l'ensemble des exigences.
2. Présenter l'architecture générale.
3. Présenter le modèle de données.
4. Identifier les contraintes du clavier système Android.
5. Définir le plan d'implémentation.
6. Identifier les dépendances externes.
7. Signaler les éventuels blocages.

Ensuite, procéder au développement phase par phase.

Respecter impérativement les règles suivantes :

- Ne pas créer uniquement des interfaces statiques.
- Implémenter réellement les fonctionnalités demandées.
- Ne pas développer d'application web publique.
- Limiter le back-office aux fonctionnalités administratives nécessaires.
- Ne pas simuler une fonctionnalité en production.
- Utiliser des simulations identifiées en développement local.
- Ne stocker aucun secret dans le dépôt.
- Ne jamais collecter les frappes.
- Ne pas ajouter de fonctionnalités hors périmètre sans validation.
- Ne pas modifier les fonctionnalités déjà validées sans justification.
- Éviter la complexité inutile.
- Respecter le brand kit Keyzavia.
- Documenter les décisions importantes.
- Signaler les limitations techniques.
- Vérifier les fonctionnalités avant de les déclarer terminées.
- Utiliser Docker pour les services locaux compatibles.
- Privilégier la qualité du clavier, la sécurité et la performance.

Le résultat final doit être une application mobile Android moderne, réellement fonctionnelle, sécurisée et monétisable, accompagnée d'un backend centralisé et d'un back-office web simple permettant de gérer quotidiennement les contenus de Keyzavia.