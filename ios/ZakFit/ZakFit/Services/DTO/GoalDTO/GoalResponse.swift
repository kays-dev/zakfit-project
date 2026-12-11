// Objectif renvoyé par l'API.

import Foundation

struct GoalResponse: Decodable, Equatable {
    
    let id: UUID
    let startDate: Date
    var calorieMode: CalorieMode
    var dailyCalories: Int
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    var weeklySessions: Int?
    var weeklyBurnedCalories: Int?
    var weeklyActiveMinutes: Int?
    var targetWeightKg: Double?
    
}
