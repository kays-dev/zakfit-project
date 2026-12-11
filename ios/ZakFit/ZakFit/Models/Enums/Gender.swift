// Genre (même clé que l'API), avec son libellé ; « non précisé » tant que le profil ne le dit pas.

import Foundation

enum Gender : String, Codable, CaseIterable, Identifiable {
    
    case female = "female"
    case male = "male"
    case unspecified = "unspecified"
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .female : "Femme"
        case .male : "Homme"
        case .unspecified : "Non précisé"
            
        }
        
    }
    
}
