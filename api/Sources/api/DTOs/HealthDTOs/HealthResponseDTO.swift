// Réponse de GET /health.

import Vapor

struct HealthResponseDTO: Content {
    
    var status: String
    
}
