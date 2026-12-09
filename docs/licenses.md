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
