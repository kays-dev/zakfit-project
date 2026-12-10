// Contenu du jeton JWT : l'utilisateur connecté et la date d'expiration (30 jours, ADR-0010).

import Foundation
import JWT
import Vapor

struct UserPayload: JWTPayload, Authenticatable {
    
    var id: UUID
    
    var expiration: Date
    
    // Initialisateur qui définit l'ID et la date d'expiration (30 jours)
    init(id: UUID) {
        
        self.id = id
        self.expiration = Date().addingTimeInterval(3600 * 24 * 30)
        
    }
    
    // Vérification de la validité du token
    func verify(using signer: JWTSigner) throws {
        
        if self.expiration < Date() {
            
            throw AccessError.failedAuth // Lancer une erreur si le token est expiré
            
        }
        
    }
    
}
