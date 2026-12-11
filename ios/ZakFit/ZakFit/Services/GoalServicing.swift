// Ce que l'app attend du service des objectifs : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol GoalServicing {
    
    func estimate(_ request: GoalEstimateRequest) async throws -> Int
    
}
