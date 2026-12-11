// Erreurs du compte utilisateur.

import Vapor

enum UserError : Error {
    
    case takenEmail
    
}

extension UserError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .takenEmail : .conflict
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .takenEmail : "Cet e-mail est déjà utilisé."
            
        }
        
    }
    
}
