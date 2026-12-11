// Mode de l'objectif calorique (même clé que l'API), avec son libellé.

import Foundation

enum CalorieMode : String, Codable, CaseIterable, Identifiable {
    
    case auto = "auto"
    case manual = "manual"
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .auto : "Automatique"
        case .manual : "Manuel"
            
        }
        
    }
    
}
