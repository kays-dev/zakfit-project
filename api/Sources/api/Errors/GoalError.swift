// Erreurs des objectifs.

import Vapor

enum GoalError : Error {
    
    case missingCalories
    case incompleteProfile([String])
    case targetDateBeforeStart
    case notFound
    
}

extension GoalError : AbortError {
    
    var status: HTTPResponseStatus {
        
        switch self {
            
        case .notFound : .notFound
        default : .badRequest
            
        }
        
    }
    
    var reason: String {
        
        switch self {
            
        case .missingCalories : "Objectif calorique obligatoire en mode manuel (800 à 6000 kcal)"
        case .incompleteProfile(let fields) : "Calcul automatique impossible, profil incomplet : \(fields.joined(separator: ", "))"
        case .targetDateBeforeStart : "Date visée après la date de début"
        case .notFound : "Aucun objectif pour cette date."
            
        }
        
    }
    
}
