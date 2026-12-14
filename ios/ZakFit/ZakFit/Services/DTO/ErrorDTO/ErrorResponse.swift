// Format des erreurs de l'API : { "error": true, "reason": "…" }, avec missingFields pour un profil incomplet (ADR-0021).

import Foundation

struct ErrorResponse: Decodable {
    
    let error: Bool
    let reason: String
    // Clés des champs du profil à compléter (calcul automatique impossible)
    let missingFields: [String]?
    
}
