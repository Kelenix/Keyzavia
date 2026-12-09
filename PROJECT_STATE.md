# État du projet — PROJECT_STATE

> Mis à jour par Claude à la fin de chaque phase / incrément. Permet de **reprendre** le
> travail à tout moment, même dans une nouvelle session. Toujours lire ce fichier avant d'agir.

## Snapshot

- **Phase courante** : 4 — Implémentation (mode AUTONOME)
- **Dernière mise à jour** : 2026-12-09
- **Santé** : 🟢 OK
- **Prochaine action** : Inc-2 (Docker, modèle de données, données de démonstration).

## Avancement par phase

| Phase | État | Notes |
|-------|------|-------|
| 0 — Cadrage & intake        | ✅ fait | Plan validé le 2026-12-09 (AUTONOME) |
| 1 — Définition produit      | ⬜ à faire | User stories écrites au début de chaque incrément |
| 2 — Planification           | ⬜ à faire | Backlog = incréments ci-dessous |
| 3 — Architecture & design   | ⬜ à faire | |
| 4 — Implémentation          | 🔄 en cours | Incréments ci-dessous |
| 5 — Qualité & performance   | ⬜ à faire | |
| 6 — Publication (stores)    | ⬜ à faire | |
| 7 — Documentation           | ⬜ à faire | |
| 8 — Maintenance             | ⬜ à faire | |

> États : ⬜ à faire · 🔄 en cours · ✅ fait · ⏸️ en attente (raison)

## Backlog incréments (incrément vertical = livrable)

| ID | Incrément | Exigence liée (INTAKE) | Taille | État |
|----|-----------|------------------------|--------|------|
| Inc-0 | Cadrage et plan | §31 | S | ✅ |
| Inc-1 | Fondations et brand kit | §2, §21, §28 ph. 1-2 | M | ✅ |
| Inc-2 | Docker, modèle de données, données de démo | §16, §20, §22 | L | ⬜ |
| Inc-3 | Clavier système Android | §6, §18, §19 | XL | ⬜ |
| Inc-4 | Onboarding et navigation | §7, §11 | L | ⬜ |
| Inc-5 | Catalogue et thèmes | §8, §11, §18 | L | ⬜ |
| Inc-6 | Emojis, stickers, polices, sons | §10 | L | ⬜ |
| Inc-7 | Keyzavia Studio | §9 | L | ⬜ |
| Inc-8 | Back-office | §15 | L | ⬜ |
| Inc-9 | Publicités et achats | §12.2, §13, §14 | XL | ⬜ |
| Inc-10 | Abonnement Keyzavia Plus | §12.3 | L | ⬜ |
| Inc-11 | Sécurité, statistiques, compte, notifications | §5, §19, §23 | L | ⬜ |
| Inc-12 | Tests et optimisation | §24, §25 | L | ⬜ |
| Inc-13 | Préparation Google Play | §19, §29 | M | ⬜ |

## Décisions ouvertes / questions à l'utilisateur

- [x] Validation du plan et des hypothèses H1-H19
- [x] Q1 — Identifiant d'application : `com.keyzavia.app` (ADR-013)
- [x] Q2 — Visuels générés par code (ADR-014)
- [x] Q3 — Public 13+ avec tranche d'âge à l'onboarding (ADR-015)
- [ ] Q4 — Hébergement de production (à trancher avant l'Inc-13)
- [ ] Q5 — Responsable de traitement, e-mail de contact, domaine (avant l'Inc-11)

## Blocages

- Aucun. Outils présents : Flutter 3.41.7, Docker 29.10.1, Java 17, Node 24, Supabase CLI 2.121,
  SDK Android (API 31 à 36.1) avec émulateur. `adb` n'est pas dans le PATH (non bloquant).

## Tâches manuelles utilisateur en attente

- voir `docs/manual-tasks.md`

## Journal de session (résumé court, le plus récent en haut)

- 2026-12-09 — Inc-1 livré : dépôt Git, brand kit (logo 6 variantes, icône adaptative + thématique, splash natif), app Flutter (variantes dev/prod, FR/EN/IT, thème clair/sombre, 5 onglets), CI. Vérifié : analyze OK, 2 tests verts, APK dev lancé sur l'émulateur Keyzavia_Pixel.
- 2026-12-09 — Lecture de l'INTAKE et des références visuelles ; plan de réalisation, ADR-002 à
  ADR-012 (proposés), tâches manuelles et état initialisés.
