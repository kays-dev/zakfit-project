// Service des objectifs : estimation de départ (route publique), puis objectif calculé depuis le profil, objectif en cours et enregistrement (routes protégées).

import Foundation

struct GoalService: GoalServicing {
    
    let apiClient: APIClient
    
    // MARK: Estimer l'objectif calorique (rien n'est enregistré)
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        let response: GoalEstimateResponse = try await apiClient.request(path: "main/goals/estimate", method: .post, body: request, isAuthenticated: false)
        
        return response.dailyCalories
        
    }
    
    // MARK: Calculer l'objectif depuis le profil (rien n'est enregistré) ; profil incomplet : APIError.incompleteProfile
    func fetchProfileEstimate() async throws -> GoalEstimateResponse {
        
        try await apiClient.request(path: "main/goals/estimate")
        
    }
    
    // MARK: Lire l'objectif en cours : le jour se compte dans le fuseau de l'iPhone (ADR-0010)
    func fetchCurrentGoal() async throws -> GoalResponse {
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        return try await apiClient.request(path: "main/goals/current", query: ["date": formatter.string(from: Date())])
        
    }
    
    // MARK: Enregistrer l'objectif du jour (remplace celui du même jour)
    func saveGoal(_ request: CreateGoalRequest) async throws -> GoalResponse {
        
        try await apiClient.request(path: "main/goals", method: .post, body: request)
        
    }
    
}
