// Objectifs d'une période (table goals) ; le plus récent dont start_date ≤ jour s'applique.

import Fluent
import Foundation

final class Goal: Model, @unchecked Sendable {

    static let schema = "goals"

    @ID(key: .id)
    var id: UUID?

    @Parent(key: "user_id")
    var user: User

    @Field(key: "start_date")
    var startDate: Date

    @Field(key: "calorie_mode")
    var calorieMode: CalorieMode

    @Field(key: "daily_calories")
    var dailyCalories: Int

    @OptionalField(key: "protein_g")
    var proteinG: Int?

    @OptionalField(key: "carbs_g")
    var carbsG: Int?

    @OptionalField(key: "fat_g")
    var fatG: Int?

    @OptionalField(key: "weekly_sessions")
    var weeklySessions: Int?

    @OptionalField(key: "weekly_burned_calories")
    var weeklyBurnedCalories: Int?

    @OptionalField(key: "weekly_active_minutes")
    var weeklyActiveMinutes: Int?

    @OptionalField(key: "target_weight_kg")
    var targetWeightKg: Double?

    @OptionalField(key: "target_date")
    var targetDate: Date?

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    init() { }

}
