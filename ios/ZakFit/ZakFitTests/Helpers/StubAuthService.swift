// Double du service du compte : renvoie le résultat préparé par le test et garde le jeton comme le vrai service.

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
    
}
