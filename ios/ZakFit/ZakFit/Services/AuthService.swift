// Service du compte : inscription, puis jeton gardé dans le Keychain.

import Foundation

struct AuthService: AuthServicing {
    
    let apiClient: APIClient
    let keychain: any TokenStoring
    
    // MARK: Inscription : crée le compte et garde le jeton
    func register(_ request: RegisterRequest) async throws -> UserResponse {
        
        let response: AuthResponse = try await apiClient.request(path: "main/auth/register", method: .post, body: request)
        
        try keychain.save(token: response.token)
        
        return response.user
        
    }
    
}
