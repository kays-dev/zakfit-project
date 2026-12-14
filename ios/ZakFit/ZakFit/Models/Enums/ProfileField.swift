// Champs du profil nécessaires au calcul automatique (même clé que l'API, missingFields), avec leur libellé (ADR-0021).

import Foundation

enum ProfileField : String, CaseIterable {
    
    case birthDate = "birthDate"
    case heightCm = "heightCm"
    case weightKg = "weightKg"
    case activityLevel = "activityLevel"
    
    var label: String {
        
        switch self {
        
        case .birthDate : "date de naissance"
        case .heightCm : "taille"
        case .weightKg : "poids"
        case .activityLevel : "niveau d'activité"
            
        }
        
    }
    
    //Clés reçues de l'API : seules les clés connues sont gardées (une clé ajoutée plus tard ne casse rien)
    static func known(_ keys: [String]) -> [ProfileField] {
        
        keys.compactMap(ProfileField.init(rawValue:))
        
    }
    
}
