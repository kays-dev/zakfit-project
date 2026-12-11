// Corps de POST /main/goals/estimate : les réponses de l'onboarding utiles au calcul.

import Foundation

struct GoalEstimateRequest: Encodable {
    
    let birthDate: Date
    let heightCm: Int
    let weightKg: Double
    let activityLevel: ActivityLevel
    let healthGoal: HealthGoal
    
}
