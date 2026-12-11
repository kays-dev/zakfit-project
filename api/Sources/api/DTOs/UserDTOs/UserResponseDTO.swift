// Profil renvoyé par l'API : jamais le haché du mot de passe.

import Fluent
import Vapor

struct UserResponseDTO: Content {
    
    var id: UUID
    var firstName: String
    var lastName: String
    var email: String
    var birthDate: Date?
    var gender: Gender
    var heightCm: Int?
    var activityLevel: ActivityLevel?
    var healthGoal: HealthGoal?
    var dietaryRestriction: DietaryRestriction
    var nutritionPlan: NutritionPlan?
    
}

extension User {
    
    func toDTO() throws -> UserResponseDTO {
        
        UserResponseDTO(
            id: try requireID(),
            firstName: firstName,
            lastName: lastName,
            email: email,
            birthDate: birthDate,
            gender: gender,
            heightCm: heightCm,
            activityLevel: activityLevel,
            healthGoal: healthGoal,
            dietaryRestriction: dietaryRestriction,
            nutritionPlan: nutritionPlan
        )
        
    }
    
}
