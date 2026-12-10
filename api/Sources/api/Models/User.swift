// Utilisateur de l'app (table users).

import Fluent
import Foundation

final class User: Model, @unchecked Sendable {

    static let schema = "users"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "first_name")
    var firstName: String

    @Field(key: "last_name")
    var lastName: String

    @Field(key: "email")
    var email: String

    @Field(key: "password_hash")
    var passwordHash: String

    @OptionalField(key: "birth_date")
    var birthDate: Date?

    @Field(key: "gender")
    var gender: Gender

    @OptionalField(key: "height_cm")
    var heightCm: Int?

    @OptionalField(key: "activity_level")
    var activityLevel: ActivityLevel?

    @OptionalField(key: "health_goal")
    var healthGoal: HealthGoal?

    @Field(key: "dietary_restriction")
    var dietaryRestriction: DietaryRestriction

    @OptionalField(key: "nutrition_plan")
    var nutritionPlan: NutritionPlan?

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    @Children(for: \.$user)
    var goals: [Goal]

    @Children(for: \.$user)
    var weighIns: [WeighIn]

    @Children(for: \.$user)
    var meals: [Meal]

    @Children(for: \.$user)
    var activities: [Activity]

    @Children(for: \.$user)
    var customFoods: [Food]

    init() { }

    init(id: UUID? = nil, firstName: String, lastName: String, email: String, passwordHash: String,
         gender: Gender = .unspecified, dietaryRestriction: DietaryRestriction = .noRestriction) {

        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.passwordHash = passwordHash
        self.gender = gender
        self.dietaryRestriction = dietaryRestriction

    }

}
