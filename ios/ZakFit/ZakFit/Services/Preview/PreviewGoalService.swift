// Double du service des objectifs pour les aperçus Xcode : renvoie toujours 2030 kcal.

import Foundation

struct PreviewGoalService: GoalServicing {
    
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        2030
        
    }
    
}
