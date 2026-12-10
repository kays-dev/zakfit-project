// Famille d'aliments (table food_types, liste fixe).

import Fluent
import Foundation

final class FoodType: Model, @unchecked Sendable {

    static let schema = "food_types"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "name")
    var name: String

    init() { }

}
