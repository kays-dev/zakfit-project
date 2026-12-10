# Modélisation

| Livrable | Fichier source | Export |
| --- | --- | --- |
| Dictionnaire des données | [`data-dictionary.drawio`](data-dictionary.drawio) | ![Dictionnaire des données](data-dictionary.png) |
| MCD | [`conceptual-data-model.drawio`](conceptual-data-model.drawio) | ![MCD](conceptual-data-model.png) |
| MLD | [`logical-data-model.drawio`](logical-data-model.drawio) | ![MLD](logical-data-model.png) |
| MPD | [`pdm.sql`](pdm.sql) (script de création des tables) | — |
| Diagramme de classes | [`class-diagram.drawio`](class-diagram.drawio) | ![Classes](class-diagram.png) |
| Diagramme de cas d'utilisation | [`use-case-diagram.drawio`](use-case-diagram.drawio) | ![Cas d'utilisation](use-case-diagram.png) |

Scripts exécutables : [`../../database/schema.sql`](../../database/schema.sql) (création complète de la base) et [`../../database/seed.sql`](../../database/seed.sql) (données de démo).

Notes de conception (versions, choix, règles contrôlées par l'API, comptes de démo) : [`modeling-notes.md`](modeling-notes.md).

## Features

Tirées des cas d'utilisation et du diagramme de classes.

| Version | Features |
| --- | --- |
| V1 (MVP) | F01 socle de l'API · F02 authentification JWT · F03 socle de l'app · F04 inscription · F05 connexion · F06 déconnexion · F07 profil · F08 mot de passe · F09 suppression du compte · F10 objectifs · F11 objectif calorique (BMR) · F12 recherche d'aliment · F13 aliment personnalisé · F14 ajout de repas · F15 modification de repas · F16 repas du jour · F17 ajout d'activité · F18 historique des activités · F19 tableau de bord · F20 historique |
| V2 | F21 calories estimées (MET) · F22 pesée · F23 évolution du poids · F24 scan de code-barres · F25 alertes et recommandations · F26 export · F27 notifications · F28 graphiques de performance · F29 copie d'un repas récent |
| V3 (hors projet) | F30 Docker · F31 CI GitHub Actions · F32 journalisation |
