// Corps de PATCH /main/me : les champs modifiables du Profil ; l'orientation est envoyée à null pour l'effacer.

import Foundation

struct UpdateProfileRequest: Encodable, Equatable {
    
    let gender: Gender
    let birthDate: Date?
    let activityLevel: ActivityLevel?
    let healthGoal: HealthGoal?
    let dietaryRestriction: DietaryRestriction
    let nutritionPlan: NutritionPlan?
    
    enum CodingKeys: String, CodingKey {
        
        case gender, birthDate, activityLevel, healthGoal, dietaryRestriction, nutritionPlan
        
    }
    
    func encode(to encoder: any Encoder) throws {
        
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(gender, forKey: .gender)
        try container.encodeIfPresent(birthDate, forKey: .birthDate)
        try container.encodeIfPresent(activityLevel, forKey: .activityLevel)
        try container.encodeIfPresent(healthGoal, forKey: .healthGoal)
        try container.encode(dietaryRestriction, forKey: .dietaryRestriction)
        // Toujours envoyée : null veut dire « aucune orientation »
        try container.encode(nutritionPlan, forKey: .nutritionPlan)
        
    }
    
}
