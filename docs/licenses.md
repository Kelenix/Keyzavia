# Licences des ressources tierces

Toutes les ressources visuelles de Keyzavia (logo, thèmes, stickers, sons) sont **originales** et
générées par les scripts de `infrastructure/scripts/` (ADR-014). Ressources tierces embarquées :

| Ressource | Usage | Licence | Source | Texte de licence |
|---|---|---|---|---|
| Inter | Police de l'interface | SIL Open Font License 1.1 | github.com/google/fonts (ofl/inter) | `mobile/assets/fonts/Inter-OFL.txt` |
| Plus Jakarta Sans | Titres et logo | SIL Open Font License 1.1 | github.com/google/fonts (ofl/plusjakartasans) | `mobile/assets/fonts/PlusJakartaSans-OFL.txt` |

Les polices sont réduites aux alphabets latins (fontTools) et instanciées en graisses statiques ;
l'OFL l'autorise tant que le nom réservé n'est pas revendiqué comme police d'origine.

Les bibliothèques logicielles (packages Dart, npm, Gradle) sont listées avec leur licence dans
l'écran « À propos » de l'application (`showLicensePage`).
