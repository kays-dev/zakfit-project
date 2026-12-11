// Orientation nutritionnelle (même clé que l'API), avec son libellé ; un seul choix, facultatif.

import Foundation

enum NutritionPlan : String, Codable, CaseIterable, Identifiable {
    
    case highProtein = "high_protein"
    case lowCarb = "low_carb"
    case keto = "keto"
    case lowFat = "low_fat"
    case mediterranean = "mediterranean"
    case paleo = "paleo"
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .highProtein : "Riche en protéines"
        case .lowCarb : "Pauvre en glucides"
        case .keto : "Cétogène"
        case .lowFat : "Pauvre en graisses"
        case .mediterranean : "Méditerranéenne"
        case .paleo : "Paléo"
            
        }
        
    }
    
}
