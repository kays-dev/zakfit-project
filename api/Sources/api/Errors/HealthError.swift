// Erreurs de la route de santé.

import Vapor

enum HealthError : Error {
    
    case databaseUnavailable
    
}

extension HealthError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .databaseUnavailable : .serviceUnavailable
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .databaseUnavailable : "Base de données indisponible. Vérifie que MariaDB est démarré."
            
        }
        
    }
    
}
