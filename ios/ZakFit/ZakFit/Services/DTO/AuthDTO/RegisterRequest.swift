// Corps de POST /main/auth/register : « Crée ton compte » et les 5 étapes de l'onboarding.

import Foundation

struct RegisterRequest: Encodable {
    
    let firstName: String
    let lastName: String
    let email: String
    let password: String
    let birthDate: Date
    let heightCm: Int
    let weightKg: Double
    let activityLevel: ActivityLevel
    let dietaryRestriction: DietaryRestriction
    let healthGoal: HealthGoal
    let targetWeightKg: Double?
    
}
