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
    // Poids de la dernière pesée
    var weightKg: Double?
    var activityLevel: ActivityLevel?
    var healthGoal: HealthGoal?
    var dietaryRestriction: DietaryRestriction
    var nutritionPlan: NutritionPlan?
    
}

extension User {
    
    func toDTO(weightKg: Double? = nil) throws -> UserResponseDTO {
        
        UserResponseDTO(
            id: try requireID(),
            firstName: firstName,
            lastName: lastName,
            email: email,
            birthDate: birthDate,
            gender: gender,
            heightCm: heightCm,
            weightKg: weightKg,
            activityLevel: activityLevel,
            healthGoal: healthGoal,
            dietaryRestriction: dietaryRestriction,
            nutritionPlan: nutritionPlan
        )
        
    }
    
}

extension User {
    
    // Poids de la dernière pesée (la plus récente), s'il y en a une
    func latestWeightKg(on db: any Database) async throws -> Double? {
        
        try await WeighIn.query(on: db)
            .filter(\.$user.$id == requireID())
            .sort(\.$weighedAt, .descending)
            .first()?
            .weightKg
        
    }
    
}
