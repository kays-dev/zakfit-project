import Vapor

/// Transforme toute erreur en réponse JSON sans détail interne :
/// corps mal formé → 400 générique, erreur serveur → 500 générique (détail dans les logs).
struct ErrorResponseMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        do {
            return try await next.respond(to: request)
        } catch {
            return try makeResponse(for: error, request: request)
        }
    }
}

extension ErrorResponseMiddleware {
    static let malformedBodyReason = "La requête est mal formée."
    static let serverErrorReason = "Une erreur est survenue. Réessaie plus tard."
    static let notFoundReason = "Ressource introuvable."

    /// Message français par défaut d'un statut 4xx.
    static func defaultReason(for status: HTTPResponseStatus) -> String {
        switch status {
        case .notFound: notFoundReason
        case .unauthorized: "Connexion requise."
        case .methodNotAllowed: "Méthode non autorisée."
        case .unsupportedMediaType: "Format de requête non pris en charge."
        default: malformedBodyReason
        }
    }

    private func makeResponse(for error: any Error, request: Request) throws -> Response {
        let status: HTTPResponseStatus
        let reason: String

        switch error {
        case is DecodingError:
            status = .badRequest
            reason = Self.malformedBodyReason
        case let abort as any AbortError where abort.status.code < 500:
            status = abort.status
            // Une erreur sans message à nous garde la phrase anglaise du statut : on la traduit.
            reason = abort.reason == abort.status.reasonPhrase ? Self.defaultReason(for: abort.status) : abort.reason
        default:
            request.logger.report(error: error)
            status = .internalServerError
            reason = Self.serverErrorReason
        }

        let response = Response(status: status)
        try response.content.encode(ErrorResponseDTO(error: true, reason: reason))
        return response
    }
}

/// Corps d'une réponse d'erreur.
struct ErrorResponseDTO: Content {
    let error: Bool
    let reason: String
}
