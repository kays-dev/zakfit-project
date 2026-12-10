// Ligne de repas (table meal_items) : une mesure d'aliment et sa quantité.

import Fluent
import Foundation

final class MealItem: Model, @unchecked Sendable {

    static let schema = "meal_items"

    // Clé composée (meal_id, food_measure_id)
    final class IDValue: Fields, Hashable, @unchecked Sendable {

        @Parent(key: "meal_id")
        var meal: Meal

        @Parent(key: "food_measure_id")
        var foodMeasure: FoodMeasure

        init() { }

        //Deux clés sont égales si elles désignent le même repas et la même mesure
        static func == (lhs: IDValue, rhs: IDValue) -> Bool {

            lhs.$meal.id == rhs.$meal.id && lhs.$foodMeasure.id == rhs.$foodMeasure.id

        }

        func hash(into hasher: inout Hasher) {

            hasher.combine(self.$meal.id)
            hasher.combine(self.$foodMeasure.id)

        }

    }

    @CompositeID
    var id: IDValue?

    @Field(key: "quantity")
    var quantity: Double

    init() { }

}
