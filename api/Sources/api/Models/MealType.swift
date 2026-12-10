import Fluent
import Foundation

/// Type de repas (table meal_types, liste fixe).
final class MealType: Model, @unchecked Sendable {
    static let schema = "meal_types"

    @ID(key: .id) var id: UUID?
    @Field(key: "name") var name: String
    @Field(key: "meal_order") var mealOrder: Int

    init() {}
}
