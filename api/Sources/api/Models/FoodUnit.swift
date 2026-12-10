import Fluent
import Foundation

/// Unité de quantité (table food_units, liste fixe).
final class FoodUnit: Model, @unchecked Sendable {
    static let schema = "food_units"

    @ID(key: .id) var id: UUID?
    @Field(key: "name") var name: String

    init() {}
}
