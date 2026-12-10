// Double du Keychain pour les tests : garde le token en mémoire.

@testable import ZakFit

final class InMemoryTokenStore: TokenStoring {
    
    var token: String?
    
    init(token: String? = nil) {
        
        self.token = token
        
    }
    
    func save(token: String) throws {
        
        self.token = token
        
    }
    
    func readToken() throws -> String {
        
        guard let token else { throw KeychainError.notFound }
        
        return token
        
    }
    
    func deleteToken() throws {
        
        token = nil
        
    }
    
}
