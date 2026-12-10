import Vapor

/// Corps de toute réponse d'erreur de l'API.
struct ErrorResponseDTO: Content {
    let error: Bool
    let reason: String
}
