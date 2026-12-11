// Profil renvoyé par l'API (jamais de mot de passe), avec le poids de la dernière pesée.

import Foundation

struct UserResponse: Decodable, Equatable {
    
    let id: UUID
    let firstName: String
    let lastName: String
    let email: String
    var birthDate: Date?
    var gender: Gender = .unspecified
    var heightCm: Int?
    var weightKg: Double?
    var activityLevel: ActivityLevel?
    var healthGoal: HealthGoal?
    var dietaryRestriction: DietaryRestriction = .noRestriction
    var nutritionPlan: NutritionPlan?
    
}
