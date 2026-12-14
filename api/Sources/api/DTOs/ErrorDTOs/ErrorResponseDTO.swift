// Corps de toute réponse d'erreur de l'API.

import Vapor

struct ErrorResponseDTO: Content {
    
    var error: Bool
    var reason: String
    // Clés des champs du profil à compléter (calcul automatique impossible, ADR-0021) ; absent sinon
    var missingFields: [ProfileField]? = nil
    
}
