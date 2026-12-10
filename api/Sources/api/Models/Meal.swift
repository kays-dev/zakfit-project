// Repas d'un utilisateur (table meals) ; un par type et par jour.

import Fluent
import Foundation

final class Meal: Model, @unchecked Sendable {

    static let schema = "meals"

    @ID(key: .id)
    var id: UUID?

    @Parent(key: "user_id")
    var user: User

    @Parent(key: "meal_type_id")
    var mealType: MealType

    @Field(key: "date")
    var date: Date

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    @Children(for: \.$id.$meal)
    var items: [MealItem]

    init() { }

}
