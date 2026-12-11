// Double du service du compte (inscription et connexion) : renvoie le résultat préparé par le test et garde le jeton comme le vrai service.

import Foundation
@testable import ZakFit

final class StubAuthService: AuthServicing {
    
    var error: (any Error)?
    let tokens: InMemoryTokenStore
    private(set) var lastRequest: RegisterRequest?
    
    init(tokens: InMemoryTokenStore = InMemoryTokenStore(), error: (any Error)? = nil) {
        
        self.tokens = tokens
        self.error = error
        
    }
    
    func register(_ request: RegisterRequest) async throws -> UserResponse {
        
        lastRequest = request
        
        if let error { throw error }
        
        try tokens.save(token: "jeton-inscription")
        
        return UserResponse(id: UUID(), firstName: request.firstName, lastName: request.lastName, email: request.email)
        
    }
    
    // Connexion : compte les appels (pas de double envoi) et attend un peu, comme le réseau
    private(set) var loginCalls = 0
    var loginDelay: Duration = .zero
    
    func login(email: String, password: String) async throws -> UserResponse {
        
        loginCalls += 1
        
        try await Task.sleep(for: loginDelay)
        
        if let error { throw error }
        
        try tokens.save(token: "jeton-connexion")
        
        return UserResponse(id: UUID(), firstName: "Kayla", lastName: "Stanford", email: email)
        
    }
    
    private(set) var deleteCalls = 0
    var deleteError: (any Error)?
    
    func deleteAccount() async throws {
        
        deleteCalls += 1
        
        if let deleteError { throw deleteError }
        
        try? tokens.deleteToken()
        
    }
    
}
