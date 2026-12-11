# Fiche Google Play — Keyzavia

> Textes et réglages à copier dans la Play Console (Inc-13, INTAKE §19 et §29).
> État au 10 décembre 2026. Paquet `com.keyzavia.app`, version `1.0.0` (code de version 1),
> Android 7.0 et plus (minSdk 24), cible Android 16 (targetSdk 36).
>
> Chaque promesse de la fiche correspond à une fonction présente dans l'application. Les
> sources sont indiquées au § 7. Avant l'envoi, relire le § 6 (ce qu'il ne faut pas écrire).

## 1. Langues de la fiche

| Langue Play Console | Rôle |
|---|---|
| Français (France) – `fr-FR` | Langue par défaut (le français est la première langue du MVP, INTAKE §6.2) |
| Anglais (États-Unis) – `en-US` | Traduction |
| Italien – `it-IT` | Traduction |

**À savoir** : un utilisateur dont la langue n'a pas de traduction (allemand, espagnol…) voit la
fiche de la langue par défaut, donc en français. Si l'app vise d'abord l'international, choisir
l'anglais par défaut est possible : c'est une décision commerciale, à prendre par toi.

## 2. Nom et description courte

Les nombres comptent chaque caractère, espaces et ponctuation compris (limites Google : 30 pour
le nom, 80 pour la description courte).

| Langue | Nom de l'app | Caractères | Description courte | Caractères |
|---|---|---|---|---|
| FR | `Keyzavia : clavier et thèmes` | 28 / 30 | `Thèmes de clavier, photos, emojis. Ce que tu tapes reste sur ton téléphone.` | 75 / 80 |
| EN | `Keyzavia: Keyboard & Themes` | 27 / 30 | `Keyboard themes, photos, emojis, stickers. What you type stays on your phone.` | 77 / 80 |
| IT | `Keyzavia: temi per tastiera` | 27 / 30 | `Temi per tastiera, foto, emoji, sticker. Ciò che scrivi resta sul telefono.` | 75 / 80 |

Le nom de l'icône sur le téléphone reste « Keyzavia » (`app_name` de la variante `prod`). Le nom
de la fiche peut être plus long : Google l'autorise.

## 3. Description complète

Copier chaque bloc tel quel. Longueurs : **FR 3 074**, **EN 2 635**, **IT 2 886** caractères sur
4 000 (retours à la ligne compris).

### 3.1 Français (`fr-FR`) — 3 074 caractères

```text
Ton clavier. Ton style. Keyzavia remplace le clavier de ton téléphone Android par un clavier personnalisé : thèmes, photos, polices des touches, sons, emojis et stickers. Ce que tu tapes reste sur ton téléphone.

THÈMES DE CLAVIER
• Parcours des thèmes gratuits et premium, rangés par catégories et collections.
• Regarde l'aperçu et essaie le vrai clavier avant d'appliquer un thème.
• Un thème téléchargé s'applique en un geste et fonctionne aussi sans Internet.
• De nouveaux thèmes peuvent arriver dans le catalogue sans mise à jour de l'application.

KEYZAVIA STUDIO : TON CLAVIER AVEC TES PHOTOS
• Pars d'une photo, d'une couleur ou d'un dégradé.
• Recadre ta photo, puis règle la luminosité, les couleurs, la forme et la transparence des touches, les bordures, la police, les sons et les vibrations.
• Chaque réglage se voit tout de suite sur le vrai clavier, que tu peux essayer.
• Tes photos restent sur ton téléphone : elles ne sont envoyées nulle part.

ÉCRIRE PLUS FACILEMENT
• Claviers français (AZERTY), anglais et italien (QWERTY).
• Suggestions et correction automatique calculées sur ton téléphone.
• Le clavier apprend tes mots. Tu peux couper l'apprentissage et tout effacer.
• Hauteur du clavier, sons et vibrations réglables.
• En portrait comme en paysage, avec ou sans connexion.

EMOJIS, STICKERS ET TEXTE STYLISÉ
• Emojis par catégories, avec tons de peau, recherche, favoris et récents.
• Packs de stickers : le sticker s'insère dans les applis qui acceptent les images, sinon il passe par le partage.
• Texte stylisé « Aa » (gras, italique, bulles…) fait de caractères Unicode : certaines applis peuvent mal l'afficher.
• Les polices des touches changent l'apparence de ton clavier, pas la police des autres applis.

TA VIE PRIVÉE D'ABORD
• Le clavier ne se connecte jamais à Internet.
• Il ne garde ni tes messages, ni tes mots de passe, ni ton presse-papiers. Seuls les mots qu'il apprend et tes emojis et stickers récents restent sur ton téléphone, et tu peux les effacer.
• Dans un champ de mot de passe, il ne propose rien et n'apprend rien.
• Android affiche le même avertissement pour tout clavier ajouté. Keyzavia ne collecte pas ce que tu tapes.
• Pas besoin de compte. Un compte facultatif, avec un code reçu par e-mail, retrouve tes favoris et tes réglages sur un autre téléphone.
• Statistiques d'usage détaillées : seulement avec ton accord, à partir de 18 ans.

GRATUIT, AVEC DES OPTIONS
• L'application est gratuite et affiche des publicités, jamais dans le clavier.
• Achète un thème ou un pack à l'unité : il reste à toi.
• Certains thèmes premium se débloquent pendant 24 heures après une vidéo que tu choisis de regarder.
• L'achat « Supprimer les publicités » les retire pour de bon.
• Keyzavia Plus est un abonnement mensuel : les contenus marqués « Inclus dans Keyzavia Plus », aucune publicité et le Studio sans limite. Il se renouvelle automatiquement et se résilie à tout moment dans Google Play.

Keyzavia s'adresse aux personnes de 13 ans et plus.
Politique de confidentialité : https://keyzavia.kelenix.com/privacy.html
```

### 3.2 Anglais (`en-US`) — 2 635 caractères

```text
Your keys. Your style. Keyzavia replaces your Android phone's keyboard with a custom keyboard: themes, photos, key fonts, sounds, emojis and stickers. What you type stays on your phone.

KEYBOARD THEMES
• Browse free and premium themes, sorted into categories and collections.
• See the preview and try the real keyboard before you apply a theme.
• A downloaded theme applies in one tap and also works without the Internet.
• New themes can reach the catalog without an app update.

KEYZAVIA STUDIO: A KEYBOARD WITH YOUR PHOTOS
• Start from a photo, a color or a gradient.
• Crop your photo, then adjust the brightness, colors, key shape and transparency, borders, font, sounds and vibration.
• Every change shows at once on the real keyboard, which you can try.
• Your photos stay on your phone: they are never sent anywhere.

TYPE WITH EASE
• French (AZERTY), English and Italian (QWERTY) keyboards.
• Suggestions and autocorrect computed on your phone.
• The keyboard learns your words. You can turn learning off and erase everything.
• Adjustable keyboard height, sounds and vibration.
• Portrait or landscape, online or offline.

EMOJIS, STICKERS AND STYLED TEXT
• Emojis by category, with skin tones, search, favorites and recents.
• Sticker packs: a sticker goes straight into apps that accept images, otherwise through sharing.
• "Aa" styled text (bold, italic, bubbles…) made of Unicode characters: some apps may not show it well.
• Key fonts change how your keyboard looks, not the font of other apps.

YOUR PRIVACY FIRST
• The keyboard never connects to the Internet.
• It never keeps your messages, passwords or clipboard. Only the words it learns and your recent emojis and stickers stay on your phone, and you can erase them.
• In a password field, it suggests nothing and learns nothing.
• Android shows the same warning for every keyboard you add. Keyzavia does not collect what you type.
• No account needed. An optional account, with a code sent by e-mail, brings your favorites and settings to another phone.
• Detailed usage statistics: only with your consent, from age 18.

FREE, WITH OPTIONS
• The app is free and shows ads, never in the keyboard.
• Buy a theme or a pack once: it stays yours.
• Some premium themes unlock for 24 hours after a video you choose to watch.
• The "Remove ads" purchase removes them for good.
• Keyzavia Plus is a monthly subscription: content marked "Included in Keyzavia Plus", no ads and an unlimited Studio. It renews automatically and you can cancel anytime in Google Play.

Keyzavia is meant for people aged 13 and over.
Privacy policy: https://keyzavia.kelenix.com/privacy.html
```

### 3.3 Italien (`it-IT`) — 2 886 caractères

```text
La tua tastiera. Il tuo stile. Keyzavia sostituisce la tastiera del tuo telefono Android con una tastiera personalizzata: temi, foto, font dei tasti, suoni, emoji e sticker. Ciò che scrivi resta sul tuo telefono.

TEMI PER LA TASTIERA
• Sfoglia temi gratuiti e premium, divisi per categorie e collezioni.
• Guarda l'anteprima e prova la vera tastiera prima di applicare un tema.
• Un tema scaricato si applica con un tocco e funziona anche senza Internet.
• Nuovi temi possono arrivare nel catalogo senza aggiornare l'app.

KEYZAVIA STUDIO: LA TASTIERA CON LE TUE FOTO
• Parti da una foto, da un colore o da una sfumatura.
• Ritaglia la foto, poi regola luminosità, colori, forma e trasparenza dei tasti, bordi, font, suoni e vibrazione.
• Ogni modifica si vede subito sulla vera tastiera, che puoi provare.
• Le tue foto restano sul telefono: non vengono inviate da nessuna parte.

SCRIVI CON FACILITÀ
• Tastiere francese (AZERTY), inglese e italiana (QWERTY).
• Suggerimenti e correzione automatica calcolati sul telefono.
• La tastiera impara le tue parole. Puoi disattivare l'apprendimento e cancellare tutto.
• Altezza della tastiera, suoni e vibrazione regolabili.
• In verticale o in orizzontale, online o offline.

EMOJI, STICKER E TESTO STILIZZATO
• Emoji per categoria, con toni della pelle, ricerca, preferiti e recenti.
• Pacchetti di sticker: lo sticker entra direttamente nelle app che accettano immagini, altrimenti passa dalla condivisione.
• Testo stilizzato «Aa» (grassetto, corsivo, bolle…) fatto di caratteri Unicode: alcune app potrebbero mostrarlo male.
• I font dei tasti cambiano l'aspetto della tastiera, non il font delle altre app.

PRIMA LA TUA PRIVACY
• La tastiera non si collega mai a Internet.
• Non conserva i tuoi messaggi, le password né gli appunti. Solo le parole che impara e le tue emoji e i tuoi sticker recenti restano sul telefono, e puoi cancellarli.
• In un campo password non suggerisce e non impara nulla.
• Android mostra lo stesso avviso per ogni tastiera aggiunta. Keyzavia non raccoglie ciò che scrivi.
• Nessun account obbligatorio. Un account facoltativo, con un codice ricevuto per e-mail, porta preferiti e impostazioni su un altro telefono.
• Statistiche d'uso dettagliate: solo con il tuo consenso, dai 18 anni.

GRATIS, CON OPZIONI
• L'app è gratuita e mostra pubblicità, mai nella tastiera.
• Acquista un tema o un pacchetto una volta: resta tuo.
• Alcuni temi premium si sbloccano per 24 ore dopo un video che scegli di guardare.
• L'acquisto «Rimuovi la pubblicità» la elimina per sempre.
• Keyzavia Plus è un abbonamento mensile: i contenuti con la scritta «Incluso in Keyzavia Plus», nessuna pubblicità e lo Studio senza limiti. Si rinnova automaticamente e puoi annullarlo quando vuoi su Google Play.

Keyzavia è pensata per le persone dai 13 anni in su.
Informativa sulla privacy: https://keyzavia.kelenix.com/privacy.html
```

### 3.4 Trois phrases à vérifier juste avant l'envoi

Elles sont vraies dans le code, mais dépendent de la production :

| Phrase | Vraie seulement si… | Sinon |
|---|---|---|
| « Un compte facultatif, avec un code reçu par e-mail… » | l'envoi d'e-mails marche en production (tâche manuelle 10) | retirer la phrase tant que les codes ne partent pas |
| « …pendant 24 heures après une vidéo… » | le réglage `rewards.durationHours` du back-office vaut toujours 24 | mettre la durée réelle |
| « Parcours des thèmes gratuits et premium… » | le catalogue de lancement est publié (fait, ADR-061) | — |

## 4. Référencement (ASO), catégorie et coordonnées

### 4.1 Mots-clés visés

Google Play n'a pas de champ « mots-clés » : il lit le nom, la description courte et la
description complète. Les mots ci-dessous y sont placés **dans des phrases**, jamais en liste
(règle de Google contre le bourrage de mots-clés).

| Langue | Mots-clés principaux | Où ils apparaissent | Mots-clés secondaires |
|---|---|---|---|
| FR | clavier, thèmes de clavier, clavier personnalisé | nom, description courte, 1ʳᵉ phrase | clavier photo, emojis, stickers, police des touches, AZERTY, clavier français, vie privée |
| EN | keyboard, keyboard themes, custom keyboard | nom, description courte, 1ʳᵉ phrase | photo keyboard, emoji, stickers, key fonts, styled text, privacy |
| IT | tastiera, temi per tastiera, tastiera personalizzata | nom, description courte, 1ʳᵉ phrase | tastiera con foto, emoji, sticker, font, tastiera italiana, privacy |

Angle de différenciation choisi : la **vie privée** (le clavier n'a pas accès à Internet), qui
est vérifiable dans le code (`PrivacyTest`), et la **création à partir de ses photos**.

### 4.2 Catégorie et tags

- Type : **Application** (pas un jeu).
- Catégorie : **Personnalisation**.
- Tags (enregistrés le 2026-12-11) : **Tastiera, Tema, Emoji, Emoticon, Personalizzazione**
  (noms italiens de la Play Console : clavier, thème, emoji, émoticône, personnalisation). La
  liste de Google n'a pas de tag « Sticker ».

### 4.3 Coordonnées (Paramètres de la fiche › Coordonnées)

| Champ | Valeur |
|---|---|
| Adresse e-mail | `lionelkelenix@gmail.com` (choisie par l'utilisateur le 2026-12-11, tâche manuelle 11) ; la même que dans `web/public/privacy.html` |
| Site web | `https://keyzavia.kelenix.com` (page d'accueil `web/public/index.html`) |
| Téléphone | facultatif ; voir la déclaration de commerçant dans `checklist.md` |
| Politique de confidentialité | `https://keyzavia.kelenix.com/privacy.html` (fichier `web/public/privacy.html`) |
| Suppression du compte (formulaire « Sécurité des données ») | `https://keyzavia.kelenix.com/delete-account.html` (fichier `web/public/delete-account.html`) |

Les deux pages existent bien dans `web/public` sous ces noms. Elles doivent répondre en HTTPS
avant l'envoi (tâche manuelle 15).

## 5. Visuels requis

L'icône et l'image de présentation sont produites par un autre rôle dans `docs/store/visuels/`.
Ce fichier ne fait que les nommer.

| Visuel | Fichier | Format exigé par Google |
|---|---|---|
| Icône de l'app | `docs/store/visuels/icone-512.png` | 512 × 512 px, PNG 32 bits (transparence permise), 1 Mo au plus |
| Image de présentation | `docs/store/visuels/presentation-1024x500.png` | 1 024 × 500 px, PNG 24 bits **sans transparence** ou JPEG |
| Captures d'écran du téléphone | `docs/store/visuels/captures/` | au moins 2 (8 au plus), PNG ou JPEG sans transparence, format portrait **9:16**, conseillé **1 080 × 1 920 px** |

Google met plus volontiers en avant les apps qui ont au moins 4 captures d'au moins 1 080 px.
Les captures peuvent changer selon la langue : un sous-dossier par langue.

### 5.1 Captures proposées

**Captures en français** (900 × 1 600, JPEG, dans `visuels/captures/fr/`), fournies par
l'utilisateur le 2026-12-11 : ce sont des captures de l'app, mises en forme et améliorées avec
l'IA (titre, cadre de téléphone, fond). La Play Console le déclare donc (« visuels créés ou
modifiés avec l'IA »). Elles servent pour les trois langues tant qu'il n'y a pas de version
anglaise et italienne.

| Fichier (dans `captures/fr/`) | Titre | Ce qu'on voit |
|---|---|---|
| `01-explorer.jpg` | Explore les thèmes | Explorer : recherche, filtres et thèmes du catalogue |
| `02-mes-themes.jpg` | Retrouve tes thèmes | Mes thèmes : les thèmes inclus |
| `03-fond.jpg` | Choisis ton fond | Studio, onglet Fond : photo, couleur ou dégradé |
| `04-touches.jpg` | Personnalise tes touches | Studio, onglet Touches : forme, transparence, bordure, ombre |
| `05-police.jpg` | Choisis ta police | Studio, onglet Police |
| `06-reglages.jpg` | Gère tes réglages | Profil : Keyzavia Plus, compte, clavier, achats, confidentialité |

À corriger à la prochaine version des visuels : dans `05-police.jpg`, l'onglet est écrit
« Policé » au lieu de « Police » (défaut de la retouche).

### 5.2 Règles pour les captures

- Montrer la vraie app, avec le catalogue de lancement (ADR-061).
- Aucune publicité de test visible (mention « Test Ad ») : faire les captures avec l'achat
  « Supprimer les publicités » ou sur des écrans sans emplacement publicitaire.
- Pour le Studio, une photo dont tu as les droits, sans visage d'une autre personne.
- Montrer le clavier dans le champ d'essai de l'app plutôt que dans une messagerie d'une autre
  marque.
- Pas de prix, pas de « n° 1 », pas de « meilleur », pas d'appel du type « Télécharge vite ».

## 6. Ce qu'il ne faut pas écrire dans la fiche

Règles de Google sur les métadonnées : pas d'emoji ni de majuscules partout dans le nom, pas de
classement (« n° 1 », « meilleur »), pas de prix ni de promotion dans le nom, pas de faux avis,
pas de liste de mots-clés, pas de noms d'autres apps ou marques pour attirer des recherches.

Fonctions **absentes** de la version 1.0.0, à ne jamais citer :

- connexion avec Google (en attente de la tâche manuelle 7, ADR-052) ;
- abonnement hebdomadaire ou annuel, essai gratuit (seule l'offre mensuelle existe, ADR-048) ;
- autres langues de clavier que le français, l'anglais et l'italien ;
- génération de thèmes par IA, saisie vocale, traduction, stickers animés (hors MVP, INTAKE §26) ;
- version iPhone ;
- changement de la police des autres applications (impossible sur Android, ADR-036) ;
- mode une main, rangée de chiffres permanente : ces réglages ne figurent pas dans les réglages
  synchronisés du clavier (`private.is_keyboard_settings`) ;
- un nombre de thèmes, de polices ou de stickers : le catalogue définitif n'est pas encore publié.

## 7. D'où vient chaque affirmation

| Affirmation de la fiche | Preuve dans le dépôt |
|---|---|
| Clavier sans Internet, sans journal, sans presse-papiers | `docs/keyboard.md` § Confidentialité ; `PrivacyTest.kt` ; manifeste du module clavier (seule permission : `VIBRATE`) |
| Rien proposé ni appris dans un mot de passe ; rien appris en navigation privée | `docs/keyboard.md` (`IME_FLAG_NO_PERSONALIZED_LEARNING`) ; texte `faqPrivacyA` de l'app |
| Mots appris et récents effaçables | `forgetWords` dans Profil › Confidentialité et Profil › Clavier (ADR-034) |
| Photos du Studio jamais envoyées | ADR-038 (sélecteur de photos sans permission, `allowBackup="false"`) |
| Aperçu et essai du vrai clavier | ADR-029, ADR-038 |
| Thèmes ajoutés sans mise à jour | INTAKE §8.3, ADR-041 (back-office) |
| AZERTY, QWERTY, suggestions et correction locales | INTAKE §6.2, ADR-020 |
| Portrait et paysage, hauteur réglable | `docs/keyboard.md` (hauteur de 80 % à 130 %) |
| Tons de peau, recherche, favoris, récents | ADR-033, ADR-034 |
| Sticker inséré ou partagé | ADR-035 |
| Texte stylisé et ses limites ; police des touches seulement | ADR-036 |
| Compte facultatif par code e-mail ; favoris et réglages synchronisés | ADR-052, ADR-055 |
| Statistiques détaillées seulement pour un adulte qui accepte | ADR-024, ADR-053 (`record_events`) |
| Publicités jamais dans le clavier ; aucune avec Plus ou « Supprimer les publicités » | ADR-047 |
| Achat définitif conservé ; vidéo récompensée 24 h | INTAKE §12.3, ADR-046, ADR-048 |
| Contenu de Keyzavia Plus (« Inclus dans Keyzavia Plus ») | ADR-050 ; `content-download` (Plus ouvre les contenus `premium`, pas ceux vendus seulement à l'unité) |
| Renouvellement automatique, résiliation dans Google Play | ADR-050 |
| 13 ans et plus | ADR-015 ; `privacy.html` § 7 |
