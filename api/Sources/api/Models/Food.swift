// Aliment (table foods) : Ciqual, Open Food Facts ou aliment personnalisé d'un utilisateur.

import Fluent
import Foundation

final class Food: Model, @unchecked Sendable {

    static let schema = "foods"

    @ID(key: .id)
    var id: UUID?

    @Parent(key: "food_type_id")
    var foodType: FoodType

    @OptionalParent(key: "user_id")
    var user: User?

    @Field(key: "name")
    var name: String

    @Field(key: "kcal_100g")
    var kcal100g: Double

    @Field(key: "protein_100g")
    var protein100g: Double

    @Field(key: "carbs_100g")
    var carbs100g: Double

    @Field(key: "fat_100g")
    var fat100g: Double

    @Field(key: "source")
    var source: FoodSource

    @OptionalField(key: "ciqual_code")
    var ciqualCode: String?

    @OptionalField(key: "barcode")
    var barcode: String?

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    @Children(for: \.$food)
    var measures: [FoodMeasure]

    init() { }

}
