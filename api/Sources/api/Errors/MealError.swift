// Erreurs des repas.

import Vapor

enum MealError : Error {
    
    case invalidData
    case foodNotFound
    
}

extension MealError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .invalidData : .badRequest
        case .foodNotFound : .notFound
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .invalidData : "Erreur lors de l'enregistrement des données."
        case .foodNotFound : "Aliment introuvable."
            
        }
        
    }
    
}
