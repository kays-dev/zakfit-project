// Ce que l'app attend du service du compte : le vrai service dans l'app, un double dans les tests.

import Foundation

protocol AuthServicing {
    
    func register(_ request: RegisterRequest) async throws -> UserResponse
    func login(email: String, password: String) async throws -> UserResponse
    func deleteAccount() async throws
    
}
