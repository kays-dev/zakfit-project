// Unité prévue pour un aliment, avec son poids (table food_measures).

import Fluent
import Foundation

final class FoodMeasure: Model, @unchecked Sendable {

    static let schema = "food_measures"

    @ID(key: .id)
    var id: UUID?

    @Parent(key: "food_id")
    var food: Food

    @Parent(key: "food_unit_id")
    var foodUnit: FoodUnit

    @Field(key: "grams_per_unit")
    var gramsPerUnit: Double

    init() { }

}
