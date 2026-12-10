// Erreurs d'accès aux routes protégées.

import Vapor

enum AccessError : Error {
    
    case failedAuth
    
}

extension AccessError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .failedAuth : .unauthorized
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .failedAuth : "Session expirée ou invalide. Reconnecte-toi."
            
        }
        
    }
    
}
