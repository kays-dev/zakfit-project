/// Restriction alimentaire (un seul choix).
enum DietaryRestriction: String, Codable, CaseIterable, Sendable {
    case noRestriction = "no_restriction"
    case vegetarian, vegan, pescatarian
    case glutenFree = "gluten_free"
    case lactoseFree = "lactose_free"
}
