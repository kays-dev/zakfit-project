// Erreurs des aliments.

import Vapor

enum FoodError : Error {
    
    case searchTooShort
    
}

extension FoodError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .searchTooShort : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .searchTooShort : "Tape au moins 2 caractères pour chercher un aliment."
            
        }
        
    }
    
}
