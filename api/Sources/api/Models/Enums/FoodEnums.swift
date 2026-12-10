/// Origine d'un aliment.
enum FoodSource: String, Codable, CaseIterable, Sendable {
    case ciqual
    case openFoodFacts = "open_food_facts"
    case custom
}
