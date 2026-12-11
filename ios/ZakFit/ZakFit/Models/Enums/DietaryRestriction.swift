// Restriction alimentaire (même clé que l'API), avec son libellé.

import Foundation

enum DietaryRestriction : String, Codable, CaseIterable, Identifiable {
    
    case noRestriction = "no_restriction"
    case vegetarian = "vegetarian"
    case vegan = "vegan"
    case pescatarian = "pescatarian"
    case glutenFree = "gluten_free"
    case lactoseFree = "lactose_free"
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .noRestriction : "Pas de régime particulier"
        case .vegetarian : "Végétarien"
        case .vegan : "Végan"
        case .pescatarian : "Pescétarien"
        case .glutenFree : "Sans gluten"
        case .lactoseFree : "Sans lactose"
            
        }
        
    }
    
}
