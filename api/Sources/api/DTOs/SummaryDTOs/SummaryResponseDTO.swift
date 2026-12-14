// Synthèse du tableau de bord : le jour (consommé, brûlé, restant, macros, minutes), sa semaine face aux objectifs, la dernière séance.

import Vapor

// Cibles de l'objectif du jour : calories et macros, puis objectifs de la semaine (tous facultatifs sauf les calories)
struct SummaryGoalDTO: Content, Equatable {
    
    var dailyCalories: Int
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    var weeklySessions: Int?
    var weeklyActiveMinutes: Int?
    var weeklyBurnedCalories: Int?
    
}

// Séances, minutes et kcal brûlées de la semaine du jour (du lundi au dimanche)
struct SummaryWeekDTO: Content, Equatable {
    
    var sessions: Int
    var minutes: Int
    var burnedKcal: Int
    
}

struct SummaryResponseDTO: Content {
    
    var date: Date
    // Repas du jour
    var consumed: NutrientsDTO
    // Séances du jour : une séance sans calories compte dans les minutes, pas dans les kcal
    var burnedKcal: Int
    var minutes: Int
    var goal: SummaryGoalDTO?
    // Objectif − consommé + brûlé ; absent sans objectif
    var remainingKcal: Double?
    var week: SummaryWeekDTO
    // Dernière séance de la semaine jusqu'à la fin du jour ; absente sans séance
    var lastActivity: ActivityResponseDTO?
    
}

extension Goal {
    
    func toSummaryDTO() -> SummaryGoalDTO {
        
        SummaryGoalDTO(dailyCalories: dailyCalories, proteinG: proteinG, carbsG: carbsG, fatG: fatG, weeklySessions: weeklySessions, weeklyActiveMinutes: weeklyActiveMinutes, weeklyBurnedCalories: weeklyBurnedCalories)
        
    }
    
}
