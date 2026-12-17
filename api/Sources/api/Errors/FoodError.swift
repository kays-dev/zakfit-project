// Erreurs des aliments.

import Vapor

enum FoodError : Error {
    
    case searchTooShort
    case macrosOverLimit
    case invalidMeasures
    case unknownFoodType
    case takenName
    case invalidName
    case notFound
    
}

extension FoodError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .searchTooShort, .macrosOverLimit, .invalidMeasures, .unknownFoodType, .invalidName : .badRequest
        case .takenName : .conflict
        case .notFound : .notFound
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .searchTooShort : "Tape au moins 2 caractères pour chercher un aliment."
        case .macrosOverLimit : "Protéines, glucides et lipides : 100 g au total au maximum"
        case .invalidMeasures : "Unités à choisir dans la liste, une fois chacune (hors g et 100 g), avec un poids supérieur à 0"
        case .unknownFoodType : "Famille à choisir dans la liste"
        case .takenName : "Tu as déjà un aliment avec ce nom."
        case .invalidName : "Nom obligatoire (150 caractères au maximum)"
        case .notFound : "Aliment introuvable."
            
        }
        
    }
    
}
