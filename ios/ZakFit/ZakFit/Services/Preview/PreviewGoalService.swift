// Double du service des objectifs pour les aperçus Xcode : 2030 kcal estimées, objectif de Kayla des maquettes.

import Foundation

struct PreviewGoalService: GoalServicing {
    
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        2030
        
    }
    
    func fetchProfileEstimate() async throws -> GoalEstimateResponse {
        
        GoalEstimateResponse(dailyCalories: 1920, bound: nil)
        
    }
    
    static let kayla = GoalResponse(id: UUID(), startDate: Date(), calorieMode: .auto, dailyCalories: 1920, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyBurnedCalories: 1500, weeklyActiveMinutes: 180, targetWeightKg: 65)
    
    func fetchCurrentGoal() async throws -> GoalResponse {
        
        Self.kayla
        
    }
    
    func saveGoal(_ request: CreateGoalRequest) async throws -> GoalResponse {
        
        Self.kayla
        
    }
    
}
