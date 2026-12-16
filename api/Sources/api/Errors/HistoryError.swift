// Erreurs de l'historique.

import Vapor

enum HistoryError : Error {
    
    // Paramètre de la période invalide : le message nomme le problème (ADR-0017)
    case invalidQuery(String)
        
}

extension HistoryError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .invalidQuery : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .invalidQuery(let reason) : reason
            
        }
        
    }
    
}
