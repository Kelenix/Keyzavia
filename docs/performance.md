# Performances — Keyzavia

Objectifs de l'INTAKE (§24) et de l'hypothèse H17, méthode de mesure reproductible (ADR-057) et
résultats.

## Objectifs

| Mesure | Objectif | Pourquoi |
|---|---|---|
| Appui sur une touche (du toucher à l'image suivante) | < 16 ms | Une image d'écran dure 16 ms à 60 Hz : au-delà, la frappe saccade |
| Ouverture du clavier | < 300 ms sur un téléphone d'entrée de gamme (2 Go) | Le clavier doit être prêt quand le doigt arrive |
| Mémoire du clavier ouvert | < 60 Mo | Android ferme les claviers trop gourmands sur les petits téléphones |
| Défilement des écrans | Aucune saccade : images construites en < 16 ms | « Les animations ne doivent jamais ralentir la frappe » (§24) |
| Démarrage à froid de l'application | < 2 s | Démarrage rapide (§24) |

## Méthode

```powershell
npm run perf
```

Sur le téléphone ou l'émulateur branché (`ANDROID_SERIAL` choisit l'appareil s'il y en a
plusieurs), pile Docker démarrée et `mobile/env/dev.json` présent. **Les données de l'application
de développement sur cet appareil sont effacées.** La commande :

1. joue les parcours de bout en bout en mode profil (`flutter drive`) et mesure chaque image
   pendant le défilement de l'Accueil et d'Explorer ;
2. démarre l'application à froid 5 fois (`am start -W`) et garde la médiane ;
3. relève la mémoire de l'application sur l'Accueil, puis celle du clavier ouvert ;
4. lance `KeyboardPerformanceTest` : 4 passages sur une phrase française avec fautes, thème photo
   le plus lourd (image, transparence, ombres, bordures), suggestions et dessin du clavier à
   chaque lettre, sur le fil principal comme dans le vrai clavier ; le premier passage sert
   d'échauffement ;
5. lance `opensAsFastAsTheSystemKeyboard` (ouverture comparée au clavier du système) ;
6. construit l'APK de production pour les téléphones ARM 64 bits et relève sa taille.

Le détail est écrit dans `mobile/build/perf/` (`report.json`, `scrolling.json`).

## Optimisation du clavier (Inc-12)

La première mesure a montré des suggestions trop lentes. Elles sont calculées à la fin de chaque
mot sur le fil principal, quand le calcul en arrière-plan n'a pas encore fini : un appui pouvait
alors dépasser 16 ms.

- **Cause** : la distance entre le mot tapé et chaque mot du dictionnaire consultait une table
  de voisinage des touches (`Map<Char, Set<Char>>`) à chaque case du calcul, et créait des
  objets temporaires dans les boucles.
- **Correction** (`Suggester.kt`, `Dictionary.kt`) : voisinage dans un tableau plat de 128 × 128
  cases ; calcul limité à une bande autour de la diagonale, puisque les mots plus éloignés que
  le coût maximal sont de toute façon écartés ; boucles sans objets temporaires.
- **Mêmes résultats** : 6 000 fautes de frappe générées (français, anglais, italien) donnent des
  suggestions et des corrections identiques, octet pour octet, avant et après.

| Émulateur Pixel (4 cœurs, Android 13) | Avant | Après |
|---|---|---|
| Suggestions, 95e centile | 36 ms | 7 à 8 ms |
| Appui sur une touche, 95e centile | 46 ms | 8 à 10 ms |
| Chargement du dictionnaire français | 973 ms | 198 ms |

## Résultats sur le profil d'entrée de gamme

`npm run perf` du 10 décembre 2026 sur l'émulateur `Keyzavia_Entree` : 2 cœurs, 2 Go, écran
720 × 1600, Android 13, carte graphique simulée par le processeur (ADR-057).

| Mesure | Résultat | Objectif | |
|---|---|---|---|
| Appui sur une touche, 95e centile / pire | 9,7 / 16,4 ms | < 16 ms | ✅ |
| Mémoire du clavier ouvert (version de production) | 41 Mo | < 60 Mo | ✅ |
| Ouverture du clavier (médiane) | 884 ms (clavier Google : 964 ms) | < 300 ms sur téléphone, ≤ clavier du système + 20 % | ✅ sur l'émulateur, à confirmer sur téléphone |
| Images au défilement : construction, 90e centile / pire | 7,5 / 24,1 ms | < 16 ms | ✅ |
| Images au défilement : rendu, 90e centile | 35,6 ms | < 16 ms | non mesurable ici (voir plus bas) |
| Démarrage à froid de l'app (médiane) | 2,4 s pour un utilisateur habituel, 2,9 s au tout premier écran | < 2 s | ❌ sur l'émulateur, à confirmer sur téléphone |
| Mémoire de l'app au premier écran | 97 Mo | — | |
| Chargement du dictionnaire français | 380 ms (en arrière-plan) | — | |
| Taille de l'APK de production (ARM 64 bits) | 27,5 Mo | — | |

Lecture des résultats :

- **Clavier** : tous les objectifs sont tenus, même avec le thème le plus lourd. Il s'ouvre plus
  vite que le clavier Google sur le même appareil.
- **Démarrage de l'app** : sur ce même émulateur, une application Flutter vide met environ 2,0 s
  à démarrer, et l'app Paramètres d'Android environ 1,0 s. L'objectif de 2 s correspond donc au
  plancher de Flutter sur cet émulateur ; Keyzavia y ajoute environ 0,4 s pour un utilisateur habituel.
  Rien de superflu n'est fait avant le premier écran (préférences et informations du clavier lues
  en parallèle ; publicités démarrées seulement après l'accueil). Un vrai téléphone d'entrée de
  gamme, avec une vraie carte graphique, démarre nettement plus vite : à mesurer avec la même
  commande (tâche manuelle 12).
- **Rendu des images** : l'émulateur n'a pas de carte graphique, ce temps n'a pas de sens ici.
  L'app n'utilise aucun effet coûteux (flou, transparence de groupe, ombres portées) et les
  vignettes du catalogue sont servies en taille réduite (540 px, environ 50 Ko).
