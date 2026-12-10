/// Genre de l'utilisateur ; « non précisé » tant que le profil ne le dit pas.
enum Gender: String, Codable, CaseIterable, Sendable {
    case female, male, unspecified
}

/// Niveau d'activité physique habituel (calcul de l'objectif calorique).
enum ActivityLevel: String, Codable, CaseIterable, Sendable {
    case sedentary, light, moderate, active
    case veryActive = "very_active"
}

/// Objectif de santé.
enum HealthGoal: String, Codable, CaseIterable, Sendable {
    case lose, maintain, gain
}

/// Restriction alimentaire (un seul choix).
enum DietaryRestriction: String, Codable, CaseIterable, Sendable {
    case noRestriction = "no_restriction"
    case vegetarian, vegan, pescatarian
    case glutenFree = "gluten_free"
    case lactoseFree = "lactose_free"
}

/// Orientation nutritionnelle (un seul choix, facultatif).
enum NutritionPlan: String, Codable, CaseIterable, Sendable {
    case highProtein = "high_protein"
    case lowCarb = "low_carb"
    case keto
    case lowFat = "low_fat"
    case mediterranean, paleo
}
