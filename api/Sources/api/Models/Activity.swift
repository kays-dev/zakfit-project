// Séance d'activité (table activities).

import Fluent
import Foundation

final class Activity: Model, @unchecked Sendable {

    static let schema = "activities"

    @ID(key: .id)
    var id: UUID?

    @Parent(key: "user_id")
    var user: User

    @Parent(key: "activity_type_id")
    var activityType: ActivityType

    @Field(key: "performed_at")
    var performedAt: Date

    @Field(key: "duration_min")
    var durationMin: Int

    @OptionalField(key: "burned_calories")
    var burnedCalories: Int?

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    init() { }

}
