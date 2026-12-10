// Middleware des routes protégées : vérifie le jeton JWT et connecte son utilisateur à la requête.

import JWT
import Vapor

final class JWTMiddleware: Middleware {
    
    func respond(to request: Request, chainingTo next: any Responder) -> EventLoopFuture<Response> {
        
        // Vérifier l'en-tête Authorization pour obtenir le token JWT
        guard let token = request.headers.bearerAuthorization?.token else {
            
            return request.eventLoop.future(error: AccessError.failedAuth)
            
        }
        
        let signer = JWTSigner.hs256(key: Secrets.jwt)
        let payload: UserPayload
        
        do {
            
            // Vérifier le token (signature et expiration) et récupérer le payload
            payload = try signer.verify(token, as: UserPayload.self)
            
        } catch {
            
            return request.eventLoop.future(error: AccessError.failedAuth)
            
        }
        
        // Attacher l'utilisateur au contexte de la requête
        request.auth.login(payload)
        
        // Passer à la prochaine étape du traitement de la requête
        return next.respond(to: request)
        
    }
    
}
