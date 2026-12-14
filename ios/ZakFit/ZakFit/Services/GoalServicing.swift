// Ce que l'app attend du service des objectifs : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol GoalServicing {
    
    func estimate(_ request: GoalEstimateRequest) async throws -> Int
    func fetchProfileEstimate() async throws -> GoalEstimateResponse
    func fetchCurrentGoal() async throws -> GoalResponse
    func saveGoal(_ request: CreateGoalRequest) async throws -> GoalResponse
    
}
