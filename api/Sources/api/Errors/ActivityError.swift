// Erreurs des activités.

import Vapor

enum ActivityError : Error {
    
    case invalidData
    // Paramètre de l'historique invalide : le message nomme le champ (ADR-0017)
    case invalidQuery(String)
    
}

extension ActivityError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .invalidData : .badRequest
        case .invalidQuery : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .invalidData : "Erreur lors de l'enregistrement des données."
        case .invalidQuery(let field) : field
            
        }
        
    }
    
}
