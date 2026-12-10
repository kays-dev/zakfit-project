// Restriction alimentaire (un seul choix).

import Foundation

enum DietaryRestriction : String, Codable, CaseIterable, Sendable {
    case noRestriction = "no_restriction"
    case vegetarian = "vegetarian"
    case vegan = "vegan"
    case pescatarian = "pescatarian"
    case glutenFree = "gluten_free"
    case lactoseFree = "lactose_free"
}
