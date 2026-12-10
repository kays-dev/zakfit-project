// Jetons de test : signés comme ceux de l'API, avec une expiration ou une clé au choix.

@testable import api
import Foundation
import JWT

//Créer un jeton pour un utilisateur (par défaut : valable 30 jours, signé avec la clé de l'API)
func makeToken(for id: UUID, expiration: Date? = nil, key: String = Secrets.jwt) throws -> String {
    
    var payload = UserPayload(id: id)
    
    if let expiration {
        
        payload.expiration = expiration
        
    }
    
    return try JWTSigner.hs256(key: key).sign(payload)
    
}
