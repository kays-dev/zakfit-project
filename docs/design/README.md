# Design

🎨 Fichier Figma : [ZakFit — maquettes et design system](https://www.figma.com/design/bBpnP8PyzAuRBsNxYBRmq8/AppDesign?node-id=152-3666) (pages « Maquettes V1 », « Maquettes V1 — clair », « Design system », « Composants »)
Design system : [`design-system.html`](design-system.html) (tokens de couleurs, typographie, espaces, rayons et composants, en mode sombre et clair)

Les maquettes ci-dessous sont l'export de la version **V1** (10 décembre 2026), en mode sombre (`screens/dark/`) et en mode clair (`screens/light/`). Le fichier Figma peut continuer d'évoluer ; ces images, non.

Chaque écran porte le nom de sa vue SwiftUI ; un état est noté après « / ». Les modales montent du bas (`.sheet`), les écrans du Profil prennent tout l'écran (`.fullScreenCover`).

Toutes les données affichées décrivent une même journée de démonstration : Kayla, jeudi 11 décembre, objectif de 1920 kcal.

## Compte

| Écran | Features | Sombre | Clair |
| --- | --- | --- | --- |
| `LaunchScreen` | F03 | <img src="screens/dark/launch-screen.png" width="160" alt="LaunchScreen, mode sombre"> | <img src="screens/light/launch-screen.png" width="160" alt="LaunchScreen, mode clair"> |
| `LogInScreen` | F05 | <img src="screens/dark/log-in-screen.png" width="160" alt="LogInScreen, mode sombre"> | <img src="screens/light/log-in-screen.png" width="160" alt="LogInScreen, mode clair"> |
| `LogInScreen / error` | F05 | <img src="screens/dark/log-in-screen-error.png" width="160" alt="LogInScreen / error, mode sombre"> | <img src="screens/light/log-in-screen-error.png" width="160" alt="LogInScreen / error, mode clair"> |
| `SignUpScreen` | F04 | <img src="screens/dark/sign-up-screen.png" width="160" alt="SignUpScreen, mode sombre"> | <img src="screens/light/sign-up-screen.png" width="160" alt="SignUpScreen, mode clair"> |
| `OnboardingScreen / 1-about-you` | F04 | <img src="screens/dark/onboarding-screen-1-about-you.png" width="160" alt="OnboardingScreen / 1-about-you, mode sombre"> | <img src="screens/light/onboarding-screen-1-about-you.png" width="160" alt="OnboardingScreen / 1-about-you, mode clair"> |
| `OnboardingScreen / 2-weight` | F04 | <img src="screens/dark/onboarding-screen-2-weight.png" width="160" alt="OnboardingScreen / 2-weight, mode sombre"> | <img src="screens/light/onboarding-screen-2-weight.png" width="160" alt="OnboardingScreen / 2-weight, mode clair"> |
| `OnboardingScreen / 3-activity` | F04 | <img src="screens/dark/onboarding-screen-3-activity.png" width="160" alt="OnboardingScreen / 3-activity, mode sombre"> | <img src="screens/light/onboarding-screen-3-activity.png" width="160" alt="OnboardingScreen / 3-activity, mode clair"> |
| `OnboardingScreen / 4-diet` | F04 | <img src="screens/dark/onboarding-screen-4-diet.png" width="160" alt="OnboardingScreen / 4-diet, mode sombre"> | <img src="screens/light/onboarding-screen-4-diet.png" width="160" alt="OnboardingScreen / 4-diet, mode clair"> |
| `OnboardingScreen / 5-goal` | F04 | <img src="screens/dark/onboarding-screen-5-goal.png" width="160" alt="OnboardingScreen / 5-goal, mode sombre"> | <img src="screens/light/onboarding-screen-5-goal.png" width="160" alt="OnboardingScreen / 5-goal, mode clair"> |

## Onglets

| Écran | Features | Sombre | Clair |
| --- | --- | --- | --- |
| `SummaryScreen` | F19 | <img src="screens/dark/summary-screen.png" width="160" alt="SummaryScreen, mode sombre"> | <img src="screens/light/summary-screen.png" width="160" alt="SummaryScreen, mode clair"> |
| `SummaryScreen / incomplete-profile` | F19, F07 | <img src="screens/dark/summary-screen-incomplete-profile.png" width="160" alt="SummaryScreen / incomplete-profile, mode sombre"> | <img src="screens/light/summary-screen-incomplete-profile.png" width="160" alt="SummaryScreen / incomplete-profile, mode clair"> |
| `MealsScreen` | F16, F15 | <img src="screens/dark/meals-screen.png" width="160" alt="MealsScreen, mode sombre"> | <img src="screens/light/meals-screen.png" width="160" alt="MealsScreen, mode clair"> |
| `MealsScreen / empty` | F16 | <img src="screens/dark/meals-screen-empty.png" width="160" alt="MealsScreen / empty, mode sombre"> | <img src="screens/light/meals-screen-empty.png" width="160" alt="MealsScreen / empty, mode clair"> |
| `ActivitiesScreen` | F18 | <img src="screens/dark/activities-screen.png" width="160" alt="ActivitiesScreen, mode sombre"> | <img src="screens/light/activities-screen.png" width="160" alt="ActivitiesScreen, mode clair"> |
| `HistoryScreen` | F20 | <img src="screens/dark/history-screen.png" width="160" alt="HistoryScreen, mode sombre"> | <img src="screens/light/history-screen.png" width="160" alt="HistoryScreen, mode clair"> |
| `HistoryScreen / day-selected` | F20 | <img src="screens/dark/history-screen-day-selected.png" width="160" alt="HistoryScreen / day-selected, mode sombre"> | <img src="screens/light/history-screen-day-selected.png" width="160" alt="HistoryScreen / day-selected, mode clair"> |
| `AddMenuScreen` | F14, F17 | <img src="screens/dark/add-menu-screen.png" width="160" alt="AddMenuScreen, mode sombre"> | <img src="screens/light/add-menu-screen.png" width="160" alt="AddMenuScreen, mode clair"> |

## Saisie (modales)

| Écran | Features | Sombre | Clair |
| --- | --- | --- | --- |
| `AddFoodScreen` | F12, F14 | <img src="screens/dark/add-food-screen.png" width="160" alt="AddFoodScreen, mode sombre"> | <img src="screens/light/add-food-screen.png" width="160" alt="AddFoodScreen, mode clair"> |
| `AddFoodScreen / searching` | F12 | <img src="screens/dark/add-food-screen-searching.png" width="160" alt="AddFoodScreen / searching, mode sombre"> | <img src="screens/light/add-food-screen-searching.png" width="160" alt="AddFoodScreen / searching, mode clair"> |
| `FoodDetailScreen` | F14 | <img src="screens/dark/food-detail-screen.png" width="160" alt="FoodDetailScreen, mode sombre"> | <img src="screens/light/food-detail-screen.png" width="160" alt="FoodDetailScreen, mode clair"> |
| `AddFoodScreen / food-added` | F14 | <img src="screens/dark/add-food-screen-food-added.png" width="160" alt="AddFoodScreen / food-added, mode sombre"> | <img src="screens/light/add-food-screen-food-added.png" width="160" alt="AddFoodScreen / food-added, mode clair"> |
| `AddFoodScreen / close-confirmation` | F14 | <img src="screens/dark/add-food-screen-close-confirmation.png" width="160" alt="AddFoodScreen / close-confirmation, mode sombre"> | <img src="screens/light/add-food-screen-close-confirmation.png" width="160" alt="AddFoodScreen / close-confirmation, mode clair"> |
| `CustomFoodScreen` | F13, F14 | <img src="screens/dark/custom-food-screen.png" width="160" alt="CustomFoodScreen, mode sombre"> | <img src="screens/light/custom-food-screen.png" width="160" alt="CustomFoodScreen, mode clair"> |
| `AddFoodScreen / my-foods` | F12, F13 | <img src="screens/dark/add-food-screen-my-foods.png" width="160" alt="AddFoodScreen / my-foods, mode sombre"> | <img src="screens/light/add-food-screen-my-foods.png" width="160" alt="AddFoodScreen / my-foods, mode clair"> |
| `CreateFoodScreen / 1-food` | F13 | <img src="screens/dark/create-food-screen-1-food.png" width="160" alt="CreateFoodScreen / 1-food, mode sombre"> | <img src="screens/light/create-food-screen-1-food.png" width="160" alt="CreateFoodScreen / 1-food, mode clair"> |
| `CreateFoodScreen / 2-ingredients` | F13 | <img src="screens/dark/create-food-screen-2-ingredients.png" width="160" alt="CreateFoodScreen / 2-ingredients, mode sombre"> | <img src="screens/light/create-food-screen-2-ingredients.png" width="160" alt="CreateFoodScreen / 2-ingredients, mode clair"> |
| `CreateFoodScreen / 2-label` | F13 | <img src="screens/dark/create-food-screen-2-label.png" width="160" alt="CreateFoodScreen / 2-label, mode sombre"> | <img src="screens/light/create-food-screen-2-label.png" width="160" alt="CreateFoodScreen / 2-label, mode clair"> |
| `AddActivityScreen / 1-sport` | F17 | <img src="screens/dark/add-activity-screen-1-sport.png" width="160" alt="AddActivityScreen / 1-sport, mode sombre"> | <img src="screens/light/add-activity-screen-1-sport.png" width="160" alt="AddActivityScreen / 1-sport, mode clair"> |
| `AddActivityScreen / 2-session` | F17 | <img src="screens/dark/add-activity-screen-2-session.png" width="160" alt="AddActivityScreen / 2-session, mode sombre"> | <img src="screens/light/add-activity-screen-2-session.png" width="160" alt="AddActivityScreen / 2-session, mode clair"> |

## Profil (plein écran)

| Écran | Features | Sombre | Clair |
| --- | --- | --- | --- |
| `ProfileScreen` | F07, F06, F09 | <img src="screens/dark/profile-screen.png" width="160" alt="ProfileScreen, mode sombre"> | <img src="screens/light/profile-screen.png" width="160" alt="ProfileScreen, mode clair"> |
| `AccountScreen` | F07, F08 | <img src="screens/dark/account-screen.png" width="160" alt="AccountScreen, mode sombre"> | <img src="screens/light/account-screen.png" width="160" alt="AccountScreen, mode clair"> |
| `GoalsScreen` | F10, F11 | <img src="screens/dark/goals-screen.png" width="160" alt="GoalsScreen, mode sombre"> | <img src="screens/light/goals-screen.png" width="160" alt="GoalsScreen, mode clair"> |
| `GoalsScreen / incomplete-profile` | F11 | <img src="screens/dark/goals-screen-incomplete-profile.png" width="160" alt="GoalsScreen / incomplete-profile, mode sombre"> | <img src="screens/light/goals-screen-incomplete-profile.png" width="160" alt="GoalsScreen / incomplete-profile, mode clair"> |
| `ProfileScreen / delete-confirmation` | F09 | <img src="screens/dark/profile-screen-delete-confirmation.png" width="160" alt="ProfileScreen / delete-confirmation, mode sombre"> | <img src="screens/light/profile-screen-delete-confirmation.png" width="160" alt="ProfileScreen / delete-confirmation, mode clair"> |
