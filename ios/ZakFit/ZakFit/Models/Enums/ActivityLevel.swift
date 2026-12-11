// Niveau d'activité (même clé que l'API), avec son libellé et sa précision pour l'onboarding.

import Foundation

enum ActivityLevel : String, Codable, CaseIterable, Identifiable {
    
    case sedentary = "sedentary"
    case light = "light"
    case moderate = "moderate"
    case active = "active"
    case veryActive = "very_active"
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .sedentary : "Sédentaire"
        case .light : "Légère"
        case .moderate : "Modérée"
        case .active : "Active"
        case .veryActive : "Très active"
            
        }
        
    }
    
    var subtitle: String {
        
        switch self {
            
        case .sedentary : "Peu ou pas d'exercice"
        case .light : "1 à 3 séances par semaine"
        case .moderate : "3 à 5 séances par semaine"
        case .active : "6 à 7 séances par semaine"
        case .veryActive : "Sport intense tous les jours"
            
        }
        
    }
    
}
