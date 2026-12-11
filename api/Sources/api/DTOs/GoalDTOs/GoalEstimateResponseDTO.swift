// Objectif calorique estimé, affiché à l'étape 5 de l'onboarding.

import Vapor

struct GoalEstimateResponseDTO: Content {
    
    var dailyCalories: Int
    
}
