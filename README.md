# ZakFit

App iPhone de suivi nutritionnel et sportif : repas, activités et objectifs centralisés sur un serveur, avec des graphiques et une authentification JWT.

[![Teaser de ZakFit : inscription, objectifs, recherche d'aliment, ajout d'une séance](docs/assets/teaser.gif)](https://youtu.be/AuURyPqe2uM)

Démo complète en vidéo : https://youtu.be/AuURyPqe2uM (chapitres dans [`docs/demo.md`](docs/demo.md)).

Documentation de l'API (Swagger), consultable sans rien installer : [ouvrir dans Swagger Editor](https://editor.swagger.io/?url=https://raw.githubusercontent.com/kays-dev/zakfit-project/develop/api/openapi.yaml) · source : [`api/openapi.yaml`](api/openapi.yaml).

ECF du titre CDA (Advanced Apple Foundation Program, Simplon), projet individuel.
Durée : 3 semaines · rendu le **11/12/2026**.

## État du rendu

> **Le développement n'est pas terminé : le code se trouve sur la branche [`develop`](../../tree/develop).**
> `main` ne recevra que la V1 complète, une fois toutes ses fonctionnalités développées et testées.

Livré :
- Conception complète : dictionnaire des données, MCD, MLD, MPD, diagrammes de classes et de cas d'utilisation, scripts SQL (création + données de démo).
- Design system et maquettes Figma (exports dans [`docs/design/`](docs/design/)).
- API documentée (Swagger) et app iPhone, sur `develop` :

| Écran | Livré | À venir |
| --- | --- | --- |
| Connexion / inscription | inscription (profil en 5 étapes), connexion, session gardée 30 jours, vérifiée au lancement | — |
| Objectifs et paramètres | profil, objectifs calories / macros / activité, mot de passe, déconnexion, suppression du compte | calcul automatique de l'objectif calorique (BMR) |
| Suivi des activités | ajout d'une séance (sport, durée, calories) | historique filtrable et triable |
| Suivi des repas | recherche d'aliments (Ciqual + mes aliments) | ajout d'un repas avec quantité, aliment personnalisé, repas du jour avec totaux |
| Tableau de bord | — | calories du jour, activités, graphiques |

Tests : 55 tests d'API (dont, pour chaque route protégée : sans jeton, jeton expiré, ressource d'un autre utilisateur), tests unitaires et d'interface de l'app.

Démo : déroulé chapitré dans [`docs/demo.md`](docs/demo.md).

## Avant de commencer

Lire dans cet ordre :

1. [`docs/modeling/`](docs/modeling/) : dictionnaire des données, MCD, MLD, MPD, diagrammes UML, liste des fonctionnalités par version
2. [`docs/design/`](docs/design/) : design system et maquettes
3. [`database/`](database/) : script de création de la base et données de démo

## Stack

| Couche | Techno |
| --- | --- |
| App | SwiftUI, MVVM, Swift Charts (iPhone) |
| API | Vapor 4, Fluent (doc Swagger : http://localhost:8080/docs) |
| Base de données | MariaDB 10.4 (XAMPP) |
| Authentification | JWT (30 jours), mots de passe en bcrypt |
| Conception | Merise (DD, MCD, MLD, MPD), UML (classes, cas d'utilisation), Figma |
| Tests | Swift Testing + VaporTesting (API), Swift Testing (app) |

## Structure du dépôt

```
zakfit-project/
├── README.md
├── docs/
│   ├── modeling/
│   └── design/
├── database/          # schema.sql + seed.sql
├── api/               # API Vapor
└── ios/               # app SwiftUI
```

## Lancer le projet

Prérequis : macOS, Xcode 27, Swift 6.4, Vapor toolbox, XAMPP (MariaDB démarré).

```bash
# 1. Base de données
/Applications/XAMPP/xamppfiles/bin/mysql -u root < database/schema.sql
/Applications/XAMPP/xamppfiles/bin/mysql -u root < database/seed.sql
# 2. API
cp api/.env.example api/.env     # renseigner JWT_SECRET
cd api && swift run api serve    # http://localhost:8080
# 3. App
open ios/ZakFit/ZakFit.xcodeproj       # lancer sur un simulateur iPhone sous iOS 26 ou plus (⌘R)
```

L'app iOS ne se compile que sur Mac (Xcode) ; l'API et la base peuvent aussi tourner sous Linux.

### API

- Lancer l'API depuis le dossier `api/` : la documentation et `Public/` y sont lus.
- Documentation interactive (Swagger UI) : http://localhost:8080/docs, avec le bouton « Try it out » pour appeler chaque route. Le fichier lu par Swagger UI : http://localhost:8080/openapi.yaml. Sans lancer l'API, coller `api/openapi.yaml` dans https://editor.swagger.io.
- Santé de l'API et de la base : `GET /health`.
- Routes : celles de l'app sont sous `/main/` (communes à tous les clients) et `/iosapp/` (propres à l'app iPhone) ; `/health`, `/docs` et `/openapi.yaml` restent à la racine.
- Les dates sont en UTC au format ISO 8601 ; les fractions de seconde sont acceptées en entrée.
- Tests : créer une fois la base de test, puis lancer la suite depuis `api/`. Les tests partent d'une base de test vide : si les données de démo y sont chargées (tests d'interface, partie App), les retirer avant avec `swift run api migrate --revert --env testing -y`.

```bash
/Applications/XAMPP/xamppfiles/bin/mysql -u root -e "CREATE DATABASE IF NOT EXISTS zakfit_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
cd api && swift test
```

### App

- Tests unitaires (ViewModels, services, client HTTP) : ⌘U dans Xcode, ou depuis `ios/ZakFit/` :

```bash
xcodebuild test -project ZakFit.xcodeproj -scheme ZakFit -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:ZakFitTests
```

- Tests d'interface (`ZakFitUITests`) : ils ouvrent l'app déjà connectée avec un compte de démo. Il faut la base de test remplie avec les données de démo et l'API lancée dessus :

```bash
cd api
swift run api migrate --env testing -y
sed 's/^USE zakfit;/USE zakfit_test;/' ../database/seed.sql | /Applications/XAMPP/xamppfiles/bin/mysql -u root
swift run api serve --env testing
# puis, depuis ios/ZakFit/ :
xcodebuild test -project ZakFit.xcodeproj -scheme ZakFit -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:ZakFitUITests
```

- Pour repartir d'une base de test vide : `swift run api migrate --revert --env testing -y`. Sans API lancée, les tests d'interface sont ignorés (et non en échec).

## Comptes de démo

| Profil | Email | Mot de passe |
| --- | --- | --- |
| Profil complet, perte de poids | kayla.stanford@zakfit.app | ZakFit2026! |
| Végétarien, maintien | sam.petit@zakfit.app | ZakFit2026! |
| Profil incomplet | lea.martin@zakfit.app | ZakFit2026! |
