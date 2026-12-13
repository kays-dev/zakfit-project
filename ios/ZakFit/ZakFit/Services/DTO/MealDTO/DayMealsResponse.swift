// Journée de l'écran Repas : repas filtrés, totaux de toute la journée, kcal brûlées, objectif et restant.

import Foundation

struct DayMealsResponse: Decodable {
    
    // Cibles de l'objectif du jour (macros facultatives)
    struct Goal: Decodable {
        
        let dailyCalories: Int
        let proteinG: Int?
        let carbsG: Int?
        let fatG: Int?
        
    }
    
    let date: Date
    let meals: [MealResponse]
    let total: Nutrients
    let burnedKcal: Int
    let goal: Goal?
    let remainingKcal: Double?
    
}
