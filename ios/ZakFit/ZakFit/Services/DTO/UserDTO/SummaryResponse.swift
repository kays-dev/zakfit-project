// Synthèse du tableau de bord (GET /main/me/summary) : le jour, sa semaine face aux objectifs, la dernière séance.

import Foundation

struct SummaryResponse: Decodable {
    
    // Cibles de l'objectif du jour : calories, macros et objectifs de la semaine (facultatifs)
    struct Goal: Decodable {
        
        let dailyCalories: Int
        let proteinG: Int?
        let carbsG: Int?
        let fatG: Int?
        let weeklySessions: Int?
        let weeklyActiveMinutes: Int?
        let weeklyBurnedCalories: Int?
        
    }
    
    // Séances, minutes et kcal de la semaine (du lundi au dimanche)
    struct Week: Decodable {
        
        let sessions: Int
        let minutes: Int
        let burnedKcal: Int
        
    }
    
    let date: Date
    let consumed: Nutrients
    let burnedKcal: Int
    // Minutes des séances du jour
    let minutes: Int
    let goal: Goal?
    let remainingKcal: Double?
    let week: Week
    let lastActivity: ActivityResponse?
    
}
