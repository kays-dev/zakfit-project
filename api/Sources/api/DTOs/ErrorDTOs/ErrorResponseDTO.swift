// Corps de toute réponse d'erreur de l'API.

import Vapor

struct ErrorResponseDTO: Content {
    
    var error: Bool
    var reason: String
    
}
