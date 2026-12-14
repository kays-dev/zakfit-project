// Double du service des objectifs : renvoie les calories et l'objectif préparés par le test, et garde les envois reçus.

import Foundation
@testable import ZakFit

final class StubGoalService: GoalServicing {
    
    var calories: Int
    var goal: GoalResponse
    var fetchError: (any Error)?
    // Objectif calculé depuis le profil (F11), ou l'erreur à lever (profil incomplet…)
    var profileEstimate = GoalEstimateResponse(dailyCalories: 1920, bound: nil)
    var estimateError: (any Error)?
    private(set) var estimateCalls = 0
    // Ce que l'utilisateur fait pendant le calcul (changement de mode)
    var whileEstimating: (@MainActor () -> Void)?
    var saveError: (any Error)?
    private(set) var saveCalls: [CreateGoalRequest] = []
    
    init(calories: Int = 2030, goal: GoalResponse = PreviewGoalService.kayla) {
        
        self.calories = calories
        self.goal = goal
        
    }
    
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        calories
        
    }
    
    func fetchProfileEstimate() async throws -> GoalEstimateResponse {
        
        estimateCalls += 1
        await whileEstimating?()
        
        if let estimateError { throw estimateError }
        
        return profileEstimate
        
    }
    
    func fetchCurrentGoal() async throws -> GoalResponse {
        
        if let fetchError { throw fetchError }
        
        return goal
        
    }
    
    // Comme l'API : le mode automatique recalcule les calories (ici : celles préparées)
    func saveGoal(_ request: CreateGoalRequest) async throws -> GoalResponse {
        
        saveCalls.append(request)
        
        if let saveError { throw saveError }
        
        goal.calorieMode = request.calorieMode
        goal.dailyCalories = request.dailyCalories ?? calories
        goal.proteinG = request.proteinG
        goal.carbsG = request.carbsG
        goal.fatG = request.fatG
        goal.weeklySessions = request.weeklySessions
        goal.weeklyBurnedCalories = request.weeklyBurnedCalories
        goal.weeklyActiveMinutes = request.weeklyActiveMinutes
        goal.targetWeightKg = request.targetWeightKg
        
        return goal
        
    }
    
}
