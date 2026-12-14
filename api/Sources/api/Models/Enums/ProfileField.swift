// Champs du profil nécessaires au calcul automatique de l'objectif calorique : la clé (celle de UserResponseDTO) part dans missingFields, le libellé dans le message (ADR-0021).

import Foundation

enum ProfileField : String, Codable, CaseIterable, Sendable {
    case birthDate = "birthDate"
    case heightCm = "heightCm"
    case weightKg = "weightKg"
    case activityLevel = "activityLevel"
}

extension ProfileField {
    
    // Libellé du message d'erreur (reason)
    var label: String {
        
        switch self {
            
        case .birthDate : "date de naissance"
        case .heightCm : "taille"
        case .weightKg : "poids"
        case .activityLevel : "niveau d'activité"
            
        }
        
    }
    
}
