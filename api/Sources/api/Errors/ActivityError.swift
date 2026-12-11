// Erreurs des activités.

import Vapor

enum ActivityError : Error {
    
    case invalidData
    
}

extension ActivityError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .invalidData : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .invalidData : "Erreur lors de l'enregistrement des données."
            
        }
        
    }
    
}
