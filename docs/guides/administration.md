# Administrer Keyzavia et publier des thèmes

Le back-office est le site privé qui gère le contenu de l'app : thèmes, catégories, polices,
stickers, notifications et réglages. Ce qu'on y publie arrive dans l'app sans nouvelle version.

| Où | Adresse |
|---|---|
| Sur le PC (pile Docker démarrée) | http://localhost:3001 |
| En production | https://keyzavia-admin.kelenix.com |

## 1. Les comptes

**Sur le PC** : `admin@keyzavia.test` (super-administrateur) et `editor@keyzavia.test`
(administrateur). Le mot de passe est la valeur `ADMIN_SEED_PASSWORD` du fichier `.env`.

**En production**, il n'y a aucun compte de démonstration. Le premier super-administrateur se crée
depuis un terminal de ce PC ([tâche 13](../manual-tasks.md)) :

```powershell
ssh -t ocd-vps /opt/keyzavia/create-admin.sh
```

Le script demande l'e-mail, le nom affiché, le rôle (`super_admin` par défaut) et un mot de
passe de 12 caractères au moins (invisible pendant la frappe). Relancé avec la même adresse, il remplace le mot de passe.

**Les rôles** ([ADR-040](../../DECISION_LOG.md)) :

- `admin` : contenus et configuration ;
- `super_admin` : tout cela, et la gestion des administrateurs.

Il n'existe pas d'écran pour ajouter un administrateur : chaque compte se crée avec ce script,
en choisissant `admin` pour un compte limité aux contenus.

## 2. Se connecter

1. Ouvrir l'adresse, saisir l'e-mail et le mot de passe, puis « Se connecter ».
2. **Première fois** : l'écran « Activer la double authentification » affiche un QR code. Le
   scanner avec une application d'authentification (Google Authenticator, Microsoft
   Authenticator, Aegis…), puis saisir le code à 6 chiffres. Garder en lieu sûr la clé écrite
   sous le QR code.
3. **Les fois suivantes** : saisir le code à 6 chiffres de l'application.

Règles de sécurité :

- **5 erreurs en 15 minutes** (mot de passe ou code) bloquent le compte pendant 15 minutes,
  même avec le bon mot de passe. Message : « Trop d'essais ratés : réessayez dans 15 minutes. »
- La session se ferme après **30 minutes d'inactivité**.
- **Mot de passe oublié** : sur le PC, l'e-mail de récupération arrive dans Mailpit
  (http://localhost:8025). En production, le serveur n'envoie pas encore d'e-mails
  ([tâche 10](../manual-tasks.md)) : relancer `create-admin.sh`.
- **Téléphone d'authentification perdu** (production) : un nouveau QR code s'affichera à la
  connexion suivante.

  ```powershell
  ssh -t ocd-vps /opt/keyzavia/reset-mfa.sh
  ```

## 3. Le menu

| Page | Rôle |
|---|---|
| Tableau de bord | Installations, utilisateurs actifs, claviers activés, téléchargements, achats, abonnements, conversion ; sur 7, 30, 90 ou 365 jours |
| Thèmes | Créer, modifier, vendre et publier les thèmes du clavier |
| Catégories | Rubriques du catalogue |
| Polices | Polices des thèmes et du Studio |
| Stickers | Packs de stickers du clavier |
| Notifications | Nouveautés de la boîte de réception de l'app |
| Achats et abonnements | Transactions Google Play, en lecture seule |
| Configuration | Réglages lus par l'app |
| Journal d'audit | Toutes les modifications faites depuis le back-office |

## 4. Publier un thème

1. Thèmes › **Nouveau thème**.
2. Onglet **Informations** : nom et description (anglais obligatoire, français et italien
   conseillés), identifiant, catégorie, mots-clés (20 au plus), licence. L'identifiant ne change
   plus après la première publication.
3. Onglet **Apparence** : fond (couleur, dégradé ou image), touches (forme, couleurs, bordure,
   ombre), texte et police, barre d'outils, effet à l'appui, son des touches et volume.
   L'**aperçu**, à droite, est dessiné comme les images du catalogue, avec la vraie police.
4. Onglet **Vente** : Gratuit, Premium (Keyzavia Plus) ou Achat seul.
   - Premium : cocher « Peut aussi être débloqué en regardant une publicité récompensée » si
     voulu ([`admob.md`](admob.md)).
   - Achat seul : choisir ou « Créer un produit » Google Play (identifiant `kz_theme_…`). Le créer
     aussi dans la Play Console, avec le même identifiant ([`google-play-billing.md`](google-play-billing.md)).
5. **Enregistrer** : le thème est un **brouillon**. Ses images sont créées à ce moment.
6. **Publier** tout de suite, ou **Programmer** à une date et une heure (vérification chaque
   minute). Chaque action demande une confirmation.
7. L'app reçoit le thème à sa prochaine mise à jour du catalogue.

Ensuite :

- **Archiver** retire le thème du catalogue ; ceux qui l'ont installé le gardent. **Remettre en
  ligne** le fait revenir. Rien ne se supprime depuis le back-office.
- Modifier l'apparence d'un thème déjà publié crée une nouvelle version, proposée en mise à jour
  dans l'app.
- L'onglet **Statistiques** montre l'usage du thème.

## 5. Les autres contenus

- **Catégories** : « Nouvelle catégorie » (nom, description, identifiant, icône, ordre). Pas de
  brouillon : « Visible dans l'application » l'affiche ou la cache, sans toucher à ses thèmes.
- **Polices** : « Importer une police » (`.ttf` ou `.otf`, 5 Mo au plus). La licence est lue
  dans le fichier ; une police qui interdit l'intégration est refusée. Gratuite ou Premium.
  Aperçu créé seul. Publication immédiate seulement.
- **Stickers** : « Nouveau pack » (gratuit ou Premium), puis « Ajouter des stickers » (PNG, JPEG
  ou WebP, réduits à 512 px). La couverture est le premier sticker. Publication immédiate
  seulement.
- **Sons** : pas de page dédiée. On choisit le son d'un thème dans son onglet Apparence, parmi les
  sons publiés du catalogue. Le back-office ne permet pas d'en ajouter.
- **Notifications** : « Nouvelle notification » : titre et texte, lien dans l'app (facultatif,
  par exemple `/premium`), public (tout le monde, sans Keyzavia Plus, abonnés), date de fin
  facultative. Publier ou Programmer. Les utilisateurs qui l'ont demandé reçoivent aussi une
  alerte, au plus tard à la vérification suivante (toutes les 12 heures par défaut).

## 6. Achats et abonnements : lecture seule

Deux onglets, Achats et Abonnements. Le statut d'un paiement vient uniquement de Google Play :
personne ne peut le modifier dans le back-office. Les remboursements se font dans la Google Play
Console.

## 7. Configuration

Chaque bloc s'enregistre à part et s'applique sans nouvelle version de l'app :

- **Mode maintenance** : message dans l'app ; le clavier reste toujours utilisable.
- **Version minimale** : en dessous, l'app demande une mise à jour.
- **Publicités** : chaque format s'active ou se coupe ; délai minimal entre deux interstitielles.
- **Récompenses** : durée du déblocage par vidéo (heures) et nombre par jour.
- **Limites de la version gratuite** : ce que le Studio permet sans Keyzavia Plus.
- **Notifications** : signaler les nouveaux thèmes, intervalle de vérification.
- **Thème par défaut** et **collections** de l'accueil.

## 8. Journal d'audit

Il liste chaque modification, son auteur et son détail. Personne ne peut le modifier ni
l'effacer.
