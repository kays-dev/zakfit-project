// Réponse de l'inscription : le jeton (gardé dans le Keychain) et le profil.

import Foundation

struct AuthResponse: Decodable {
    
    let token: String
    let user: UserResponse
    
}
