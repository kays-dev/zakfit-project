// Erreurs des repas.

import Vapor

enum MealError : Error {
    
    case invalidData
    case foodNotFound
    case mealNotFound
    // Paramètre de la journée invalide : le message nomme le champ (ADR-0017)
    case invalidQuery(String)
    
}

extension MealError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .invalidData : .badRequest
        case .foodNotFound : .notFound
        case .mealNotFound : .notFound
        case .invalidQuery : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .invalidData : "Erreur lors de l'enregistrement des données."
        case .foodNotFound : "Aliment introuvable."
        case .mealNotFound : "Repas introuvable."
        case .invalidQuery(let field) : field
            
        }
        
    }
    
}
