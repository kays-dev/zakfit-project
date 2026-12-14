// Borne vers laquelle l'API a ramené un objectif calculé (même clé que l'API), avec la phrase affichée.

import Foundation

enum CalorieBound : String {
    
    case min = "min"
    case max = "max"
    
    //« Ramené à 800 kcal, le minimum conseillé. »
    func message(calories: Int) -> String {
        
        switch self {
        
        case .min : "Ramené à \(calories) kcal, le minimum conseillé."
        case .max : "Ramené à \(calories) kcal, le maximum conseillé."
            
        }
        
    }
    
}
