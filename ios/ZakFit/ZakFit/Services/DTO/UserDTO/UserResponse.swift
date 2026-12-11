// Profil renvoyé par l'API (jamais de mot de passe).

import Foundation

struct UserResponse: Decodable {
    
    let id: UUID
    let firstName: String
    let lastName: String
    let email: String
    
}
