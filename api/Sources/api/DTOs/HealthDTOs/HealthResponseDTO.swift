import Vapor

/// Réponse de GET /health.
struct HealthResponseDTO: Content {
    let status: String
}
