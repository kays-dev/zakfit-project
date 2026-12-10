// Orientation nutritionnelle (un seul choix, facultatif).

import Foundation

enum NutritionPlan : String, Codable, CaseIterable, Sendable {
    case highProtein = "high_protein"
    case lowCarb = "low_carb"
    case keto = "keto"
    case lowFat = "low_fat"
    case mediterranean = "mediterranean"
    case paleo = "paleo"
}
