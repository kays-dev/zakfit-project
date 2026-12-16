// Marche de la ligne d'objectif en escalier : jours consécutifs qui ont la même valeur d'objectif.

import Foundation

struct GoalStep: Identifiable, Equatable {
    
    // Rangs du premier et du dernier jour de la marche
    let start: Int
    let end: Int
    let value: Int
    
    var id: Int { start }
    
    //Regrouper les valeurs jour par jour en marches ; un jour sans objectif coupe la ligne
    static func steps(from values: [Int?]) -> [GoalStep] {
        
        var steps: [GoalStep] = []
        
        for (index, value) in values.enumerated() {
            
            guard let value else { continue }
            
            if let last = steps.last, last.value == value, last.end == index - 1 {
                
                steps[steps.count - 1] = GoalStep(start: last.start, end: index, value: value)
                
            } else {
                
                steps.append(GoalStep(start: index, end: index, value: value))
                
            }
            
        }
        
        return steps
        
    }
    
}
