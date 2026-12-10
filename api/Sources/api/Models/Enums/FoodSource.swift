// Origine d'un aliment.

import Foundation

enum FoodSource : String, Codable, CaseIterable, Sendable {
    case ciqual = "ciqual"
    case openFoodFacts = "open_food_facts"
    case custom = "custom"
}
