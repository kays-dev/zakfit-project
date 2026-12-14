// Transforme toute erreur en réponse JSON sans détail interne : message en français, détail dans les logs.

import Vapor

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
    
    //Donner un message français à un statut 4xx renvoyé sans message par Vapor
    static func defaultReason(for status: HTTPResponseStatus) -> String {
        
        switch status {
            
        case .notFound : notFoundReason
        case .unauthorized : "Connexion requise."
        case .forbidden : "Accès refusé."
        case .methodNotAllowed : "Méthode non autorisée."
        case .conflict : "Cette donnée existe déjà."
        case .payloadTooLarge : "La requête est trop volumineuse."
        case .unsupportedMediaType : "Format de requête non pris en charge."
        case .badRequest : malformedBodyReason
        default : "Requête refusée."
            
        }
        
    }
    
    //Champs du profil à compléter, pour que l'app les nomme elle-même (ADR-0021)
    static func missingFields(in error: any Error) -> [ProfileField]? {
        
        guard case GoalError.incompleteProfile(let fields) = error else { return nil }
        
        return fields
        
    }
    
    //Construire la réponse d'erreur : statut et message affichable
    private func makeResponse(for error: any Error, request: Request) throws -> Response {
        
        let status: HTTPResponseStatus
        let reason: String
        
        switch error {
            
        //Corps JSON illisible : message générique, sans détail du décodage
        case is DecodingError :
            status = .badRequest
            reason = Self.malformedBodyReason
            
        //Erreur 4xx, ou 503 volontaire (base indisponible) : statut et message gardés
        case let abort as any AbortError where abort.status.code < 500 || abort.status == .serviceUnavailable :
            status = abort.status
            reason = abort.reason == abort.status.reasonPhrase ? Self.defaultReason(for: abort.status) : abort.reason
            
        //Toute autre erreur : 500 générique, détail dans les logs
        default :
            request.logger.report(error: error)
            status = .internalServerError
            reason = Self.serverErrorReason
            
        }
        
        let response = Response(status: status)
        try response.content.encode(ErrorResponseDTO(error: true, reason: reason, missingFields: Self.missingFields(in: error)))
        
        return response
        
    }
    
}
