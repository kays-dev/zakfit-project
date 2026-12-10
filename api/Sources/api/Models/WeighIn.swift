// Pesée (table weigh_ins).

import Fluent
import Foundation

final class WeighIn: Model, @unchecked Sendable {

    static let schema = "weigh_ins"

    @ID(key: .id)
    var id: UUID?

    @Parent(key: "user_id")
    var user: User

    @Field(key: "weight_kg")
    var weightKg: Double

    @Field(key: "weighed_at")
    var weighedAt: Date

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    init() { }

}
