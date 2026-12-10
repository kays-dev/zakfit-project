/// Orientation nutritionnelle (un seul choix, facultatif).
enum NutritionPlan: String, Codable, CaseIterable, Sendable {
    case highProtein = "high_protein"
    case lowCarb = "low_carb"
    case keto
    case lowFat = "low_fat"
    case mediterranean, paleo
}
