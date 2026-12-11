// Objectif renvoyé par l'API (écran Objectifs, Résumé, Repas).

import Fluent
import Vapor

struct GoalResponseDTO: Content {
    
    var id: UUID
    var startDate: Date
    var calorieMode: CalorieMode
    var dailyCalories: Int
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    var weeklySessions: Int?
    var weeklyBurnedCalories: Int?
    var weeklyActiveMinutes: Int?
    var targetWeightKg: Double?
    var targetDate: Date?
    
}

extension Goal {
    
    func toDTO() throws -> GoalResponseDTO {
        
        GoalResponseDTO(
            id: try requireID(),
            startDate: startDate,
            calorieMode: calorieMode,
            dailyCalories: dailyCalories,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            weeklySessions: weeklySessions,
            weeklyBurnedCalories: weeklyBurnedCalories,
            weeklyActiveMinutes: weeklyActiveMinutes,
            targetWeightKg: targetWeightKg,
            targetDate: targetDate
        )
        
    }
    
}
