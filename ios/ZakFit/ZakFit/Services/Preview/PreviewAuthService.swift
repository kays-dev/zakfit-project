// Double du service du compte pour les aperçus Xcode : aucun appel réseau.

import Foundation

struct PreviewAuthService: AuthServicing {
    
    func register(_ request: RegisterRequest) async throws -> UserResponse {
        
        UserResponse(id: UUID(), firstName: request.firstName, lastName: request.lastName, email: request.email)
        
    }
    
    func login(email: String, password: String) async throws -> UserResponse {
        
        UserResponse(id: UUID(), firstName: "Kayla", lastName: "Stanford", email: email)
        
    }
    
    func deleteAccount() async throws { }
    
}
