// Journée de repas (écran Repas) : repas filtrés, totaux de toute la journée, kcal brûlées, objectif et restant.

import Vapor

// Cibles de l'objectif du jour (macros facultatives)
struct DayGoalDTO: Content {
    
    var dailyCalories: Int
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    
}

struct DayMealsResponseDTO: Content {
    
    var date: Date
    // Repas qui passent les filtres, dans l'ordre de la journée
    var meals: [MealResponseDTO]
    // Totaux de toute la journée, filtres ou non
    var total: NutrientsDTO
    var burnedKcal: Int
    var goal: DayGoalDTO?
    // Objectif − consommé + brûlé ; absent sans objectif
    var remainingKcal: Double?
    
}

extension Goal {
    
    func toDayDTO() -> DayGoalDTO {
        
        DayGoalDTO(dailyCalories: dailyCalories, proteinG: proteinG, carbsG: carbsG, fatG: fatG)
        
    }
    
}
