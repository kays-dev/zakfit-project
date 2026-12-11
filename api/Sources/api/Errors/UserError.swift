// Erreurs du compte utilisateur.

import Vapor

enum UserError : Error {
    
    case takenEmail
    case failedLogin
    case missingCredentials
    
}

extension UserError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .takenEmail : .conflict
        case .failedLogin : .unauthorized
        case .missingCredentials : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .takenEmail : "Cet e-mail est déjà utilisé."
        case .failedLogin : "Identifiants invalides."
        case .missingCredentials : "Indique ton e-mail et ton mot de passe."
            
        }
        
    }
    
}
