# Licences des ressources tierces

Toutes les ressources visuelles et sonores de Keyzavia (logo, thèmes, stickers, sons) sont
**originales** et générées par les scripts de `infrastructure/scripts/` (ADR-014). Ressources
tierces :

| Ressource | Usage | Licence | Source | Texte de licence |
|---|---|---|---|---|
| Inter | Police de l'interface et du clavier | SIL Open Font License 1.1 | github.com/google/fonts (ofl/inter) | `mobile/assets/fonts/Inter-OFL.txt` |
| Plus Jakarta Sans | Titres et logo | SIL Open Font License 1.1 | github.com/google/fonts (ofl/plusjakartasans) | `mobile/assets/fonts/PlusJakartaSans-OFL.txt` |
| Comfortaa | Police du catalogue (gratuite) | SIL Open Font License 1.1 | github.com/google/fonts (ofl/comfortaa) | `assets/fonts/catalog/Comfortaa-OFL.txt` |
| Orbitron | Police du catalogue (premium) | SIL Open Font License 1.1 | github.com/google/fonts (ofl/orbitron) | `assets/fonts/catalog/Orbitron-OFL.txt` |
| Playfair Display | Police du catalogue (premium) | SIL Open Font License 1.1 | github.com/google/fonts (ofl/playfairdisplay) | `assets/fonts/catalog/PlayfairDisplay-OFL.txt` |
| Pacifico | Police du catalogue (premium) et stickers « mots » | SIL Open Font License 1.1 | github.com/google/fonts (ofl/pacifico) | `assets/fonts/catalog/Pacifico-OFL.txt` |
| Données emoji (liste, catégories, noms et mots-clés fr/en/it) | Panneau emoji de l'app et du clavier | Unicode License v3 | `emoji-test.txt` d'Unicode 17.0 et annotations CLDR 49, versions figées dans `infrastructure/scripts/emoji/build-emoji.mjs` | `mobile/assets/emoji/LICENSE.txt` |
| Dictionnaires anglais, français, italien | Suggestions et correction du clavier (sur l'appareil) | Apache License 2.0 | AOSP LatinIME `dictionaries/*.combined.gz`, commit figé dans `infrastructure/scripts/dictionaries/build-dictionaries.mjs` | `mobile/android/keyboard/src/main/assets/keyboard/dictionaries/NOTICE.txt` |

Les dictionnaires sont convertis (mot, fréquence) par `npm run dictionaries` : chaque fichier
l'indique dans son en-tête, comme l'exige l'Apache 2.0 pour un fichier modifié. Leur avis
(NOTICE) mentionne « Dictionaries © Lexiteria LLC, used by permission » ; il est livré avec
l'application et repris dans l'écran « À propos ».

Inter et Plus Jakarta Sans, embarquées dans l'app, sont réduites aux alphabets latins (fontTools)
et instanciées en graisses statiques : l'OFL l'autorise, ces polices n'ayant pas de nom réservé.
Les polices du catalogue sont livrées **sans modification** (ADR-018) : Comfortaa, Orbitron et
Playfair Display déclarent des noms réservés.

L'OFL interdit de vendre une police seule : les polices premium ne sont donc pas vendues à
l'unité, elles sont incluses dans Keyzavia Plus (offre logicielle). Le texte de licence de chaque
police est affiché dans l'écran « À propos » de l'application.

Les bibliothèques logicielles (packages Dart, npm, Gradle) sont listées avec leur licence dans
l'écran « À propos » de l'application (`showLicensePage`).

Écran « Profil › À propos › Licences open source » (fait en Inc-4) : Flutter y liste seul les
packages Dart et le moteur Flutter. `mobile/lib/features/about/licenses.dart` y ajoute ce qu'il ne
voit pas : Inter et Plus Jakarta Sans, les polices du catalogue Comfortaa, Orbitron, Playfair
Display et Pacifico (texte OFL, copié dans `mobile/assets/fonts/`), les données emoji (licence
Unicode), les dictionnaires du clavier (avis et licence Apache 2.0 lus dans l'APK) et les
bibliothèques Android du clavier (AndroidX Core, AndroidX CustomView, Kotlin Standard Library).
Les emojis eux-mêmes sont dessinés par la police du téléphone : aucune image d'emoji n'est livrée.
