// Corps de POST /main/goals : l'objectif qui s'applique à partir d'aujourd'hui (jour de l'iPhone, envoyé à midi UTC).

import Foundation

struct CreateGoalRequest: Encodable, Equatable {
    
    let startDate: Date
    let calorieMode: CalorieMode
    // Envoyées seulement en mode manuel (calculées par l'API en automatique)
    let dailyCalories: Int?
    let proteinG: Int?
    let carbsG: Int?
    let fatG: Int?
    let weeklySessions: Int?
    let weeklyBurnedCalories: Int?
    let weeklyActiveMinutes: Int?
    let targetWeightKg: Double?
    
}
