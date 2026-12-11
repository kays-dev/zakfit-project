// Double du service des objectifs : renvoie les calories préparées par le test.

import Foundation
@testable import ZakFit

struct StubGoalService: GoalServicing {
    
    var calories = 2030
    
    func estimate(_ request: GoalEstimateRequest) async throws -> Int {
        
        calories
        
    }
    
}
