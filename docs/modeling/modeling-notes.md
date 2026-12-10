# Notes de conception — ZakFit

Ce qui n'a pas sa place dans les documents Merise (dictionnaire, MCD, MLD, MPD) : versions et choix de conception. Source du contenu : `conceptual-data-model.mcd`.

## Données présentes dès le départ, utilisées plus tard
| Donnée | Entité | Utilisée en | Usage |
|---|---|---|---|
| `met` | activity_types | V2 | calcul automatique des calories brûlées |
| `barcode` | foods | V2 | scan d'un code-barres, import Open Food Facts |
| `target_date` | goals | V2 | date visée pour le poids |

`target_weight_kg` (goals) sert dès la V1 : le poids visé se saisit à l'inscription.

## Choix de conception (07/12/2026)
- **Pas de table de suivi du jour** : les totaux par jour et par semaine (kcal, macros, séances, calories brûlées, minutes actives) se calculent par requête à partir de meals et activities. L'objectif qui s'applique un jour donné est le dernier dont `start_date` est antérieure ou égale à ce jour.
- **Conversion par unité calculée** : l'apport d'une quantité vaut `valeur_100g × quantity × grams_per_unit / 100` (`grams_per_unit` de la mesure choisie). Les valeurs par unité ne sont pas stockées.
- **Mesures d'aliment** : food_measures porte le poids d'une unité pour un aliment. Une ligne de repas (Contain, table `meal_items`) pointe vers une mesure : elle remonte à l'aliment et à l'unité par elle.
- **Inscription** : le poids saisi crée la première pesée (weigh_ins) ; le poids visé crée le premier objectif (goals).
- **Aliments** : la base vient de Ciqual et d'Open Food Facts. Le lien avec un utilisateur n'existe que pour les aliments personnalisés (`source = custom`). `ciqual_code` et `barcode` sont uniques ; `name` est unique pour chaque créateur.
- **Repas** : un seul repas par utilisateur, par type et par jour, contrôlé par l'API : ajouter un aliment rejoint le repas de ce type ce jour-là, ou le crée. `date` garde l'heure.
- **Listes fixes** (meal_types, food_types, food_units, activity_types) : sans dates de création ni de modification. Les unités forment une liste exhaustive définie dès le départ ; l'utilisateur rattache une unité existante à son aliment, il n'en crée pas.
- **Clés anglaises dans les listes fixes et les valeurs prédéfinies** : la base stocke des clés (`breakfast`, `vegetables`, `slice`, `pilates`, `vegetarian`, `high_protein`…), que l'app traduit avec ses fichiers de langue (Localizable). Les noms des aliments, eux, restent en français (table Ciqual).
- **`quantity` reste dans `MealItem`** (table `meal_items`), pas dans `FoodMeasure` : une mesure est partagée par tous les repas, la quantité change à chaque repas. Les DTO de l'API peuvent aplatir mesure et quantité en un seul objet.
- **Régimes : deux propriétés de l'utilisateur**, plus de table `diets` :
  - `dietary_restriction` (obligatoire, `no_restriction` par défaut) : no_restriction, vegetarian, vegan, pescatarian, gluten_free, lactose_free ;
  - `nutrition_plan` (facultatif) : high_protein, low_carb, keto, low_fat, mediterranean, paleo.

  Un seul choix par groupe ; deux champs séparés dans le formulaire.
- **Noms** : entités et tables en minuscules partout dans la conception. `meal_order` plutôt que `order` ou `index`, qui sont des mots réservés en SQL. Table d'association `meal_items` (Contain). Le diagramme de classes suit les noms du code Swift : classes au singulier en PascalCase (`User`, `FoodMeasure`, `MealItem` pour l'association Contain), attributs en camelCase (`passwordHash`, `kcal100g`, `gramsPerUnit`) ; Fluent garde les noms de tables et de colonnes de la base.

## Notes du MPD (07/12/2026)
Ce que le script SQL (`pdm.sql`, `database/schema.sql`) ne dit pas, ou que la base ne peut pas contrôler.

### `database/schema.sql`
- **Contenu** : création de la base (`CREATE DATABASE` en utf8mb4, `USE zakfit`), dates en UTC (`SET time_zone = '+00:00'`, comme l'API), suppression des tables existantes, puis les tables et contraintes de `pdm.sql` recopiées à l'identique.
- **Lancement** : dans phpMyAdmin (onglet SQL) ou en ligne de commande, `mysql -u root < database/schema.sql`.
- **Relançable** : les tables existantes sont supprimées puis recréées, données comprises (`DROP TABLE IF EXISTS` dans l'ordre inverse des dépendances, clés étrangères désactivées le temps des suppressions).
- **Ne pas le lancer sur une base créée par les migrations Fluent** : on crée une base soit par les migrations (dev, tests), soit par `schema.sql` puis `seed.sql` (démo, jury).

### Côté base
- **Identifiants** : UUID en `VARBINARY(16)`, générés par l'API.
- **Dates** : `DATETIME` en UTC (`SET time_zone = '+00:00'` dans `schema.sql`), sérialisées en ISO 8601 par l'API. `created_at` et `updated_at` n'ont pas de valeur par défaut : l'API les remplit.
- **Base** : utf8mb4 (`utf8mb4_unicode_ci`), fixé par `CREATE DATABASE` dans `schema.sql`. Le moteur par défaut de MariaDB (InnoDB) crée tout seul un index sur chaque clé étrangère.
- **Unicité et casse** : la collation ignore la casse, donc « DEMO@zakfit.app » est refusé si « demo@zakfit.app » existe déjà.
- **Nom d'aliment unique par créateur** (`UNIQUE (user_id, name)`) : les aliments Ciqual et Open Food Facts n'ont pas de créateur (`user_id` vide). MariaDB ne compare pas les valeurs vides entre elles : la règle ne s'applique qu'aux aliments personnalisés.

### Règles contrôlées par l'API (et l'app)
- **E-mail en minuscules** : mis en minuscules par l'app et par l'API avant l'enregistrement.
- **Âge de 15 à 100 ans** (`birth_date`) : un `CHECK` ne peut pas lire la date du jour.
- **Pas de date dans le futur** : `weighed_at` (pesées) et `performed_at` (séances).
- **Un seul repas par utilisateur, par type et par jour** : un nouvel aliment rejoint le repas existant ; même aliment dans la même unité, les quantités s'additionnent.
- **« g » = 1 et « 100 g » = 100** : ces deux mesures sont créées par l'API pour chaque nouvel aliment.
- **Doublons** : l'API vérifie l'unicité avant d'insérer (e-mail, nom d'aliment…) pour renvoyer un message clair (409) ; la contrainte de la base reste le filet de sécurité.

### Suppressions (`ON DELETE`)
- **Supprimer un compte** efface ses données en cascade : repas et leur contenu, objectifs, pesées, séances et aliments personnalisés avec leurs mesures.
- **L'API supprime d'abord les repas de l'utilisateur, puis le compte, dans une même transaction.** Sinon la cascade vers ses aliments personnalisés bute sur `fk_meal_items_food_measures` (testé le 07/12 sur MariaDB 10.4).
- **Jamais supprimés** (`RESTRICT`) : les listes fixes (meal_types, food_types, food_units, activity_types), les aliments Ciqual et Open Food Facts, les mesures utilisées dans un repas.

## Données de démo (`database/seed.sql`)
- **Lancement** : après `schema.sql`, sur une base vide : `mysql -u root < database/seed.sql`. Les dates sont relatives au jour du lancement (`@today`), pour que les graphiques aient toujours des données récentes.
- **Comptes** (mot de passe commun : `ZakFit2026!`, stocké haché en bcrypt) :

  | Compte | E-mail | Rôle dans la démo |
  |---|---|---|
  | Kayla Stanford | kayla.stanford@zakfit.app | compte de démo : 4 semaines de repas, 14 séances, 9 pesées, 2 objectifs, 3 aliments personnalisés ; no_restriction + high_protein |
  | Sam Petit | sam.petit@zakfit.app | végétarien, une semaine de données ; a lui aussi un « Pancake maison » (nom unique par créateur) |
  | Léa Martin | lea.martin@zakfit.app | nouveau compte : profil vide, une seule pesée, aucun repas (écrans vides) |

- **Aliments** : 46 aliments de la table Ciqual 2020 de l'Anses (codes et valeurs pour 100 g réels ; copie archivée du fichier officiel, le site de l'Anses étant indisponible le 07/12/2026), plus 5 aliments personnalisés. Les `grams_per_unit` des unités propres (1 œuf = 55 g, 1 tranche de baguette = 40 g…) sont des valeurs courantes, pas des données Ciqual.
- **Listes fixes** : 4 types de repas, 24 familles d'aliments, 14 unités, 34 types d'activité (MET moyens du Compendium of Physical Activities).
- **Cas limites** : une journée sans saisie (J-9), un repas d'un seul aliment, un aliment au nom de 146 caractères, un compte sans profil.
