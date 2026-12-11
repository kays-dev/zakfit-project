// Service du compte : inscription et connexion, puis jeton gardé dans le Keychain.

import Foundation

struct AuthService: AuthServicing {
    
    let apiClient: APIClient
    let keychain: any TokenStoring
    
    // MARK: Inscription : crée le compte et garde le jeton
    func register(_ request: RegisterRequest) async throws -> UserResponse {
        
        let response: AuthResponse = try await apiClient.request(path: "main/auth/register", method: .post, body: request, isAuthenticated: false)
        
        try keychain.save(token: response.token)
        
        return response.user
        
    }
    
    // MARK: Connexion : vérifie les identifiants et garde le jeton
    func login(email: String, password: String) async throws -> UserResponse {
        
        let response: AuthResponse = try await apiClient.request(path: "main/auth/login", method: .post, body: LoginRequest(email: email, password: password), isAuthenticated: false)
        
        try keychain.save(token: response.token)
        
        return response.user
        
    }
    
    // MARK: Suppression du compte : l'API efface tout, puis le jeton est oublié
    func deleteAccount() async throws {
        
        _ = try await apiClient.perform(path: "main/me", method: .delete)
        
        try? keychain.deleteToken()
        
    }
    
}
