// Macro du résumé du jour : consommé en grammes, cible facultative de l'objectif.

import Foundation

struct DayMacro: Identifiable {
    
    let title: String
    let grams: Double
    let goal: Int?
    
    var id: String { title }
    
    // « 56 / 130 g », ou « 56 g » sans cible
    var text: String {
        
        let value = Int(grams.rounded())
        
        return goal.map { "\(value) / \($0) g" } ?? "\(value) g"
        
    }
    
    // Barre vide sans cible
    var progress: Double {
        
        guard let goal, goal > 0 else { return 0 }
        
        return min(grams / Double(goal), 1)
        
    }
    
}
