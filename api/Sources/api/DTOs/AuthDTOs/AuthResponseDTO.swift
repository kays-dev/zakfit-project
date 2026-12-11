// Réponse de l'inscription (et plus tard de la connexion) : le jeton et le profil, sans mot de passe.

import Vapor

struct AuthResponseDTO: Content {
    
    var token: String
    var user: UserResponseDTO
    
}
