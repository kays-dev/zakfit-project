// Objectif calorique calculé par l'API : onboarding (F04), mode automatique d'Objectifs (F11).

import Foundation

struct GoalEstimateResponse: Decodable {
    
    let dailyCalories: Int
    // Borne vers laquelle le calcul a été ramené ("min", "max") ; absente sinon
    let bound: String?
    
    var calorieBound: CalorieBound? {
        
        bound.flatMap(CalorieBound.init(rawValue:))
        
    }
    
}
