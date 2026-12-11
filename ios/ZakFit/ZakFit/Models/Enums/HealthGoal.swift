// Objectif de santé (même clé que l'API), avec son libellé.

import Foundation

enum HealthGoal : String, Codable, CaseIterable, Identifiable {
    
    case lose = "lose"
    case maintain = "maintain"
    case gain = "gain"
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .lose : "Perdre du poids"
        case .maintain : "Maintenir mon poids"
        case .gain : "Prendre de la masse"
            
        }
        
    }
    
}
