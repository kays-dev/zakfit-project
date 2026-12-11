// Service des objectifs : estimation de départ (route publique), puis objectif en cours et enregistrement (routes protégées).

import Foundation

struct GoalService: GoalServicing {
    
    let apiClient: APIClient
    
    // MARK: Estimer l'objectif calorique (rien n'est enregistré)
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        let response: GoalEstimateResponse = try await apiClient.request(path: "main/goals/estimate", method: .post, body: request, isAuthenticated: false)
        
        return response.dailyCalories
        
    }
    
    // MARK: Lire l'objectif en cours (aujourd'hui)
    func fetchCurrentGoal() async throws -> GoalResponse {
        
        try await apiClient.request(path: "main/goals/current")
        
    }
    
    // MARK: Enregistrer l'objectif du jour (remplace celui du même jour)
    func saveGoal(_ request: CreateGoalRequest) async throws -> GoalResponse {
        
        try await apiClient.request(path: "main/goals", method: .post, body: request)
        
    }
    
}
