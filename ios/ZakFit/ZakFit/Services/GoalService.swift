// Service des objectifs : estimation de l'objectif calorique de départ (calcul fait par l'API).

import Foundation

struct GoalService: GoalServicing {
    
    let apiClient: APIClient
    
    // MARK: Estimer l'objectif calorique (rien n'est enregistré)
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        let response: GoalEstimateResponse = try await apiClient.request(path: "main/goals/estimate", method: .post, body: request, isAuthenticated: false)
        
        return response.dailyCalories
        
    }
    
}
